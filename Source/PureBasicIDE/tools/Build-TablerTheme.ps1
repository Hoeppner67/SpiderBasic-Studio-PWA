# Build TablerTheme.zip from the checked-in SVG theme directory.
# Run from the repository root in Windows PowerShell.
$ErrorActionPreference = "Stop"

$source = Join-Path $PSScriptRoot "..\Source\PureBasicIDE\data\TablerTheme"
$source = [System.IO.Path]::GetFullPath($source)
$destination = Join-Path $PSScriptRoot "..\\..\\..\\Portable\\Themes\\TablerTheme.zip"

if (-not (Test-Path -LiteralPath $source -PathType Container)) {
    throw "Theme directory not found: $source"
}

$files = @(Get-ChildItem -LiteralPath $source -File | Sort-Object Name)
if ($files.Count -lt 2) {
    throw "Theme directory is incomplete. Expected Theme.prefs and SVG assets."
}
if (-not (Test-Path -LiteralPath (Join-Path $source "Theme.prefs"))) {
    throw "Theme.prefs is missing."
}

# Validate that every SVG filename referenced by Theme.prefs exists.
$prefs = Get-Content -LiteralPath (Join-Path $source "Theme.prefs") -Raw
$references = [regex]::Matches($prefs, '(?im)^\s*[^;=]+?=\s*([^\s;]+\.svg)\s*$')
$missing = @()
foreach ($match in $references) {
    $name = $match.Groups[1].Value
    if (-not (Test-Path -LiteralPath (Join-Path $source $name) -PathType Leaf)) {
        $missing += $name
    }
}
if ($missing.Count -gt 0) {
    throw "Missing SVG assets: $($missing -join ', ')"
}

$destinationDirectory = Split-Path -Parent $destination
if (-not (Test-Path -LiteralPath $destinationDirectory)) {
    New-Item -ItemType Directory -Path $destinationDirectory -Force | Out-Null
}

if (Test-Path -LiteralPath $destination) {
    Remove-Item -LiteralPath $destination -Force
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [System.IO.Compression.ZipFile]::Open(
    $destination,
    [System.IO.Compression.ZipArchiveMode]::Create
)
try {
    foreach ($file in $files) {
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
            $archive,
            $file.FullName,
            $file.Name,
            [System.IO.Compression.CompressionLevel]::Optimal
        ) | Out-Null
    }
}
finally {
    $archive.Dispose()
}

Write-Host "Created: $destination"
Write-Host "Files:   $($files.Count)"
Write-Host "SVG references validated: $($references.Count)"
