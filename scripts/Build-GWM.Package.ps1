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
    'Start-GWM-GUI.cmd',
    'README.md',
    'CHANGELOG.md',
    'LICENSE',
    'scripts/GWM.ps1',
    'scripts/GWM.Gui.ps1',
    'src/GWM.Core.psm1',
    'src/GWM.GuiReports.psm1',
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

[void][System.IO.Directory]::CreateDirectory($OutputDirectory)
if ([System.IO.Directory]::Exists($archivePath) -or [System.IO.Directory]::Exists($checksumPath)) {
    throw 'Package output path is occupied by a directory; refusing to replace it.'
}
if (-not $Force -and ([System.IO.File]::Exists($archivePath) -or [System.IO.File]::Exists($checksumPath))) {
    throw 'Package output already exists. Use -Force only when intentionally replacing this package.'
}

# Stage on the destination volume. Existing artifacts are not touched until
# both the ZIP and its checksum have been created successfully.
$stagingRoot = Join-Path $OutputDirectory ('.gwm-package-' + [guid]::NewGuid().ToString('N'))
$packageRoot = Join-Path $stagingRoot 'GWM'
$stagedArchive = Join-Path $stagingRoot 'GWM-portable.zip'
$stagedChecksum = $stagedArchive + '.sha256'
$backupArchive = Join-Path $stagingRoot 'previous-GWM-portable.zip'
$backupChecksum = $backupArchive + '.sha256'
$preserveStaging = $false
$publishedArchive = $false
$publishedChecksum = $false
$backedUpArchive = $false
$backedUpChecksum = $false

try {
    [void][System.IO.Directory]::CreateDirectory($packageRoot)
    foreach ($relativePath in $packageFiles) {
        $sourcePath = Join-Path $ProjectRoot $relativePath
        $destinationPath = Join-Path $packageRoot $relativePath
        $destinationDirectory = Split-Path -Parent $destinationPath
        [void][System.IO.Directory]::CreateDirectory($destinationDirectory)
        Copy-Item -LiteralPath $sourcePath -Destination $destinationPath
    }

    Compress-Archive -Path $packageRoot -DestinationPath $stagedArchive -CompressionLevel Optimal
    $hash = (Get-FileHash -LiteralPath $stagedArchive -Algorithm SHA256).Hash.ToLowerInvariant()
    [System.IO.File]::WriteAllText(
        $stagedChecksum,
        ($hash + '  GWM-portable.zip' + [Environment]::NewLine),
        (New-Object System.Text.UTF8Encoding($false))
    )

    try {
        if ([System.IO.File]::Exists($archivePath)) {
            [System.IO.File]::Move($archivePath, $backupArchive)
            $backedUpArchive = $true
        }
        if ([System.IO.File]::Exists($checksumPath)) {
            [System.IO.File]::Move($checksumPath, $backupChecksum)
            $backedUpChecksum = $true
        }

        [System.IO.File]::Move($stagedArchive, $archivePath)
        $publishedArchive = $true
        [System.IO.File]::Move($stagedChecksum, $checksumPath)
        $publishedChecksum = $true
    }
    catch {
        $promotionError = $_.Exception.Message
        try {
            if ($publishedChecksum -and [System.IO.File]::Exists($checksumPath)) { [System.IO.File]::Delete($checksumPath) }
            if ($publishedArchive -and [System.IO.File]::Exists($archivePath)) { [System.IO.File]::Delete($archivePath) }
            if ($backedUpArchive -and [System.IO.File]::Exists($backupArchive)) { [System.IO.File]::Move($backupArchive, $archivePath) }
            if ($backedUpChecksum -and [System.IO.File]::Exists($backupChecksum)) { [System.IO.File]::Move($backupChecksum, $checksumPath) }
        }
        catch {
            $preserveStaging = $true
            throw ("Package promotion failed: {0}. Rollback also failed: {1}. Previous artifacts, if any, are preserved in '{2}'." -f $promotionError, $_.Exception.Message, $stagingRoot)
        }
        throw ("Package promotion failed; previous artifacts were restored: {0}" -f $promotionError)
    }

    [pscustomobject]@{
        Archive = $archivePath
        SHA256 = $hash
        ChecksumFile = $checksumPath
        IncludedFiles = @($packageFiles)
    }
}
finally {
    if (-not $preserveStaging -and [System.IO.Directory]::Exists($stagingRoot)) {
        Remove-Item -LiteralPath $stagingRoot -Recurse -Force
    }
}
