$guiReportsModulePath = Join-Path $PSScriptRoot '..\src\GWM.GuiReports.psm1'
Import-Module -Name $guiReportsModulePath -Force

function New-GwmGuiReportFixture {
    param(
        [string]$Mode = 'Scan',
        [string]$RunId = ([guid]::NewGuid().ToString('N')),
        [string]$GeneratedAt = '2026-11-29T12:00:05.000+07:00',
        [string]$WorkspaceRoot = 'C:\GWM-Fixture',
        [string]$SchemaVersion = '1.0',
        [int]$RepositoryCount = 0,
        [object[]]$Results = @(),
        [int]$Updated = 0,
        [int]$UpToDate = 0,
        [int]$NeedsAttention = 0,
        [int]$Failed = 0
    )
    [pscustomobject]@{
        SchemaVersion = $SchemaVersion
        RunId = $RunId
        Mode = $Mode
        GeneratedAt = $GeneratedAt
        DurationMs = 5
        WorkspaceRoot = $WorkspaceRoot
        RepositoryCount = $RepositoryCount
        Summary = [pscustomobject]@{
            Updated = $Updated
            UpToDate = $UpToDate
            NeedsAttention = $NeedsAttention
            Failed = $Failed
        }
        Results = @($Results)
        OutputWarnings = @()
    }
}

function Write-GwmGuiFixtureReport {
    param([string]$Path, [object]$Report)
    $json = ConvertTo-Json -InputObject $Report -Depth 8
    [System.IO.File]::WriteAllText($Path, $json, ([System.Text.UTF8Encoding]::new($false)))
}

Describe 'GWM GUI report lifecycle' {
    $startedAt = [DateTimeOffset]::Parse('2026-11-29T12:00:00.000+07:00')

    It 'accepts a fresh report with a new identity and a valid report contract' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm-gui-report-' + [guid]::NewGuid().ToString('N'))
        try {
            [void][System.IO.Directory]::CreateDirectory($root)
            $path = Join-Path $root 'latest-scan.json'
            Write-GwmGuiFixtureReport -Path $path -Report (New-GwmGuiReportFixture -RunId '11111111111111111111111111111111' -GeneratedAt '2026-11-29T11:59:00.000+07:00')
            $snapshot = Get-GwmGuiReportSnapshot -Path $path

            Write-GwmGuiFixtureReport -Path $path -Report (New-GwmGuiReportFixture -RunId '22222222222222222222222222222222')
            $report = Read-GwmGuiOperationReport -Path $path -Mode Scan -WorkspaceRoot 'C:\GWM-Fixture' -StartedAt $startedAt -PreviousSnapshot $snapshot

            $report.RunId | Should Be '22222222222222222222222222222222'
            $report.RepositoryCount | Should Be 0
        }
        finally {
            if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
        }
    }

    It 'rejects an unchanged previous report instead of presenting it as a new result' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm-gui-report-' + [guid]::NewGuid().ToString('N'))
        try {
            [void][System.IO.Directory]::CreateDirectory($root)
            $path = Join-Path $root 'latest-scan.json'
            Write-GwmGuiFixtureReport -Path $path -Report (New-GwmGuiReportFixture)
            $snapshot = Get-GwmGuiReportSnapshot -Path $path
            { Read-GwmGuiOperationReport -Path $path -Mode Scan -WorkspaceRoot 'C:\GWM-Fixture' -StartedAt $startedAt -PreviousSnapshot $snapshot } | Should Throw
        }
        finally {
            if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
        }
    }

    It 'rejects a report generated before the current operation' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm-gui-report-' + [guid]::NewGuid().ToString('N'))
        try {
            [void][System.IO.Directory]::CreateDirectory($root)
            $path = Join-Path $root 'latest-scan.json'
            Write-GwmGuiFixtureReport -Path $path -Report (New-GwmGuiReportFixture -GeneratedAt '2026-11-29T11:59:59.000+07:00')
            $snapshot = [pscustomobject]@{ Exists = $false; Sha256 = $null; RunId = $null }
            { Read-GwmGuiOperationReport -Path $path -Mode Scan -WorkspaceRoot 'C:\GWM-Fixture' -StartedAt $startedAt -PreviousSnapshot $snapshot } | Should Throw
        }
        finally {
            if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
        }
    }

    It 'rejects a report with the wrong mode or workspace' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm-gui-report-' + [guid]::NewGuid().ToString('N'))
        try {
            [void][System.IO.Directory]::CreateDirectory($root)
            $path = Join-Path $root 'latest-scan.json'
            $snapshot = [pscustomobject]@{ Exists = $false; Sha256 = $null; RunId = $null }
            Write-GwmGuiFixtureReport -Path $path -Report (New-GwmGuiReportFixture -Mode Sync)
            { Read-GwmGuiOperationReport -Path $path -Mode Scan -WorkspaceRoot 'C:\GWM-Fixture' -StartedAt $startedAt -PreviousSnapshot $snapshot } | Should Throw
            Write-GwmGuiFixtureReport -Path $path -Report (New-GwmGuiReportFixture -WorkspaceRoot 'C:\Other')
            { Read-GwmGuiOperationReport -Path $path -Mode Scan -WorkspaceRoot 'C:\GWM-Fixture' -StartedAt $startedAt -PreviousSnapshot $snapshot } | Should Throw
        }
        finally {
            if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
        }
    }

    It 'rejects unsupported schema versions, malformed RunIds, and invalid JSON' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm-gui-report-' + [guid]::NewGuid().ToString('N'))
        try {
            [void][System.IO.Directory]::CreateDirectory($root)
            $path = Join-Path $root 'latest-scan.json'
            $snapshot = [pscustomobject]@{ Exists = $false; Sha256 = $null; RunId = $null }
            Write-GwmGuiFixtureReport -Path $path -Report (New-GwmGuiReportFixture -SchemaVersion '2.0')
            { Read-GwmGuiOperationReport -Path $path -Mode Scan -WorkspaceRoot 'C:\GWM-Fixture' -StartedAt $startedAt -PreviousSnapshot $snapshot } | Should Throw
            Write-GwmGuiFixtureReport -Path $path -Report (New-GwmGuiReportFixture -RunId 'not-a-guid')
            { Read-GwmGuiOperationReport -Path $path -Mode Scan -WorkspaceRoot 'C:\GWM-Fixture' -StartedAt $startedAt -PreviousSnapshot $snapshot } | Should Throw
            [System.IO.File]::WriteAllText($path, '{ invalid json')
            { Read-GwmGuiOperationReport -Path $path -Mode Scan -WorkspaceRoot 'C:\GWM-Fixture' -StartedAt $startedAt -PreviousSnapshot $snapshot } | Should Throw
        }
        finally {
            if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
        }
    }

    It 'rejects inconsistent repository and summary counts' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm-gui-report-' + [guid]::NewGuid().ToString('N'))
        try {
            [void][System.IO.Directory]::CreateDirectory($root)
            $path = Join-Path $root 'latest-scan.json'
            $snapshot = [pscustomobject]@{ Exists = $false; Sha256 = $null; RunId = $null }
            $report = New-GwmGuiReportFixture -RepositoryCount 1 -Results @([pscustomobject]@{ Name = 'repo' })
            Write-GwmGuiFixtureReport -Path $path -Report $report
            { Read-GwmGuiOperationReport -Path $path -Mode Scan -WorkspaceRoot 'C:\GWM-Fixture' -StartedAt $startedAt -PreviousSnapshot $snapshot } | Should Throw
        }
        finally {
            if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
        }
    }
}
