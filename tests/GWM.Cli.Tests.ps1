function Invoke-GwmCliTest {
    param([string]$ProjectRoot, [string[]]$Arguments)
    $entryPoint = Join-Path $PSScriptRoot '..\scripts\GWM.ps1'
    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $powerShellExecutable = if ($PSVersionTable.PSEdition -eq 'Core') { Join-Path $PSHOME 'pwsh.exe' } else { Join-Path $PSHOME 'powershell.exe' }
        $output = @(& $powerShellExecutable -NoProfile -ExecutionPolicy Bypass -File $entryPoint -ProjectRoot $ProjectRoot @Arguments 2>&1)
        $exitCode = $LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previousPreference
    }
    [pscustomobject]@{
        ExitCode = $exitCode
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

    It 'rejects incompatible OpenRepository and Mode parameters before loading configuration' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm-cli-args-' + [guid]::NewGuid().ToString('N'))
        try {
            New-Item -ItemType Directory -Path $root -Force | Out-Null
            $run = Invoke-GwmCliTest -ProjectRoot $root -Arguments @('-OpenRepository', 'Tymetry', '-Mode', 'Scan')
            $run.ExitCode | Should Be 2
            $run.Output | Should Match 'cannot be combined'
        }
        finally {
            if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
        }
    }

    It 'opens exactly the explicitly selected repository through the VS Code CLI' {
        $root = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm-vscode-' + [guid]::NewGuid().ToString('N'))
        $workspace = Join-Path $root 'workspace'
        $repository = Join-Path $workspace 'Tymetry'
        $config = Join-Path $root 'config'
        $bin = Join-Path $root 'bin'
        $marker = Join-Path $root 'code-arguments.txt'
        $oldPath = $env:PATH
        $oldMarker = $env:GWM_CODE_MARKER
        try {
            New-Item -ItemType Directory -Path $repository -Force | Out-Null
            New-Item -ItemType Directory -Path (Join-Path $repository '.git') -Force | Out-Null
            New-Item -ItemType Directory -Path $config -Force | Out-Null
            New-Item -ItemType Directory -Path $bin -Force | Out-Null
            $settings = @{ workspace = @{ root = $workspace; recursiveDiscovery = $true }; git = @{ defaultRemote = 'origin'; syncStrategy = 'ff-only' } }
            [System.IO.File]::WriteAllText((Join-Path $config 'settings.json'), ($settings | ConvertTo-Json -Depth 5))
            $stub = '@echo off' + [Environment]::NewLine + '> "%GWM_CODE_MARKER%" echo %*' + [Environment]::NewLine + 'exit /b 0' + [Environment]::NewLine
            [System.IO.File]::WriteAllText((Join-Path $bin 'code.cmd'), $stub)
            $env:PATH = $bin + ';' + $oldPath
            $env:GWM_CODE_MARKER = $marker

            $run = Invoke-GwmCliTest -ProjectRoot $root -Arguments @('-OpenRepository', 'Tymetry')

            $run.ExitCode | Should Be 0
            (Test-Path -LiteralPath $marker -PathType Leaf) | Should Be $true
            (Get-Content -LiteralPath $marker -Raw) | Should Match '--new-window.*Tymetry'
            (Test-Path -LiteralPath (Join-Path $root 'reports')) | Should Be $false
        }
        finally {
            $env:PATH = $oldPath
            if ($null -eq $oldMarker) { Remove-Item Env:GWM_CODE_MARKER -ErrorAction SilentlyContinue } else { $env:GWM_CODE_MARKER = $oldMarker }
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
