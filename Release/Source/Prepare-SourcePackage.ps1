[CmdletBinding()]
param(
  [string]$OutputDirectory = (Join-Path $PSScriptRoot 'Staging')
)

$ErrorActionPreference = 'Stop'
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$Stage = Join-Path $OutputDirectory 'sbStudioPWA-Source'
if (Test-Path -LiteralPath $OutputDirectory) { Remove-Item -LiteralPath $OutputDirectory -Recurse -Force }
New-Item -ItemType Directory -Path $Stage -Force | Out-Null

# Source package: full buildable source tree and project-owned modules.
# Explicitly do not copy Portable, compiler distributions, or prebuilt binaries.
$Include = @('Source','Modules','Examples','Documentation','BuildIDE.cmd')
foreach ($Item in $Include) {
  $From = Join-Path $RepoRoot $Item
  if (-not (Test-Path -LiteralPath $From)) { continue }
  $To = Join-Path $Stage $Item
  if (Test-Path -LiteralPath $From -PathType Container) {
    Copy-Item -LiteralPath $From -Destination $To -Recurse
  } else {
    Copy-Item -LiteralPath $From -Destination $To
  }
}

# Remove generated build outputs and all binary/runtime payloads from copied source.
$BinaryExtensions = @('.exe','.dll','.so','.dylib','.a','.lib','.o','.obj','.pdb','.ilk','.class','.jar','.wasm','.chm','.pbl','.res','.zip')
Get-ChildItem -LiteralPath $Stage -Recurse -File | Where-Object {
  $BinaryExtensions -contains $_.Extension.ToLowerInvariant()
} | Remove-Item -Force

Get-ChildItem -LiteralPath $Stage -Directory -Recurse | Where-Object {
  $_.Name -in @('Build','bin','obj','node_modules','.git')
} | Sort-Object FullName -Descending | Remove-Item -Recurse -Force

# Defensive exclusion: Portable must never appear in the source archive.
$Portable = Join-Path $Stage 'Portable'
if (Test-Path -LiteralPath $Portable) { Remove-Item -LiteralPath $Portable -Recurse -Force }

$Readme = @'
sbStudioPWA – Source package

This package contains the IDE source tree, project modules, examples, documentation
and build scripts. It does NOT contain the SpiderBasic Portable runtime, compiler,
SDK, Residents binaries, Libraries, or prebuilt executables.

Build prerequisites:
- A valid SpiderBasic installation and its matching source/runtime components.
- PureBasic 6.50 x64 for the Windows IDE build.
- For Linux/macOS, the corresponding supported native PureBasic compiler/toolchain.
- The build must use the SpiderBasic configuration (PB_JAVASCRIPT=1 and
  SPIDERBASIC_HOME pointing to the user's own SpiderBasic installation).

Windows:
- Review BuildIDE.cmd before use; it contains local path defaults.
- Invoke Source/PureBasicIDE/MakeWindows.cmd with the PureBasic installation path,
  after setting SPIDERBASIC_HOME and PB_JAVASCRIPT=1.
- The IDE output is generated under the selected Build directory.

Linux/macOS:
- Use Source/PureBasicIDE/Makefile with the matching native PureBasic compiler.
- Set PB_JAVASCRIPT=1, SPIDERBASIC_HOME and PB_PROCESSOR.
- Override IDE with an output path inside a separate build directory so the
  existing SpiderBasic installation is never overwritten.

Licensing:
- Review Source/LICENSE and Source/LICENSE-FANTAISIE before redistribution or
  modification. Third-party components retain their individual licenses.
- Tabler icons retain the MIT license and attribution included in the repository.
- This package does not grant a SpiderBasic or PureBasic license. Those products
  and their compiler/runtime components must be obtained separately.
'@
Set-Content -LiteralPath (Join-Path $Stage 'README-SOURCE.txt') -Value $Readme -Encoding UTF8

$Manifest = [ordered]@{
  product = 'sbStudioPWA'
  packageType = 'source'
  version = '1.0.0'
  includes = @('Source/','Modules/','Examples/','Documentation/','BuildIDE.cmd')
  excludes = @('Portable/','compiler binaries','SDK/runtime payloads','prebuilt executables','generated Build directories')
  buildTargets = @('Windows x64','Linux','macOS')
  prerequisites = @('Licensed SpiderBasic installation','PureBasic 6.50 native compiler','Platform build toolchain')
  licenseFiles = @('Source/LICENSE','Source/LICENSE-FANTAISIE','Source/PureBasicIDE/data/TablerTheme/LICENSE-Tabler-Icons.txt')
}
$Manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $Stage 'SourceManifest.json') -Encoding UTF8

$Archive = Join-Path $PSScriptRoot 'sbStudioPWA-Source-1.0.0.zip'
if (Test-Path -LiteralPath $Archive) { Remove-Item -LiteralPath $Archive -Force }
Compress-Archive -Path (Join-Path $Stage '*') -DestinationPath $Archive -CompressionLevel Optimal

Write-Host "Source package created: $Archive"
Write-Host "Portable included: False"
Write-Host "Prebuilt binaries included: False"
