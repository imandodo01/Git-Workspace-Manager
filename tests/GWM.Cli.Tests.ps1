function Invoke-GwmCliTest {
    param([string]$ProjectRoot, [string[]]$Arguments)
    $entryPoint = Join-Path $PSScriptRoot '..\scripts\GWM.ps1'
    $output = @(& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $entryPoint -ProjectRoot $ProjectRoot @Arguments 2>&1)
    [pscustomobject]@{
        ExitCode = $LASTEXITCODE
        Output = (($output | ForEach-Object { [string]$_ }) -join [Environment]::NewLine)
    }
}

Describe 'GWM CLI setup and help' {
    It 'shows help without requiring settings configuration' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm-help-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $root -Force | Out-Null
            $run = Invoke-GwmCliTest -ProjectRoot $root -Arguments @('-Help')
            $run.ExitCode | Should Be 0
            $run.Output | Should Match 'Usage:'
            $run.Output | Should Match '-Repository'
            $run.Output | Should Match '-OpenRepository'
        }
        finally {
            if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
        }
    }

    It 'initializes settings from the example without requiring a workspace to exist yet' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm-init-' + [guid]::NewGuid().ToString('N'))
        $config = Join-Path $root 'config'
        $sourceTemplate = Join-Path $PSScriptRoot '..\config\settings.example.json'
        try {
            New-Item -ItemType Directory -Path $config -Force | Out-Null
            Copy-Item -LiteralPath $sourceTemplate -Destination (Join-Path $config 'settings.example.json')
            $run = Invoke-GwmCliTest -ProjectRoot $root -Arguments @('-Initialize')
            $run.ExitCode | Should Be 0
            (Test-Path -LiteralPath (Join-Path $config 'settings.json') -PathType Leaf) | Should Be $true
            $run.Output | Should Match 'Edit workspace.root'
        }
        finally {
            if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
        }
    }

    It 'does not overwrite existing settings during initialization' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm-init-existing-' + [guid]::NewGuid().ToString('N'))
        $config = Join-Path $root 'config'
        $settingsPath = Join-Path $config 'settings.json'
        $sourceTemplate = Join-Path $PSScriptRoot '..\config\settings.example.json'
        try {
            New-Item -ItemType Directory -Path $config -Force | Out-Null
            Copy-Item -LiteralPath $sourceTemplate -Destination (Join-Path $config 'settings.example.json')
            [System.IO.File]::WriteAllText($settingsPath, 'preserve-this')
            $run = Invoke-GwmCliTest -ProjectRoot $root -Arguments @('-Initialize')
            $run.ExitCode | Should Be 2
            [System.IO.File]::ReadAllText($settingsPath) | Should Be 'preserve-this'
            $run.Output | Should Match 'will not overwrite'
        }
        finally {
            if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
        }
    }
}
