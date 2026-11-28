[CmdletBinding()]
param(
    [ValidateSet('Scan', 'Sync')][string]$Mode = 'Scan',
    [Alias('Repository')][string[]]$RepositorySelection,
    [string]$OpenRepository,
    [switch]$Initialize,
    [switch]$Help,
    [string]$ProjectRoot
)

$ErrorActionPreference = 'Stop'

function Show-GwmHelp {
    Write-Host 'Git Workspace Manager (GWM)'
    Write-Host ''
    Write-Host 'Usage:'
    Write-Host '  .\Start-GWM.cmd [-Mode Scan|Sync] [-Repository <name[,name...]>]'
    Write-Host '  .\Start-GWM.cmd -Initialize'
    Write-Host '  .\Start-GWM.cmd -OpenRepository <name>'
    Write-Host '  .\Start-GWM.cmd -Help'
    Write-Host ''
    Write-Host 'Options:'
    Write-Host '  -Mode             Scan (default, offline/read-only) or Sync (explicit fast-forward-only).'
    Write-Host '  -Repository       Select one or more exact repository names; case-insensitive.'
    Write-Host '  -Initialize       Copy the example settings to config/settings.json without overwriting.'
    Write-Host '  -OpenRepository   Open one explicitly selected repository in VS Code.'
    Write-Host '  -ProjectRoot      Override the GWM project directory.'
    Write-Host '  -Help             Show this help without requiring configuration.'
    Write-Host ''
    Write-Host 'Examples:'
    Write-Host '  .\Start-GWM.cmd'
    Write-Host '  .\Start-GWM.cmd -Mode Sync'
    Write-Host '  .\Start-GWM.cmd -Mode Scan -Repository Tymetry,Platforma'
    Write-Host '  .\Start-GWM.cmd -OpenRepository Tymetry'
    Write-Host ''
    Write-Host 'Safety: Scan never fetches. Sync is fast-forward-only and never resets, cleans, stashes, rebases, commits, or pushes.'
}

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

if ($Help) {
    Show-GwmHelp
    exit 0
}

