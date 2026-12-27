[CmdletBinding()]
param(
  [Parameter(Mandatory=$false)]
  [string]$SpiderBasicPath
)

$ErrorActionPreference = 'Stop'
$PackageRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$FilesRoot = Join-Path $PackageRoot 'Files'
$CatalogSource = Join-Path $FilesRoot 'Catalogs'
$ThemeSource = Join-Path $FilesRoot 'Themes\TablerTheme.zip'
$HelpSource = Join-Path $CatalogSource 'Deutsch\Hilfe'
$StudioExe = Join-Path $FilesRoot 'sbStudioPWA.exe'

function Fail([string]$Message) {
  Write-Host "ERROR: $Message" -ForegroundColor Red
  exit 1
}

if (-not (Test-Path -LiteralPath $StudioExe -PathType Leaf)) { Fail "sbStudioPWA.exe fehlt im Files-Verzeichnis." }
if (-not (Test-Path -LiteralPath $CatalogSource -PathType Container)) { Fail "Catalogs-Verzeichnis fehlt." }
if (-not (Test-Path -LiteralPath $ThemeSource -PathType Leaf)) { Fail "Themes\TablerTheme.zip fehlt." }
if (-not (Test-Path -LiteralPath (Join-Path $HelpSource 'index.html') -PathType Leaf)) { Fail "Deutsche SpiderBasic-Hilfe (Catalogs\Deutsch\Hilfe\index.html) fehlt." }

if ([string]::IsNullOrWhiteSpace($SpiderBasicPath)) {
  $SpiderBasicPath = Read-Host "Pfad zur vorhandenen SpiderBasic-Installation"
}
$SpiderBasicPath = (Resolve-Path -LiteralPath $SpiderBasicPath).Path
$OriginalExe = Join-Path $SpiderBasicPath 'SpiderBasic.exe'
$CatalogTarget = Join-Path $SpiderBasicPath 'Catalogs'
$ThemeTarget = Join-Path $SpiderBasicPath 'Themes'

if (-not (Test-Path -LiteralPath $OriginalExe -PathType Leaf)) { Fail "SpiderBasic.exe wurde im angegebenen Verzeichnis nicht gefunden." }
if (-not (Test-Path -LiteralPath $CatalogTarget -PathType Container)) { New-Item -ItemType Directory -Path $CatalogTarget -Force | Out-Null }
if (-not (Test-Path -LiteralPath $ThemeTarget -PathType Container)) { New-Item -ItemType Directory -Path $ThemeTarget -Force | Out-Null }

Write-Host "Ziel: $SpiderBasicPath"
Write-Host "Die Originaldatei SpiderBasic.exe bleibt unverändert."
Write-Host "Es werden Studio-EXE, alle Kataloge, deutsche HTML-Hilfe und TablerTheme.zip kopiert."
$Confirm = Read-Host "Installation fortsetzen? (J/N)"
if ($Confirm -notin @('J','j','Y','y')) { Write-Host "Abgebrochen."; exit 0 }

$Log = Join-Path $PackageRoot ("Install-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + ".log")
$InstalledExe = Join-Path $SpiderBasicPath 'sbStudioPWA.exe'
Copy-Item -LiteralPath $StudioExe -Destination $InstalledExe -Force

$CatalogFiles = Get-ChildItem -LiteralPath $CatalogSource -Recurse -File -Filter '*.catalog'
foreach ($File in $CatalogFiles) {
  $Relative = $File.FullName.Substring($CatalogSource.Length).TrimStart('\','/')
  $Destination = Join-Path $CatalogTarget $Relative
  $DestinationDirectory = Split-Path -Parent $Destination
  if (-not (Test-Path -LiteralPath $DestinationDirectory -PathType Container)) {
    New-Item -ItemType Directory -Path $DestinationDirectory -Force | Out-Null
  }
  Copy-Item -LiteralPath $File.FullName -Destination $Destination -Force
}
Copy-Item -LiteralPath $ThemeSource -Destination (Join-Path $ThemeTarget 'TablerTheme.zip') -Force
$HelpTarget = Join-Path $CatalogTarget 'Deutsch\Hilfe'
if (-not (Test-Path -LiteralPath $HelpTarget -PathType Container)) { New-Item -ItemType Directory -Path $HelpTarget -Force | Out-Null }
$HelpFiles = Get-ChildItem -LiteralPath $HelpSource -Recurse -File -Filter '*.html'
foreach ($File in $HelpFiles) {
  $Relative = $File.FullName.Substring($HelpSource.Length).TrimStart('\','/')
  $Destination = Join-Path $HelpTarget $Relative
  $DestinationDirectory = Split-Path -Parent $Destination
  if (-not (Test-Path -LiteralPath $DestinationDirectory -PathType Container)) { New-Item -ItemType Directory -Path $DestinationDirectory -Force | Out-Null }
  Copy-Item -LiteralPath $File.FullName -Destination $Destination -Force
}

@(
  "sbStudioPWA installation"
  "Date: $(Get-Date -Format o)"
  "Target: $SpiderBasicPath"
  "Installed: sbStudioPWA.exe"
  "Catalog files copied: $($CatalogFiles.Count)"
  "Installed: Themes\TablerTheme.zip"
  "German help HTML files copied: $($HelpFiles.Count)"
  "Installed: Catalogs\Deutsch\Hilfe"
  "Original SpiderBasic.exe unchanged"
  "No Portable directory is required or created"
) | Set-Content -LiteralPath $Log -Encoding UTF8

Write-Host "Installation abgeschlossen." -ForegroundColor Green
Write-Host "Protokoll: $Log"
