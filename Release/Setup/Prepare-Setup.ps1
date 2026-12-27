[CmdletBinding()]
param(
  [string]$OutputDirectory = (Join-Path $PSScriptRoot 'Staging')
)

$ErrorActionPreference = 'Stop'
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$CatalogSource = Join-Path $RepoRoot 'Portable\Catalogs'
$ThemeSource = Join-Path $RepoRoot 'Portable\Themes\TablerTheme.zip'
$HelpSource = Join-Path $RepoRoot 'Source\Documentation\SpiderBasic\Deutsch'
$ExeCandidates = @(
  (Join-Path $RepoRoot 'Build\x64\sbStudioPWA.exe'),
  (Join-Path $RepoRoot 'Build\x64\SpiderBasic.exe'),
  (Join-Path $RepoRoot 'Source\PureBasicIDE\Build\x64\sbStudioPWA.exe'),
  (Join-Path $RepoRoot 'Source\PureBasicIDE\Build\x64\SpiderBasic.exe')
)

if (-not (Test-Path -LiteralPath $CatalogSource -PathType Container)) { throw "Repository-Katalogquelle fehlt: $CatalogSource" }
if (-not (Test-Path -LiteralPath $ThemeSource -PathType Leaf)) { throw "TablerTheme.zip fehlt: $ThemeSource" }
if (-not (Test-Path -LiteralPath (Join-Path $HelpSource 'index.html') -PathType Leaf)) { throw "Deutsche SpiderBasic-Hilfe fehlt: $HelpSource" }
$Exe = $ExeCandidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (-not $Exe) { throw "Kein fertiges x64-Build gefunden. Erwartet sbStudioPWA.exe oder SpiderBasic.exe in Build\x64." }

if (Test-Path -LiteralPath $OutputDirectory) { Remove-Item -LiteralPath $OutputDirectory -Recurse -Force }
$Files = Join-Path $OutputDirectory 'Files'
New-Item -ItemType Directory -Path (Join-Path $Files 'Catalogs') -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $Files 'Themes') -Force | Out-Null

Copy-Item -LiteralPath $Exe -Destination (Join-Path $Files 'sbStudioPWA.exe')
Get-ChildItem -LiteralPath $CatalogSource -Recurse -File -Filter '*.catalog' | ForEach-Object {
  $Relative = $_.FullName.Substring($CatalogSource.Length).TrimStart('\','/')
  $Target = Join-Path (Join-Path $Files 'Catalogs') $Relative
  $TargetDirectory = Split-Path -Parent $Target
  if (-not (Test-Path -LiteralPath $TargetDirectory)) { New-Item -ItemType Directory -Path $TargetDirectory -Force | Out-Null }
  Copy-Item -LiteralPath $_.FullName -Destination $Target
}
Copy-Item -LiteralPath $ThemeSource -Destination (Join-Path $Files 'Themes\TablerTheme.zip')
$HelpTarget = Join-Path $Files 'Catalogs\Deutsch\Hilfe'
New-Item -ItemType Directory -Path $HelpTarget -Force | Out-Null
Get-ChildItem -LiteralPath $HelpSource -Recurse -File -Filter '*.html' | ForEach-Object {
  $Relative = $_.FullName.Substring($HelpSource.Length).TrimStart('\','/')
  $Target = Join-Path $HelpTarget $Relative
  $TargetDirectory = Split-Path -Parent $Target
  if (-not (Test-Path -LiteralPath $TargetDirectory)) { New-Item -ItemType Directory -Path $TargetDirectory -Force | Out-Null }
  Copy-Item -LiteralPath $_.FullName -Destination $Target
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Install.ps1') -Destination $OutputDirectory
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Install.cmd') -Destination $OutputDirectory

$Manifest = [ordered]@{
  product = 'sbStudioPWA'
  packageType = 'setup'
  version = '1.0.0'
  executable = 'Files/sbStudioPWA.exe'
  catalogsDirectory = 'Files/Catalogs'
  catalogFileCount = @(Get-ChildItem -LiteralPath (Join-Path $Files 'Catalogs') -Recurse -File -Filter '*.catalog').Count
  germanHelpDirectory = 'Files/Catalogs/Deutsch/Hilfe'
  germanHelpHtmlFileCount = @(Get-ChildItem -LiteralPath $HelpTarget -Recurse -File -Filter '*.html').Count
  theme = 'Files/Themes/TablerTheme.zip'
  portableDirectoryIncluded = $false
  sourcePackageIncluded = $false
}
$Manifest | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $OutputDirectory 'InstallManifest.json') -Encoding UTF8

$ArchivePath = Join-Path $PSScriptRoot ("sbStudioPWA-Setup-" + $Manifest.version + ".zip")
if (Test-Path -LiteralPath $ArchivePath) { Remove-Item -LiteralPath $ArchivePath -Force }
Compress-Archive -Path (Join-Path $OutputDirectory '*') -DestinationPath $ArchivePath -CompressionLevel Optimal

Write-Host "Setup-Staging erstellt: $OutputDirectory"
Write-Host "Katalogdateien: $($Manifest.catalogFileCount)"
Write-Host "Deutsche Hilfe: $($Manifest.germanHelpHtmlFileCount) HTML-Dateien"
Write-Host "Download-Paket erstellt: $ArchivePath"
Write-Host "Portable wurde nicht in das Staging kopiert."
