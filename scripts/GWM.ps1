[CmdletBinding()]
param(
    [ValidateSet('Scan', 'Sync')][string]$Mode = 'Scan',
    [string]$ProjectRoot
)

$ErrorActionPreference = 'Stop'

function Add-GwmOutputWarning {
    param(
        [Parameter(Mandatory = $true)]$Report,
        [Parameter(Mandatory = $true)][string]$Artifact,
        [Parameter(Mandatory = $true)][string]$Message
    )
    $safeMessage = ConvertTo-GwmSafeLogText -Value $Message
    $warning = '{0}: {1}' -f $Artifact, $safeMessage
    $Report.OutputWarnings = @($Report.OutputWarnings) + @($warning)
    Write-Warning $warning
}

function Assert-GwmOutputFileTarget {
    param([Parameter(Mandatory = $true)][string]$Path)
    if ([System.IO.Directory]::Exists($Path)) { throw 'The output file path is occupied by a directory.' }
    if (Test-Path -LiteralPath $Path) {
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw 'The output file cannot be a symbolic link or reparse point.'
        }
        if ($item.PSIsContainer) { throw 'The output file path is occupied by a directory.' }
    }
}

function Add-GwmRetentionWarnings {
    param(
        [Parameter(Mandatory = $true)]$Report,
        [Parameter(Mandatory = $true)][string]$Artifact,
        [Parameter(Mandatory = $true)]$RetentionResult
    )
    foreach ($warning in @($RetentionResult.Warnings)) {
        Add-GwmOutputWarning -Report $Report -Artifact $Artifact -Message ([string]$warning)
    }
    if (-not $RetentionResult.Success -and @($RetentionResult.Warnings).Count -eq 0) {
        Add-GwmOutputWarning -Report $Report -Artifact $Artifact -Message 'Retention could not be completed.'
    }
}

$scriptPath = $MyInvocation.MyCommand.Path
if ([string]::IsNullOrWhiteSpace($scriptPath)) {
    [Console]::Error.WriteLine('Unable to determine the script path. Run this file with -File or from its script location.')
    exit 2
}
$scriptDirectory = Split-Path -Parent $scriptPath
if ([string]::IsNullOrWhiteSpace($ProjectRoot)) { $ProjectRoot = Split-Path -Parent $scriptDirectory }

