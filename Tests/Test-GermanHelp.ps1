[CmdletBinding()]
param(
  [string]$HelpRoot = (Join-Path $PSScriptRoot "..\Source\Documentation\SpiderBasic\Deutsch")
)

$ErrorActionPreference = "Stop"
$HelpRoot = (Resolve-Path $HelpRoot).Path
$failures = [System.Collections.Generic.List[string]]::new()
$checks = 0

function Assert-Check([bool]$Condition, [string]$Message) {
  $script:checks++
  if (-not $Condition) { $script:failures.Add($Message) }
}

$htmlFiles = @(Get-ChildItem -LiteralPath $HelpRoot -Filter "*.html" -File -Recurse)
Assert-Check ($htmlFiles.Count -gt 0) "Keine HTML-Seiten im Hilfeordner gefunden."

foreach ($file in $htmlFiles) {
  $content = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
  $relative = $file.FullName.Substring($HelpRoot.Length).TrimStart('\')
  Assert-Check ($content -match '(?i)<html[^>]+lang=["'']de["'']') "${relative}: lang=""de"" fehlt."
  Assert-Check ($content -match '(?i)<meta[^>]+charset=["'']utf-8["'']') "${relative}: UTF-8-Kennzeichnung fehlt."

  $ids = [regex]::Matches($content, '(?i)\bid\s*=\s*["'']([^"'']+)["'']') | ForEach-Object { $_.Groups[1].Value }
  $duplicates = @($ids | Group-Object | Where-Object Count -gt 1)
  Assert-Check ($duplicates.Count -eq 0) "${relative}: doppelte IDs: $($duplicates.Name -join ', ')"

  $remoteAsset = $content -match '(?is)<(?:script|link|img|iframe)[^>]+(?:src|href)\s*=\s*["'']https?://'
  Assert-Check (-not $remoteAsset) "${relative}: externe Ressource wird eingebunden."

  foreach ($match in [regex]::Matches($content, '(?i)\b(?:href|src)\s*=\s*["'']([^"'']+)["'']')) {
    $target = $match.Groups[1].Value
    if ($target -match '^(?i)(https?:|mailto:|javascript:|data:|tel:)' -or $target.StartsWith('#')) {
      if ($target.StartsWith('#')) {
        $anchor = [uri]::UnescapeDataString($target.Substring(1))
        Assert-Check ($ids -contains $anchor) "${relative}: Sprungmarke '$anchor' fehlt."
      }
      continue
    }

    $hashIndex = $target.IndexOf('#')
    if ($hashIndex -ge 0) {
      $targetPath = [uri]::UnescapeDataString($target.Substring(0, $hashIndex))
      $fragment = $target.Substring($hashIndex + 1)
    } else {
      $targetPath = [uri]::UnescapeDataString($target)
      $fragment = ""
    }
    if ([string]::IsNullOrWhiteSpace($targetPath)) { $targetFile = $file.FullName }
    else { $targetFile = [IO.Path]::GetFullPath((Join-Path $file.DirectoryName $targetPath)) }

    Assert-Check (Test-Path -LiteralPath $targetFile -PathType Leaf) "${relative}: lokaler Link '$targetPath' zeigt auf keine Datei."
    if ((Test-Path -LiteralPath $targetFile -PathType Leaf) -and $fragment) {
      $targetContent = Get-Content -LiteralPath $targetFile -Raw -Encoding UTF8
      $targetIds = [regex]::Matches($targetContent, '(?i)\bid\s*=\s*["'']([^"'']+)["'']') | ForEach-Object { $_.Groups[1].Value }
      $anchor = [uri]::UnescapeDataString($fragment)
      Assert-Check ($targetIds -contains $anchor) "${relative}: Linkziel '$target' enthält die Sprungmarke nicht."
    }
  }
}

$expected = @{
  "datenbank.html" = 30
  "regulaere_ausdruecke.html" = 7
  "http.html" = 5
  "websocket.html" = 5
  "zwischenablage.html" = 1
  "sortierung.html" = 4
  "runtime.html" = 7
  "system.html" = 14
}
foreach ($entry in $expected.GetEnumerator()) {
  $filePath = Join-Path $HelpRoot $entry.Key
  if (Test-Path -LiteralPath $filePath) {
    $content = Get-Content -LiteralPath $filePath -Raw -Encoding UTF8
    $count = [regex]::Matches($content, '<h3\s+class=["'']sig["'']>').Count
    Assert-Check ($count -eq $entry.Value) "$($entry.Key): $count Funktionssignaturen gefunden, erwartet $($entry.Value)."
  } else {
    Assert-Check $false "$($entry.Key): Referenzseite fehlt."
  }
}

Write-Host "Deutsche SpiderBasic-Hilfe: $($htmlFiles.Count) HTML-Seiten geprüft; $checks Einzelprüfungen."
if ($failures.Count -gt 0) {
  Write-Host "FEHLER:" -ForegroundColor Red
  foreach ($failure in $failures) { Write-Host " - $failure" -ForegroundColor Red }
  exit 1
}
Write-Host "PASS: Struktur, lokale Links und ausgewählte Funktionsumfänge sind konsistent." -ForegroundColor Green
exit 0