$exitCode = 0
try {
    $ProjectRoot = [System.IO.Path]::GetFullPath($ProjectRoot)

    if ($Initialize) {
        if ($PSBoundParameters.ContainsKey('Mode') -or $PSBoundParameters.ContainsKey('RepositorySelection') -or $PSBoundParameters.ContainsKey('OpenRepository')) {
            throw '-Initialize cannot be combined with -Mode, -Repository, or -OpenRepository.'
        }
        $configDirectory = Join-Path $ProjectRoot 'config'
        $templatePath = Join-Path $configDirectory 'settings.example.json'
        $settingsPath = Join-Path $configDirectory 'settings.json'
        if (-not [System.IO.File]::Exists($templatePath)) {
            throw "Settings template was not found: $templatePath"
        }
        [void][System.IO.Directory]::CreateDirectory($configDirectory)
        try {
            [System.IO.File]::Copy($templatePath, $settingsPath, $false)
        }
        catch [System.IO.IOException] {
            if ([System.IO.File]::Exists($settingsPath)) {
                throw 'config/settings.json already exists. Initialization will not overwrite it.'
            }
            throw
        }
        Write-Host 'Created config/settings.json from the example template.'
        Write-Host 'Edit workspace.root to point to an existing workspace directory before running Scan or Sync.'
        exit 0
    }

    $hasOpenRepository = $PSBoundParameters.ContainsKey('OpenRepository')
    if ($hasOpenRepository) {
        if ($PSBoundParameters.ContainsKey('Mode') -or $PSBoundParameters.ContainsKey('RepositorySelection')) {
            throw '-OpenRepository cannot be combined with -Mode or -Repository.'
        }
        if ([string]::IsNullOrWhiteSpace($OpenRepository)) {
            throw '-OpenRepository requires a repository name.'
        }
    }

    $moduleDirectory = Join-Path $scriptDirectory '..\src'

    Import-Module -Name (Join-Path $moduleDirectory 'GWM.Core.psm1') -Force -ErrorAction Stop
    Import-Module -Name (Join-Path $moduleDirectory 'GWM.Reporting.psm1') -Force -ErrorAction Stop
    Import-Module -Name (Join-Path $moduleDirectory 'GWM.History.psm1') -Force -ErrorAction Stop
    Import-Module -Name (Join-Path $moduleDirectory 'GWM.Logging.psm1') -Force -ErrorAction Stop

    $runStartedAt = [DateTimeOffset]::Now
    $configuration = Get-GwmConfiguration -ProjectRoot $ProjectRoot
    $repositories = @(Find-GwmRepositories -Configuration $configuration)

    if ($hasOpenRepository) {
        $openTargets = @(Resolve-GwmRepositorySelection -Repositories $repositories -Names @($OpenRepository))
        $target = $openTargets[0]
        $codeCommand = Get-Command -Name 'code' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($null -eq $codeCommand) {
            throw 'VS Code CLI (code) was not found on PATH. Install VS Code or add its command-line launcher, then retry.'
        }
        & $codeCommand.Path --new-window $target.Path
        $codeExitCode = $LASTEXITCODE
        if ($codeExitCode -ne 0) {
            throw "VS Code CLI failed to open repository '$($target.Name)' (exit code $codeExitCode)."
        }
        Write-Host ("Opened repository in VS Code: {0}" -f $target.Name)
        exit 0
    }

    # The CMD launcher forwards CLI values as strings; normalize comma-separated
    # names here so one or many explicit targets behave consistently.
    $repositoryNames = @()
    if ($PSBoundParameters.ContainsKey('RepositorySelection')) {
        foreach ($value in $RepositorySelection) {
            $repositoryNames += @(([string]$value) -split ',')
        }
    }

    # Validate the complete selection before invoking Git for any repository.
    $selectedRepositories = @(Resolve-GwmRepositorySelection -Repositories $repositories -Names $repositoryNames)

    Write-Host ''
    Write-Host 'Git Workspace Manager' -ForegroundColor Cyan
    Write-Host ("Mode: {0}" -f $Mode)
    Write-Host ("Workspace: {0}" -f $configuration.WorkspaceRoot)
    Write-Host ("Repositories discovered: {0}" -f $repositories.Count)
    Write-Host ("Repositories selected: {0}" -f $selectedRepositories.Count)
    Write-Host ''

    $results = @()
    if ($Mode -eq 'Scan') {
        foreach ($selectedRepository in $selectedRepositories) {
            try {
                $result = Get-GwmRepositoryState -Repository $selectedRepository
                if ($result.Reason) { $result.Reason = ConvertTo-GwmSafeLogText -Value ([string]$result.Reason) }
                $results += $result
                Write-Host ("[{0}] {1} ({2})" -f $result.Classification, $result.Name, $result.Branch)
                if ($result.Reason) { Write-Host ("  {0}" -f $result.Reason) }
            }
            catch {
                $safeError = ConvertTo-GwmSafeLogText -Value $_.Exception.Message
                $results += [pscustomobject]@{
                    Name              = $selectedRepository.Name
                    Path              = $selectedRepository.Path
                    Classification    = 'FAILED'
                    Reason            = $safeError
                    RecommendedAction = 'Inspect this repository manually and run Scan again.'
                }
                Write-Warning ("Failed to inspect {0}: {1}" -f $selectedRepository.Name, $safeError)
            }
        }
    }
    else {
        $results = @(Invoke-GwmSyncForRepositories -Repositories $selectedRepositories)
        foreach ($result in $results) {
            if ($result.Reason) { $result.Reason = ConvertTo-GwmSafeLogText -Value ([string]$result.Reason) }
            Write-Host ("[{0}] {1}" -f $result.SyncStatus, $result.Name)
            if ($result.Reason) { Write-Host ("  {0}" -f $result.Reason) }
            if ($result.RecommendedAction -and $result.SyncStatus -ne 'UPDATED' -and $result.SyncStatus -ne 'UP_TO_DATE') {
                Write-Host ("  Next: {0}" -f $result.RecommendedAction)
            }
        }
    }

    $runFinishedAt = [DateTimeOffset]::Now
    $report = New-GwmRunReport -Mode $Mode -WorkspaceRoot $configuration.WorkspaceRoot -Results $results -DiscoveredRepositoryCount $repositories.Count -SelectedRepositoryNames @($selectedRepositories | ForEach-Object { [string]$_.Name }) -StartedAt $runStartedAt -FinishedAt $runFinishedAt

    $failedCount = [int]$report.Summary.Failed
    $attentionCount = [int]$report.Summary.NeedsAttention
    if ($failedCount -gt 0) { $exitCode = 2 }
    elseif ($attentionCount -gt 0) { $exitCode = 1 }

    foreach ($result in @($results)) {
        $reasonProperty = $result.PSObject.Properties['Reason']
        if ($null -ne $reasonProperty -and $null -ne $reasonProperty.Value) {
            $reasonProperty.Value = ConvertTo-GwmSafeLogText -Value ([string]$reasonProperty.Value)
        }
    }

    $events = @(
        [pscustomobject]@{
            Timestamp = $runStartedAt.ToString('o')
            Event     = 'RunStarted'
        }
    )
    foreach ($result in @($results)) {
        $status = if ($Mode -eq 'Scan') { [string]$result.Classification } else { [string]$result.SyncStatus }
        $isFailed = $status -eq 'FAILED'
        if ($Mode -eq 'Scan') {
            $isAttention = $status -ne 'UP_TO_DATE' -and -not $isFailed
        }
        else {
            $isAttention = $status -ne 'UPDATED' -and $status -ne 'UP_TO_DATE' -and -not $isFailed
        }
        if ($isFailed -or $isAttention) {
            $events += [pscustomobject]@{
                Timestamp  = [DateTimeOffset]::Now.ToString('o')
                Event      = if ($isFailed) { 'RepositoryFailed' } else { 'RepositoryNeedsAttention' }
                Repository = [string]$result.Name
                Error      = [string]$result.Reason
            }
        }
    }
    $events += [pscustomobject]@{
        Timestamp = [DateTimeOffset]::Now.ToString('o')
        Event     = 'RunCompleted'
        Counts    = $report.Summary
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
        $reportDirectory = $null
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
    $htmlContent = $null
    $htmlAvailable = $false
    if ($reportDirectory -and $configuration.Reporting.Formats -contains 'html') {
        $latestHtmlPath = Join-Path $reportDirectory ('latest-{0}.html' -f $Mode.ToLowerInvariant())
        $temporaryHtmlPath = Join-Path $reportDirectory ('.gwm-render-' + [guid]::NewGuid().ToString('N') + '.html')
        try {
            Assert-GwmOutputFileTarget -Path $latestHtmlPath
            Assert-GwmOutputFileTarget -Path $temporaryHtmlPath
            $htmlResult = New-GwmHtmlReport -Report $report -OutputPath $temporaryHtmlPath
            if (-not $htmlResult.Success) {
                Add-GwmOutputWarning -Report $report -Artifact 'Latest HTML report' -Message ([string]$htmlResult.Error)
            }
            else {
                $htmlContent = [System.IO.File]::ReadAllText($temporaryHtmlPath, [System.Text.Encoding]::UTF8)
                $latestHtml = Write-GwmLatestArtifact -Path $latestHtmlPath -Content $htmlContent
                if (-not $latestHtml.Success) {
                    Add-GwmOutputWarning -Report $report -Artifact 'Latest HTML report' -Message ([string]$latestHtml.Error)
                }
                else {
                    $htmlAvailable = $true
                    Write-Host ("HTML report: {0}" -f $latestHtml.Path)
                }
            }
        }
        catch {
            Add-GwmOutputWarning -Report $report -Artifact 'Latest HTML report' -Message $_.Exception.Message
        }
        finally {
            if ([System.IO.File]::Exists($temporaryHtmlPath)) {
                try { [System.IO.File]::Delete($temporaryHtmlPath) }
                catch { Add-GwmOutputWarning -Report $report -Artifact 'HTML temporary-file cleanup' -Message $_.Exception.Message }
            }
        }
    }

    if ($historyDirectory -and $configuration.Reporting.KeepHistory -and $configuration.Reporting.Formats -contains 'html' -and $htmlAvailable) {
        try {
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
    $safeError = [string]$_.Exception.Message
    if (Get-Command ConvertTo-GwmSafeLogText -ErrorAction SilentlyContinue) {
        $safeError = ConvertTo-GwmSafeLogText -Value $safeError
    }
    [Console]::Error.WriteLine(("GWM failed: {0}" -f $safeError))
    $exitCode = 2
}

exit $exitCode