$exitCode = 0
try {
    $ProjectRoot = [System.IO.Path]::GetFullPath($ProjectRoot)
    $moduleDirectory = Join-Path $scriptDirectory '..\src'

    Import-Module -Name (Join-Path $moduleDirectory 'GWM.Core.psm1') -Force -ErrorAction Stop
    Import-Module -Name (Join-Path $moduleDirectory 'GWM.Reporting.psm1') -Force -ErrorAction Stop
    Import-Module -Name (Join-Path $moduleDirectory 'GWM.History.psm1') -Force -ErrorAction Stop
    Import-Module -Name (Join-Path $moduleDirectory 'GWM.Logging.psm1') -Force -ErrorAction Stop

    $runStartedAt = [DateTimeOffset]::Now
    $configuration = Get-GwmConfiguration -ProjectRoot $ProjectRoot
    $repositories = @(Find-GwmRepositories -Configuration $configuration)

    Write-Host ''
    Write-Host 'Git Workspace Manager' -ForegroundColor Cyan
    Write-Host ("Mode: {0}" -f $Mode)
    Write-Host ("Workspace: {0}" -f $configuration.WorkspaceRoot)
    Write-Host ("Repositories discovered: {0}" -f $repositories.Count)
    Write-Host ''

    $results = @()
    if ($Mode -eq 'Scan') {
        foreach ($repository in $repositories) {
            try {
                $result = Get-GwmRepositoryState -Repository $repository
                $results += $result
                Write-Host ("[{0}] {1} ({2})" -f $result.Classification, $result.Name, $result.Branch)
                if ($result.Reason) { Write-Host ("  {0}" -f $result.Reason) }
            }
            catch {
                $results += [pscustomobject]@{
                    Name = $repository.Name
                    Path = $repository.Path
                    Classification = 'FAILED'
                    Reason = $_.Exception.Message
                    RecommendedAction = 'Inspect this repository manually and run Scan again.'
                }
                Write-Warning ("Failed to inspect {0}: {1}" -f $repository.Name, $_.Exception.Message)
            }
        }
    }
    else {
        $results = @(Invoke-GwmSyncForRepositories -Repositories $repositories)
        foreach ($result in $results) {
            Write-Host ("[{0}] {1}" -f $result.SyncStatus, $result.Name)
            if ($result.Reason) { Write-Host ("  {0}" -f $result.Reason) }
            if ($result.RecommendedAction -and $result.SyncStatus -ne 'UPDATED' -and $result.SyncStatus -ne 'UP_TO_DATE') {
                Write-Host ("  Next: {0}" -f $result.RecommendedAction)
            }
        }
    }

    $runFinishedAt = [DateTimeOffset]::Now
    $report = New-GwmRunReport -Mode $Mode -WorkspaceRoot $configuration.WorkspaceRoot -Results $results -StartedAt $runStartedAt -FinishedAt $runFinishedAt

    $failedCount = [int]$report.Summary.Failed
    $attentionCount = [int]$report.Summary.NeedsAttention
    if ($failedCount -gt 0) { $exitCode = 2 }
    elseif ($attentionCount -gt 0) { $exitCode = 1 }

    $events = @()
    foreach ($result in @($results)) {
        $status = if ($Mode -eq 'Scan') { [string]$result.Classification } else { [string]$result.SyncStatus }
        if ($status -eq 'FAILED' -or $status -eq 'NEEDS_ATTENTION') {
            $events += [pscustomobject]@{
                Timestamp = [DateTimeOffset]::Now.ToString('o')
                Event = if ($status -eq 'FAILED') { 'RepositoryFailed' } else { 'RepositoryNeedsAttention' }
                Repository = [string]$result.Name
                Error = [string]$result.Reason
            }
        }
    }
    $events += [pscustomobject]@{
        Timestamp = [DateTimeOffset]::Now.ToString('o')
        Event = 'RunCompleted'
        Counts = $report.Summary
    }

    $loggingResult = Write-GwmRunLog -ProjectRoot $ProjectRoot -Report $report -Events $events -Enabled $configuration.Logging.Enabled -RelativePath $configuration.Logging.Path -RetentionCount $configuration.Logging.RetentionCount
    if (-not $loggingResult.Success) {
        Add-GwmOutputWarning -Report $report -Artifact 'Logging' -Message ([string]$loggingResult.Error)
    }
    foreach ($warning in @($loggingResult.Warnings)) {
        Add-GwmOutputWarning -Report $report -Artifact 'Logging retention' -Message ([string]$warning)
    }
    if ($loggingResult.Success -and $loggingResult.Path) { Write-Host ("Log: {0}" -f $loggingResult.Path) }

    $reportDirectory = $null
    try {
        $reportDirectory = Resolve-GwmOutputDirectory -ProjectRoot $ProjectRoot -RelativePath $configuration.Reporting.OutputDirectory
        [void][System.IO.Directory]::CreateDirectory($reportDirectory)
        $reportDirectory = Resolve-GwmOutputDirectory -ProjectRoot $ProjectRoot -RelativePath $configuration.Reporting.OutputDirectory
    }
    catch {
        Add-GwmOutputWarning -Report $report -Artifact 'Report directory' -Message $_.Exception.Message
    }

    $historyDirectory = $null
    if ($reportDirectory -and $configuration.Reporting.KeepHistory) {
        try {
            $historyRelativePath = Join-Path $configuration.Reporting.OutputDirectory 'history'
            $historyDirectory = Resolve-GwmOutputDirectory -ProjectRoot $ProjectRoot -RelativePath $historyRelativePath
            [void][System.IO.Directory]::CreateDirectory($historyDirectory)
            $historyDirectory = Resolve-GwmOutputDirectory -ProjectRoot $ProjectRoot -RelativePath $historyRelativePath
        }
        catch {
            Add-GwmOutputWarning -Report $report -Artifact 'History directory' -Message $_.Exception.Message
            $historyDirectory = $null
        }
    }

    $latestHtmlPath = $null
    $htmlAvailable = $false
    if ($reportDirectory -and $configuration.Reporting.Formats -contains 'html') {
        $latestHtmlPath = Join-Path $reportDirectory ('latest-{0}.html' -f $Mode.ToLowerInvariant())
        try {
            Assert-GwmOutputFileTarget -Path $latestHtmlPath
            $htmlResult = New-GwmHtmlReport -Report $report -OutputPath $latestHtmlPath
            if (-not $htmlResult.Success) {
                Add-GwmOutputWarning -Report $report -Artifact 'Latest HTML report' -Message ([string]$htmlResult.Error)
            }
            else {
                $htmlAvailable = $true
                Write-Host ("HTML report: {0}" -f $htmlResult.Path)
            }
        }
        catch {
            Add-GwmOutputWarning -Report $report -Artifact 'Latest HTML report' -Message $_.Exception.Message
        }
    }

    if ($historyDirectory -and $configuration.Reporting.KeepHistory -and $configuration.Reporting.Formats -contains 'html' -and $htmlAvailable) {
        try {
            $htmlContent = [System.IO.File]::ReadAllText($latestHtmlPath, [System.Text.Encoding]::UTF8)
            $historyHtml = Write-GwmHistoryArtifact -HistoryDirectory $historyDirectory -Report $report -Format html -Content $htmlContent
            if (-not $historyHtml.Success) {
                Add-GwmOutputWarning -Report $report -Artifact 'HTML history' -Message ([string]$historyHtml.Error)
            }
            else {
                $retention = Invoke-GwmHistoryRetention -HistoryDirectory $historyDirectory -Mode $Mode -Format html -RetentionCount $configuration.Reporting.RetentionCount
                Add-GwmRetentionWarnings -Report $report -Artifact 'HTML history retention' -RetentionResult $retention
            }
        }
        catch {
            Add-GwmOutputWarning -Report $report -Artifact 'HTML history' -Message $_.Exception.Message
        }
    }

    $jsonContent = ConvertTo-Json -InputObject $report -Depth 12
    if ($historyDirectory -and $configuration.Reporting.KeepHistory) {
        try {
            $historyJson = Write-GwmHistoryArtifact -HistoryDirectory $historyDirectory -Report $report -Format json -Content $jsonContent
            if (-not $historyJson.Success) {
                Add-GwmOutputWarning -Report $report -Artifact 'JSON history' -Message ([string]$historyJson.Error)
            }
            else {
                $retention = Invoke-GwmHistoryRetention -HistoryDirectory $historyDirectory -Mode $Mode -Format json -RetentionCount $configuration.Reporting.RetentionCount
                Add-GwmRetentionWarnings -Report $report -Artifact 'JSON history retention' -RetentionResult $retention
            }
        }
        catch {
            Add-GwmOutputWarning -Report $report -Artifact 'JSON history' -Message $_.Exception.Message
        }
    }

    if ($reportDirectory) {
        $latestJsonPath = Join-Path $reportDirectory ('latest-{0}.json' -f $Mode.ToLowerInvariant())
        try {
            Assert-GwmOutputFileTarget -Path $latestJsonPath
            $jsonContent = ConvertTo-Json -InputObject $report -Depth 12
            $latestJson = Write-GwmLatestArtifact -Path $latestJsonPath -Content $jsonContent
            if (-not $latestJson.Success) {
                Add-GwmOutputWarning -Report $report -Artifact 'Required latest JSON report' -Message ([string]$latestJson.Error)
                $exitCode = 2
            }
            else {
                Write-Host ("JSON report: {0}" -f $latestJson.Path)
            }
        }
        catch {
            Add-GwmOutputWarning -Report $report -Artifact 'Required latest JSON report' -Message $_.Exception.Message
            $exitCode = 2
        }
    }
    else {
        Add-GwmOutputWarning -Report $report -Artifact 'Required latest JSON report' -Message 'The configured report directory could not be resolved.'
        $exitCode = 2
    }

    if ($exitCode -lt 2 -and @($report.OutputWarnings).Count -gt 0) { $exitCode = 1 }

    Write-Host ''
    Write-Host ("Summary: {0} updated, {1} up-to-date, {2} needs attention, {3} failed" -f $report.Summary.Updated, $report.Summary.UpToDate, $report.Summary.NeedsAttention, $report.Summary.Failed)
    if (@($report.OutputWarnings).Count -gt 0) { Write-Host ("Output warnings: {0}" -f @($report.OutputWarnings).Count) }
}
catch {
    $safeError = ConvertTo-GwmSafeLogText -Value $_.Exception.Message
    [Console]::Error.WriteLine(("GWM {0} failed: {1}" -f $Mode, $safeError))
    $exitCode = 2
}

exit $exitCode
