function Get-GwmGuiReportSnapshot {
    [CmdletBinding()]
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not [System.IO.File]::Exists($Path)) {
        return [pscustomobject]@{ Exists = $false; Sha256 = $null; RunId = $null }
    }

    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $hash = ([System.BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-', '').ToLowerInvariant()
    }
    finally {
        $sha.Dispose()
    }

    $runId = $null
    try {
        $text = [System.Text.Encoding]::UTF8.GetString($bytes)
        $existing = ConvertFrom-Json -InputObject $text -ErrorAction Stop
        if ($null -ne $existing.RunId) { $runId = [string]$existing.RunId }
    }
    catch {
        # Fingerprint malformed prior output too; it must not appear as a fresh result.
    }

    return [pscustomobject]@{ Exists = $true; Sha256 = $hash; RunId = $runId }
}

function Read-GwmGuiOperationReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][ValidateSet('Scan', 'Sync')][string]$Mode,
        [Parameter(Mandatory = $true)][string]$WorkspaceRoot,
        [Parameter(Mandatory = $true)][DateTimeOffset]$StartedAt,
        [Parameter(Mandatory = $true)]$PreviousSnapshot
    )

    $currentSnapshot = Get-GwmGuiReportSnapshot -Path $Path
    if (-not $currentSnapshot.Exists) { throw "Expected report not found: $Path" }
    if ($PreviousSnapshot.Exists -and $currentSnapshot.Sha256 -eq $PreviousSnapshot.Sha256) {
        throw 'The report was not updated by the current operation; the previous report will not be displayed as a new result.'
    }

    $json = [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
    try {
        $report = ConvertFrom-Json -InputObject $json -ErrorAction Stop
    }
    catch {
        throw ("The operation report contains invalid JSON: {0}" -f $_.Exception.Message)
    }

    foreach ($propertyName in @('SchemaVersion', 'RunId', 'Mode', 'GeneratedAt', 'DurationMs', 'WorkspaceRoot', 'RepositoryCount', 'Summary', 'Results', 'OutputWarnings')) {
        if ($null -eq $report.PSObject.Properties[$propertyName]) {
            throw ("The operation report is missing required property '{0}'." -f $propertyName)
        }
    }
    if ([string]$report.SchemaVersion -ne '1.0') { throw ("Unsupported report schema version: {0}" -f $report.SchemaVersion) }
    if ([string]$report.RunId -notmatch '^[0-9a-fA-F]{32}$') { throw 'The operation report has an invalid RunId.' }
    if ($PreviousSnapshot.RunId -and [string]$report.RunId -eq [string]$PreviousSnapshot.RunId) {
        throw 'The operation report reuses the previous RunId and cannot be treated as a new result.'
    }
    if ([string]$report.Mode -ne $Mode) { throw 'The operation report mode does not match the requested operation.' }

    try {
        $expectedWorkspace = [System.IO.Path]::GetFullPath($WorkspaceRoot)
        $reportedWorkspace = [System.IO.Path]::GetFullPath([string]$report.WorkspaceRoot)
    }
    catch {
        throw 'The operation report contains an invalid workspace path.'
    }
    if (-not $reportedWorkspace.Equals($expectedWorkspace, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw 'The operation report workspace does not match the current configuration.'
    }

    $generatedAt = [DateTimeOffset]::MinValue
    if (-not [DateTimeOffset]::TryParse([string]$report.GeneratedAt, [ref]$generatedAt)) {
        throw 'The operation report GeneratedAt value is not a valid ISO-8601 timestamp.'
    }
    if ($generatedAt -lt $StartedAt) { throw 'The operation report predates the current operation and will not be displayed.' }

    if ($report.RepositoryCount -isnot [int] -and $report.RepositoryCount -isnot [long]) {
        throw 'The operation report RepositoryCount must be an integer.'
    }
    if ($report.RepositoryCount -lt 0) { throw 'The operation report RepositoryCount cannot be negative.' }
    if ($report.Results -isnot [System.Array] -and $null -ne $report.Results) { $report.Results = @($report.Results) }
    if (@($report.Results).Count -ne [int]$report.RepositoryCount) {
        throw 'The operation report RepositoryCount does not match its Results collection.'
    }
    if ($null -eq $report.Summary) { throw 'The operation report Summary is missing or invalid.' }

    $summaryTotal = 0
    foreach ($summaryName in @('Updated', 'UpToDate', 'NeedsAttention', 'Failed')) {
        $summaryProperty = $report.Summary.PSObject.Properties[$summaryName]
        if ($null -eq $summaryProperty -or ($summaryProperty.Value -isnot [int] -and $summaryProperty.Value -isnot [long])) {
            throw ("The operation report Summary.{0} must be an integer." -f $summaryName)
        }
        if ($summaryProperty.Value -lt 0) { throw ("The operation report Summary.{0} cannot be negative." -f $summaryName) }
        $summaryTotal += [int]$summaryProperty.Value
    }
    if ($summaryTotal -ne [int]$report.RepositoryCount) {
        throw 'The operation report summary counts do not match RepositoryCount.'
    }
    if ($null -eq $report.OutputWarnings) { throw 'The operation report OutputWarnings collection is missing.' }

    return $report
}

Export-ModuleMember -Function Get-GwmGuiReportSnapshot, Read-GwmGuiOperationReport
