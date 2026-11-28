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
                ($entries -contains 'GWM/src/GWM.Core.psm1') | Should Be $true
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
}
