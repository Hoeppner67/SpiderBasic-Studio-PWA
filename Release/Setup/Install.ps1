[CmdletBinding()]
param(
  [Parameter(Mandatory=$false)]
  [string]$SpiderBasicPath,
  [switch]$Elevated
)

$ErrorActionPreference = 'Stop'

# Installing into Program Files requires administrator privileges.
$Principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$IsAdministrator = $Principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $IsAdministrator) {
  if ([string]::IsNullOrWhiteSpace($SpiderBasicPath)) {
    $SpiderBasicPath = Read-Host "Path to the existing SpiderBasic installation"
  }
  try {
    $SpiderBasicPath = (Resolve-Path -LiteralPath $SpiderBasicPath).Path
  } catch {
    Write-Host "ERROR: The selected SpiderBasic directory does not exist." -ForegroundColor Red
    exit 1
  }

  Write-Host "Administrator permission is required to install into the SpiderBasic program directory."
  $ScriptPath = $PSCommandPath.Replace('"','""')
  $InstallPath = $SpiderBasicPath.Replace('"','""')
  $Arguments = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -SpiderBasicPath "{1}" -Elevated' -f $ScriptPath, $InstallPath
  try {
    $Process = Start-Process -FilePath "powershell.exe" -Verb RunAs -ArgumentList $Arguments -Wait -PassThru
    exit $Process.ExitCode
  } catch {
    Write-Host "ERROR: Administrator permission was not granted. No files were installed." -ForegroundColor Red
    exit 1
  }
}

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

if (-not (Test-Path -LiteralPath $StudioExe -PathType Leaf)) { Fail "sbStudioPWA.exe is missing from the Files directory." }
if (-not (Test-Path -LiteralPath $CatalogSource -PathType Container)) { Fail "The Catalogs directory is missing." }
if (-not (Test-Path -LiteralPath $ThemeSource -PathType Leaf)) { Fail "Themes\TablerTheme.zip is missing." }
if (-not (Test-Path -LiteralPath (Join-Path $HelpSource 'index.html') -PathType Leaf)) { Fail "German SpiderBasic help (Catalogs\Deutsch\Hilfe\index.html) is missing." }

if ([string]::IsNullOrWhiteSpace($SpiderBasicPath)) {
  $SpiderBasicPath = Read-Host "Path to the existing SpiderBasic installation"
}
$SpiderBasicPath = (Resolve-Path -LiteralPath $SpiderBasicPath).Path
$OriginalExe = Join-Path $SpiderBasicPath 'SpiderBasic.exe'
$CatalogTarget = Join-Path $SpiderBasicPath 'Catalogs'
$ThemeTarget = Join-Path $SpiderBasicPath 'Themes'

if (-not (Test-Path -LiteralPath $OriginalExe -PathType Leaf)) { Fail "SpiderBasic.exe was not found in the selected directory." }
if (-not (Test-Path -LiteralPath $CatalogTarget -PathType Container)) { New-Item -ItemType Directory -Path $CatalogTarget -Force | Out-Null }
if (-not (Test-Path -LiteralPath $ThemeTarget -PathType Container)) { New-Item -ItemType Directory -Path $ThemeTarget -Force | Out-Null }

Write-Host "Target: $SpiderBasicPath"
Write-Host "The original SpiderBasic.exe will remain unchanged."
Write-Host "The Studio executable, all language catalogs, German HTML help, and TablerTheme.zip will be installed."
$Confirm = Read-Host "Continue installation? (Y/N)"
if ($Confirm -notin @('J','j','Y','y')) { Write-Host "Installation cancelled."; exit 0 }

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

Write-Host "Installation completed successfully." -ForegroundColor Green
Write-Host "Log file: $Log"
