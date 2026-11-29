$builderPath = Join-Path $PSScriptRoot '..\scripts\Build-GWM.Package.ps1'

Describe 'GWM portable package builder' {
    It 'creates a portable ZIP and SHA-256 checksum from the explicit allowlist' {
        $output = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm package output ' + [guid]::NewGuid().ToString('N'))
        try {
            $result = & $builderPath -ProjectRoot (Join-Path $PSScriptRoot '..') -OutputDirectory $output
            (Test-Path -LiteralPath $result.Archive -PathType Leaf) | Should Be $true
            (Test-Path -LiteralPath $result.ChecksumFile -PathType Leaf) | Should Be $true
            $actualHash = (Get-FileHash -LiteralPath $result.Archive -Algorithm SHA256).Hash.ToLowerInvariant()
            $actualHash | Should Be $result.SHA256

            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $zip = [System.IO.Compression.ZipFile]::OpenRead($result.Archive)
            try {
                $entries = @($zip.Entries | ForEach-Object { $_.FullName -replace '\\', '/' })
                ($entries -contains 'GWM/Start-GWM.cmd') | Should Be $true
                ($entries -contains 'GWM/Start-GWM-GUI.cmd') | Should Be $true
                ($entries -contains 'GWM/scripts/GWM.Gui.ps1') | Should Be $true
                ($entries -contains 'GWM/src/GWM.Core.psm1') | Should Be $true
                ($entries -contains 'GWM/src/GWM.GuiReports.psm1') | Should Be $true
                ($entries -contains 'GWM/config/settings.example.json') | Should Be $true
                ($entries -contains 'GWM/docs/SECURITY.md') | Should Be $true
                (@($entries | Where-Object { $_ -match '(^|/)(tests|logs|reports|dist)/' }).Count) | Should Be 0
                (@($entries | Where-Object { $_ -match 'settings\.json$|repositories\.json$|AGENTS\.md$' }).Count) | Should Be 0
            }
            finally {
                $zip.Dispose()
            }
        }
        finally {
            if (Test-Path -LiteralPath $output) { Remove-Item -LiteralPath $output -Recurse -Force }
        }
    }


    It 'replaces an existing package with Force and keeps its checksum aligned' {
        $output = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm package force ' + [guid]::NewGuid().ToString('N'))
        try {
            [void](& $builderPath -ProjectRoot (Join-Path $PSScriptRoot '..') -OutputDirectory $output)
            $result = & $builderPath -ProjectRoot (Join-Path $PSScriptRoot '..') -OutputDirectory $output -Force
            $actualHash = (Get-FileHash -LiteralPath $result.Archive -Algorithm SHA256).Hash.ToLowerInvariant()
            $checksumText = [System.IO.File]::ReadAllText($result.ChecksumFile)
            $actualHash | Should Be $result.SHA256
            $checksumText | Should Match ('^' + $actualHash + '\s+GWM-portable\.zip')
        }
        finally {
            if (Test-Path -LiteralPath $output) { Remove-Item -LiteralPath $output -Recurse -Force }
        }
    }

    It 'preserves existing package artifacts when source validation fails with Force' {
        $projectRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm package invalid source ' + [guid]::NewGuid().ToString('N'))
        $output = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm package preserved output ' + [guid]::NewGuid().ToString('N'))
        try {
            [void][System.IO.Directory]::CreateDirectory($projectRoot)
            [void][System.IO.Directory]::CreateDirectory($output)
            $archivePath = Join-Path $output 'GWM-portable.zip'
            $checksumPath = $archivePath + '.sha256'
            [System.IO.File]::WriteAllText($archivePath, 'previous-package')
            [System.IO.File]::WriteAllText($checksumPath, 'previous-checksum')

            { & $builderPath -ProjectRoot $projectRoot -OutputDirectory $output -Force } | Should Throw

            [System.IO.File]::ReadAllText($archivePath) | Should Be 'previous-package'
            [System.IO.File]::ReadAllText($checksumPath) | Should Be 'previous-checksum'
        }
        finally {
            if (Test-Path -LiteralPath $projectRoot) { Remove-Item -LiteralPath $projectRoot -Recurse -Force }
            if (Test-Path -LiteralPath $output) { Remove-Item -LiteralPath $output -Recurse -Force }
        }
    }

    It 'refuses to overwrite an existing package unless Force is explicit' {
        $output = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm package collision ' + [guid]::NewGuid().ToString('N'))
        try {
            [void](& $builderPath -ProjectRoot (Join-Path $PSScriptRoot '..') -OutputDirectory $output)
            { & $builderPath -ProjectRoot (Join-Path $PSScriptRoot '..') -OutputDirectory $output } | Should Throw
            (Test-Path -LiteralPath (Join-Path $output 'GWM-portable.zip') -PathType Leaf) | Should Be $true
        }
        finally {
            if (Test-Path -LiteralPath $output) { Remove-Item -LiteralPath $output -Recurse -Force }
        }
    }
    It 'keeps the optional GUI on an STA launcher and delegates Git work to the CLI' {
        $projectRoot = Join-Path $PSScriptRoot '..'
        $launcherPath = Join-Path $projectRoot 'Start-GWM-GUI.cmd'
        $guiPath = Join-Path $projectRoot 'scripts/GWM.Gui.ps1'
        $launcher = [System.IO.File]::ReadAllText($launcherPath, [System.Text.Encoding]::ASCII)
        $gui = [System.IO.File]::ReadAllText($guiPath, [System.Text.Encoding]::UTF8)

        $launcher | Should Match '(?is)powershell\.exe.*-STA.*GWM\.Gui\.ps1'
        $gui | Should Match 'scripts\\GWM\.ps1'
        $gui | Should Not Match '(?im)^\s*&?\s*git(\.exe)?\s+-C\b'
    }

}
