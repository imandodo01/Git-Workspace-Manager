[CmdletBinding()]
param(
    [string]$ProjectRoot,
    [string]$OutputDirectory,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

$scriptPath = $MyInvocation.MyCommand.Path
if ([string]::IsNullOrWhiteSpace($scriptPath)) {
    throw 'Unable to determine the package builder script path.'
}
if ([string]::IsNullOrWhiteSpace($ProjectRoot)) {
    $ProjectRoot = Split-Path -Parent (Split-Path -Parent $scriptPath)
}
$ProjectRoot = [System.IO.Path]::GetFullPath($ProjectRoot)
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path $ProjectRoot 'dist'
}
$OutputDirectory = [System.IO.Path]::GetFullPath($OutputDirectory)

# Keep the distribution allowlist explicit. Tests, local configuration, runtime
# output, agent instructions, and development-only documents are not shipped.
$packageFiles = @(
    'Start-GWM.cmd',
    'README.md',
    'CHANGELOG.md',
    'LICENSE',
    'scripts/GWM.ps1',
    'src/GWM.Core.psm1',
    'src/GWM.Reporting.psm1',
    'src/GWM.History.psm1',
    'src/GWM.Logging.psm1',
    'config/settings.example.json',
    'config/repositories.example.json',
    'docs/CONFIGURATION.md',
    'docs/COMPATIBILITY.md',
    'docs/SECURITY.md',
    'docs/SPECIFICATION.md',
    'docs/SYNC-POLICY.md'
)

foreach ($relativePath in $packageFiles) {
    $sourcePath = Join-Path $ProjectRoot $relativePath
    if (-not [System.IO.File]::Exists($sourcePath)) {
        throw ("Required package file is missing: {0}" -f $relativePath)
    }
}

$archivePath = Join-Path $OutputDirectory 'GWM-portable.zip'
$checksumPath = $archivePath + '.sha256'
if (-not $Force -and ([System.IO.File]::Exists($archivePath) -or [System.IO.File]::Exists($checksumPath))) {
    throw 'Package output already exists. Use -Force only when intentionally replacing this package.'
}

[void][System.IO.Directory]::CreateDirectory($OutputDirectory)
$stagingRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('gwm-package-' + [guid]::NewGuid().ToString('N'))
$packageRoot = Join-Path $stagingRoot 'GWM'

try {
    [void][System.IO.Directory]::CreateDirectory($packageRoot)
    foreach ($relativePath in $packageFiles) {
        $sourcePath = Join-Path $ProjectRoot $relativePath
        $destinationPath = Join-Path $packageRoot $relativePath
        $destinationDirectory = Split-Path -Parent $destinationPath
        [void][System.IO.Directory]::CreateDirectory($destinationDirectory)
        Copy-Item -LiteralPath $sourcePath -Destination $destinationPath
    }

    if ($Force) {
        if ([System.IO.File]::Exists($archivePath)) { [System.IO.File]::Delete($archivePath) }
        if ([System.IO.File]::Exists($checksumPath)) { [System.IO.File]::Delete($checksumPath) }
    }

    Compress-Archive -Path $packageRoot -DestinationPath $archivePath -CompressionLevel Optimal
    $hash = (Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash.ToLowerInvariant()
    [System.IO.File]::WriteAllText(
        $checksumPath,
        ($hash + '  GWM-portable.zip' + [Environment]::NewLine),
        (New-Object System.Text.UTF8Encoding($false))
    )

    [pscustomobject]@{
        Archive = $archivePath
        SHA256 = $hash
        ChecksumFile = $checksumPath
        IncludedFiles = @($packageFiles)
    }
}
finally {
    if ([System.IO.Directory]::Exists($stagingRoot)) {
        Remove-Item -LiteralPath $stagingRoot -Recurse -Force
    }
}
