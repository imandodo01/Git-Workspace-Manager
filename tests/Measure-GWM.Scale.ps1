param(
    [int[]]$RepositoryCounts = @(10, 50, 100)
)

$ErrorActionPreference = 'Stop'

function Invoke-GwmScaleGit {
    param(
        [Parameter(Mandatory = $true)][string]$RepositoryPath,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )

    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $output = @(& git -C $RepositoryPath @Arguments 2>&1)
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousPreference
    }

    if ($exitCode -ne 0) {
        throw ("Git benchmark fixture command failed ({0}): {1}" -f $exitCode, ($output -join [Environment]::NewLine))
    }
}

if ($RepositoryCounts.Count -eq 0 -or @($RepositoryCounts | Where-Object { $_ -lt 1 }).Count -gt 0) {
    throw 'RepositoryCounts must contain one or more positive integers.'
}

$counts = @($RepositoryCounts | Sort-Object -Unique)
$maximumCount = [int]($counts | Measure-Object -Maximum).Maximum
$projectRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm-scale-' + [guid]::NewGuid().ToString('N'))
$workspaceRoot = Join-Path $projectRoot 'workspace'
$configDirectory = Join-Path $projectRoot 'config'
$entryPoint = Join-Path $PSScriptRoot '..\scripts\GWM.ps1'
$powerShellExecutable = if ($PSVersionTable.PSEdition -eq 'Core') { Join-Path $PSHOME 'pwsh.exe' } else { Join-Path $PSHOME 'powershell.exe' }

try {
    [void][System.IO.Directory]::CreateDirectory($workspaceRoot)
    [void][System.IO.Directory]::CreateDirectory($configDirectory)

    $settings = @{
        workspace = @{
            root = $workspaceRoot
            recursiveDiscovery = $true
            excludedDirectories = @('.git', 'node_modules', 'vendor', '.venv')
        }
        git = @{
            defaultRemote = 'origin'
            syncStrategy = 'ff-only'
        }
        reporting = @{
            formats = @('json')
            outputDirectory = 'reports'
            keepHistory = $false
            retentionCount = 0
        }
        logging = @{
            enabled = $false
            path = 'logs'
            retentionCount = 0
        }
    }
    $settingsJson = ConvertTo-Json -InputObject $settings -Depth 8
    [System.IO.File]::WriteAllText(
        (Join-Path $configDirectory 'settings.json'),
        $settingsJson,
        (New-Object System.Text.UTF8Encoding($false))
    )

    $results = @()
    $createdCount = 0
    foreach ($count in $counts) {
        while ($createdCount -lt $count) {
            $createdCount++
            $repositoryPath = Join-Path $workspaceRoot ('repository-{0:D3}' -f $createdCount)
            [void][System.IO.Directory]::CreateDirectory($repositoryPath)
            Invoke-GwmScaleGit -RepositoryPath $repositoryPath -Arguments @('init')
            Invoke-GwmScaleGit -RepositoryPath $repositoryPath -Arguments @('config', 'user.name', 'GWM Scale Test')
            Invoke-GwmScaleGit -RepositoryPath $repositoryPath -Arguments @('config', 'user.email', 'gwm-scale@example.invalid')
            [System.IO.File]::WriteAllText((Join-Path $repositoryPath 'baseline.txt'), 'baseline')
            Invoke-GwmScaleGit -RepositoryPath $repositoryPath -Arguments @('add', 'baseline.txt')
            Invoke-GwmScaleGit -RepositoryPath $repositoryPath -Arguments @('commit', '-m', 'scale fixture')
        }

        $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
        $previousPreference = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        try {
            $output = @(& $powerShellExecutable -NoProfile -ExecutionPolicy Bypass -File $entryPoint -ProjectRoot $projectRoot -Mode Scan 2>&1)
            $exitCode = $LASTEXITCODE
        }
        finally {
            $ErrorActionPreference = $previousPreference
            $stopwatch.Stop()
        }

        if ($exitCode -gt 1) {
            throw ("GWM Scan failed for {0} repositories (exit code {1}): {2}" -f $count, $exitCode, ($output -join [Environment]::NewLine))
        }

        $reportPath = Join-Path $projectRoot 'reports/latest-scan.json'
        if (-not [System.IO.File]::Exists($reportPath)) {
            throw ("GWM did not create the expected report for {0} repositories." -f $count)
        }
        $report = ConvertFrom-Json -InputObject ([System.IO.File]::ReadAllText($reportPath, [System.Text.Encoding]::UTF8))
        if ([int]$report.DiscoveredRepositoryCount -ne $count -or [int]$report.RepositoryCount -ne $count) {
            throw ("Expected {0} repository results but report recorded {1} discovered and {2} processed." -f $count, $report.DiscoveredRepositoryCount, $report.RepositoryCount)
        }

        $results += [pscustomobject]@{
            RepositoryCount = $count
            WallClockMs = [int]$stopwatch.ElapsedMilliseconds
            ReportDurationMs = [int]$report.DurationMs
            ExitCode = $exitCode
            NeedsAttention = [int]$report.Summary.NeedsAttention
            Failed = [int]$report.Summary.Failed
        }
    }

    [pscustomobject]@{
        GeneratedAt = [DateTimeOffset]::Now.ToString('o')
        PowerShellVersion = [string]$PSVersionTable.PSVersion
        PSEdition = [string]$PSVersionTable.PSEdition
        GitVersion = ((& git --version 2>&1) -join ' ').Trim()
        Results = @($results)
    } | ConvertTo-Json -Depth 6
}
finally {
    if ([System.IO.Directory]::Exists($projectRoot)) {
        Remove-Item -LiteralPath $projectRoot -Recurse -Force
    }
}
