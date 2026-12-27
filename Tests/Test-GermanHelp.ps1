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
Assert-Check ($htmlFiles.Count -eq 56) "Erwartet werden 56 HTML-Seiten, gefunden wurden $($htmlFiles.Count)."

foreach ($file in $htmlFiles) {
  $content = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
  $relative = $file.FullName.Substring($HelpRoot.Length).TrimStart('\')
  Assert-Check ($content -match '(?i)<html[^>]+lang=["'']de["'']') "${relative}: lang=""de"" fehlt."
  Assert-Check ($content -match '(?i)<meta[^>]+charset=["'']utf-8["'']') "${relative}: UTF-8-Kennzeichnung fehlt."
  Assert-Check ($content -match '(?is)<head>.*?</head>') "${relative}: HEAD-Abschnitt fehlt oder ist nicht geschlossen."
  Assert-Check ($content -match '(?is)<body>.*?</body>') "${relative}: BODY-Abschnitt fehlt oder ist nicht geschlossen."

  $ids = [regex]::Matches($content, '(?i)\bid\s*=\s*["'']([^"'']+)["'']') | ForEach-Object { $_.Groups[1].Value }
  $duplicates = @($ids | Group-Object | Where-Object Count -gt 1)
  Assert-Check ($duplicates.Count -eq 0) "${relative}: doppelte IDs: $($duplicates.Name -join ', ')"

  $remoteAsset = ($content -match '(?is)<(?:script|link|img|iframe)[^>]+(?:src|href)\s*=\s*["'']https?://') -or ($content -match '(?is)@import\s+["'']https?://') -or ($content -match '(?i)url\(\s*["'']?https?://')
  Assert-Check (-not $remoteAsset) "${relative}: externe Ressource wird eingebunden."

  foreach ($match in [regex]::Matches($content, '(?i)\b(?:href|src)\s*=\s*["'']([^"'']+)["'']')) {
    $target = $match.Groups[1].Value
    if ($target -match '^(https?:|mailto:|javascript:|data:|tel:)' -or $target.StartsWith('#')) {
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

$indexPath = Join-Path $HelpRoot "index.html"
if (Test-Path -LiteralPath $indexPath) {
  $indexContent = Get-Content -LiteralPath $indexPath -Raw -Encoding UTF8
  foreach ($page in @("sprachreferenz.html", "kontrollstrukturen.html", "prozeduren_strukturen.html", "container.html", "strings.html", "mathematik.html", "datum_zeit.html", "dateisystem.html", "dateien.html", "json.html", "datenbank.html", "regulaere_ausdruecke.html", "http.html", "websocket.html", "zwischenablage.html", "sortierung.html", "runtime.html", "system.html", "befehlsindex.html", "befehle_a_h.html", "befehle_i_m.html", "befehle_n_s.html", "befehle_t_z.html", "window.html", "gadget.html", "image.html", "inapp_purchase.html", "accelerometer.html", "geolocation.html", "notification.html", "keyboard.html", "mouse.html", "joystick.html", "touchscreen.html", "desktop.html", "font.html", "packer.html", "2ddrawing.html", "dialog.html", "sound.html", "toolbar.html", "menu.html", "screen.html", "cipher.html", "memory.html", "preference.html", "sprite.html", "vectordrawing.html", "xml.html", "array.html", "clipboard.html", "debugger.html", "requester.html", "sort.html", "mobile.html")) {
    Assert-Check ($indexContent.Contains($page)) "index.html: '$page' ist nicht verlinkt."
  }
}

$commandIndex = Get-Content -LiteralPath (Join-Path $HelpRoot "befehlsindex.html") -Raw -Encoding UTF8
$commandCount = [regex]::Matches($commandIndex, '<li data-search="').Count
Assert-Check ($commandCount -eq 857) "befehlsindex.html: $commandCount Einträge gefunden, erwartet 857."

$libraryPages = @{
  "2DDrawing.txt" = "2ddrawing.html"
  "Accelerometer.txt" = "accelerometer.html"
  "Array.txt" = "array.html"
  "Cipher.txt" = "cipher.html"
  "Clipboard.txt" = "clipboard.html"
  "Database.txt" = "datenbank.html"
  "Date.txt" = "datum_zeit.html"
  "Debugger.txt" = "debugger.html"
  "Desktop.txt" = "desktop.html"
  "Dialog.txt" = "dialog.html"
  "File.txt" = "dateien.html"
  "FileSystem.txt" = "dateisystem.html"
  "Font.txt" = "font.html"
  "Gadget.txt" = "gadget.html"
  "Geolocation.txt" = "geolocation.html"
  "Http.txt" = "http.html"
  "Image.txt" = "image.html"
  "InAppPurchase.txt" = "inapp_purchase.html"
  "Joystick.txt" = "joystick.html"
  "Json.txt" = "json.html"
  "Keyboard.txt" = "keyboard.html"
  "List.txt" = "container.html"
  "Map.txt" = "container.html"
  "Math.txt" = "mathematik.html"
  "Memory.txt" = "memory.html"
  "Menu.txt" = "menu.html"
  "Mobile.txt" = "mobile.html"
  "Mouse.txt" = "mouse.html"
  "Notification.txt" = "notification.html"
  "Packer.txt" = "packer.html"
  "Preference.txt" = "preference.html"
  "RegularExpression.txt" = "regulaere_ausdruecke.html"
  "Requester.txt" = "requester.html"
  "Runtime.txt" = "runtime.html"
  "Screen.txt" = "screen.html"
  "Sort.txt" = "sort.html"
  "Sound.txt" = "sound.html"
  "Sprite.txt" = "sprite.html"
  "String.txt" = "strings.html"
  "System.txt" = "system.html"
  "Toolbar.txt" = "toolbar.html"
  "TouchScreen.txt" = "touchscreen.html"
  "VectorDrawing.txt" = "vectordrawing.html"
  "WebSocket.txt" = "websocket.html"
  "Window.txt" = "window.html"
  "Xml.txt" = "xml.html"
}
$englishRoot = Join-Path (Split-Path $HelpRoot -Parent) "English"
$sourceFunctionCount = 0
foreach ($entry in $libraryPages.GetEnumerator()) {
  $sourcePath = Join-Path $englishRoot $entry.Key
  $targetPath = Join-Path $HelpRoot $entry.Value
  Assert-Check (Test-Path -LiteralPath $sourcePath -PathType Leaf) "Englische Quelldatei '$($entry.Key)' fehlt."
  Assert-Check (Test-Path -LiteralPath $targetPath -PathType Leaf) "Deutsche Referenzseite '$($entry.Value)' fehlt."
  if ((Test-Path -LiteralPath $sourcePath -PathType Leaf) -and (Test-Path -LiteralPath $targetPath -PathType Leaf)) {
    $targetContent = Get-Content -LiteralPath $targetPath -Raw -Encoding UTF8
    foreach ($line in (Get-Content -LiteralPath $sourcePath -Encoding UTF8)) {
      if ($line -match '^\s*@Function\s+(.+) -LiteralPath (Join-Path $HelpRoot "window.html") -Raw -Encoding UTF8
$windowCommandCount = [regex]::Matches($windowPage, '<article id="').Count
Assert-Check ($windowCommandCount -eq 41) "window.html: $windowCommandCount Befehle gefunden, erwartet 41."

$gadgetPage = Get-Content -LiteralPath (Join-Path $HelpRoot "gadget.html") -Raw -Encoding UTF8
$gadgetCommandCount = [regex]::Matches($gadgetPage, '<article id="').Count
Assert-Check ($gadgetCommandCount -eq 73) "gadget.html: $gadgetCommandCount Befehle gefunden, erwartet 73."

$imagePage = Get-Content -LiteralPath (Join-Path $HelpRoot "image.html") -Raw -Encoding UTF8
$imageCommandCount = [regex]::Matches($imagePage, '<article id="').Count
Assert-Check ($imageCommandCount -eq 17) "image.html: $imageCommandCount Befehle gefunden, erwartet 17."

$libraryCounts = @{
  "inapp_purchase.html" = 9
  "accelerometer.html" = 6
  "geolocation.html" = 8
  "notification.html" = 8
  "keyboard.html" = 5
  "mouse.html" = 10
  "joystick.html" = 7
  "touchscreen.html" = 6
  "desktop.html" = 16
  "font.html" = 4
  "packer.html" = 4
  "2ddrawing.html" = 30
  "dialog.html" = 12
  "sound.html" = 14
  "toolbar.html" = 11
  "menu.html" = 20
  "screen.html" = 15
  "cipher.html" = 22
  "memory.html" = 26
  "preference.html" = 27
  "sprite.html" = 22
  "vectordrawing.html" = 60
  "xml.html" = 42
  "array.html" = 3
  "clipboard.html" = 1
  "debugger.html" = 3
  "requester.html" = 4
  "sort.html" = 4
  "mobile.html" = 36
}
$cipherPage = Get-Content -LiteralPath (Join-Path $HelpRoot "cipher.html") -Raw -Encoding UTF8
$cipherArticles = [regex]::Matches($cipherPage, '(?is)<article\b[^>]*>.*?</article>')
Assert-Check ($cipherArticles.Count -eq 22) "cipher.html: $($cipherArticles.Count) Detailartikel gefunden, erwartet 22."
foreach ($article in $cipherArticles) {
  $articleText = $article.Value
  $command = [regex]::Match($articleText, '(?is)<h2>([^<]+)</h2>').Groups[1].Value
  Assert-Check ($articleText -match '(?is)<h3>Parameter</h3>') "cipher.html / $command`: Parameterabschnitt fehlt."
  Assert-Check ($articleText -match '(?is)<h3>Rückgabewert</h3>') "cipher.html / $command`: Rückgabewertabschnitt fehlt."
  Assert-Check ($articleText -match '(?is)<h3>Hinweise</h3>') "cipher.html / $command`: Hinweisabschnitt fehlt."
}

$detailPages = @{ "gadget.html" = 73; "mobile.html" = 36; "vectordrawing.html" = 60; "xml.html" = 42; "sprite.html" = 22; "preference.html" = 27; "array.html" = 3; "clipboard.html" = 1; "requester.html" = 4; "sort.html" = 4; "debugger.html" = 3; "memory.html" = 26 }
foreach ($entry in $detailPages.GetEnumerator()) {
  $detailPage = Get-Content -LiteralPath (Join-Path $HelpRoot $entry.Key) -Raw -Encoding UTF8
  $detailArticles = [regex]::Matches($detailPage, '(?is)<article\b[^>]*>.*?</article>')
  Assert-Check ($detailArticles.Count -eq $entry.Value) "$($entry.Key): $($detailArticles.Count) Detailartikel gefunden, erwartet $($entry.Value)."
  foreach ($article in $detailArticles) {
    foreach ($section in @("Parameter", "Rückgabewert", "Hinweise")) {
      Assert-Check ($article.Value.Contains("<h3>$section</h3>")) "$($entry.Key): Abschnitt '$section' fehlt."
    }
  }
}

foreach ($entry in $libraryCounts.GetEnumerator()) {
  $libraryPage = Get-Content -LiteralPath (Join-Path $HelpRoot $entry.Key) -Raw -Encoding UTF8
  $count = [regex]::Matches($libraryPage, '<article id="').Count
  Assert-Check ($count -eq $entry.Value) "$($entry.Key): $count Befehle gefunden, erwartet $($entry.Value)."
}

$expandedReferences = @{
  "runtime.html" = 7
  "system.html" = 14
  "websocket.html" = 5
  "regulaere_ausdruecke.html" = 7
  "http.html" = 5
}
foreach ($entry in $expandedReferences.GetEnumerator()) {
  $referencePage = Get-Content -LiteralPath (Join-Path $HelpRoot $entry.Key) -Raw -Encoding UTF8
  $signatures = [regex]::Matches($referencePage, '<h3 class=["'']sig["'']>')
  $parameterSections = [regex]::Matches($referencePage, '<h3>Parameter</h3>')
  $returnSections = [regex]::Matches($referencePage, '<h3>Rückgabewert</h3>')
  $hintSections = [regex]::Matches($referencePage, '<h3>Hinweise</h3>')
  Assert-Check ($signatures.Count -eq $entry.Value) "$($entry.Key): $($signatures.Count) Funktionssignaturen gefunden, erwartet $($entry.Value)."
  Assert-Check ($parameterSections.Count -eq $entry.Value) "$($entry.Key): $($parameterSections.Count) Parameterabschnitte gefunden, erwartet $($entry.Value)."
  Assert-Check ($returnSections.Count -eq $entry.Value) "$($entry.Key): $($returnSections.Count) Rückgabewertabschnitte gefunden, erwartet $($entry.Value)."
  Assert-Check ($hintSections.Count -eq $entry.Value) "$($entry.Key): $($hintSections.Count) Hinweisabschnitte gefunden, erwartet $($entry.Value)."
}

$jsonPage = Get-Content -LiteralPath (Join-Path $HelpRoot "json.html") -Raw -Encoding UTF8
$jsonArticles = [regex]::Matches($jsonPage, '<article class=["'']json-command-detail["'']')
Assert-Check ($jsonArticles.Count -eq 50) "json.html: $($jsonArticles.Count) Einzelreferenzen gefunden, erwartet 50."
foreach ($article in $jsonArticles) {
  foreach ($section in @("Parameter", "Rückgabewert", "Hinweise")) {
    Assert-Check ($article.Value.Contains("<h4>$section</h4>")) "json.html: Abschnitt '$section' fehlt."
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
) {
        $sourceFunctionCount++
        $signature = $Matches[1]
        $functionName = [regex]::Match($signature, '([A-Za-z][A-Za-z0-9]*)\s*\(').Groups[1].Value
        Assert-Check (-not [string]::IsNullOrWhiteSpace($functionName)) "$($entry.Key): Funktionsname konnte aus '$signature' nicht gelesen werden."
        if ($functionName) {
          Assert-Check ($targetContent.Contains($functionName)) "$($entry.Value): Funktion '$functionName' aus $($entry.Key) fehlt."
        }
      }
    }
  }
}
Assert-Check ($libraryPages.Count -eq 46) "Es werden 46 offizielle Bibliotheksdateien erwartet, gefunden wurden $($libraryPages.Count)."
Assert-Check ($sourceFunctionCount -eq 857) "Die 46 Quelldateien enthalten $sourceFunctionCount Funktionsdeklarationen, erwartet 857."

$windowPage = Get-Content -LiteralPath (Join-Path $HelpRoot "window.html") -Raw -Encoding UTF8
$windowCommandCount = [regex]::Matches($windowPage, '<article id="').Count
Assert-Check ($windowCommandCount -eq 41) "window.html: $windowCommandCount Befehle gefunden, erwartet 41."

$gadgetPage = Get-Content -LiteralPath (Join-Path $HelpRoot "gadget.html") -Raw -Encoding UTF8
$gadgetCommandCount = [regex]::Matches($gadgetPage, '<article id="').Count
Assert-Check ($gadgetCommandCount -eq 73) "gadget.html: $gadgetCommandCount Befehle gefunden, erwartet 73."

$imagePage = Get-Content -LiteralPath (Join-Path $HelpRoot "image.html") -Raw -Encoding UTF8
$imageCommandCount = [regex]::Matches($imagePage, '<article id="').Count
Assert-Check ($imageCommandCount -eq 17) "image.html: $imageCommandCount Befehle gefunden, erwartet 17."

$libraryCounts = @{
  "inapp_purchase.html" = 9
  "accelerometer.html" = 6
  "geolocation.html" = 8
  "notification.html" = 8
  "keyboard.html" = 5
  "mouse.html" = 10
  "joystick.html" = 7
  "touchscreen.html" = 6
  "desktop.html" = 16
  "font.html" = 4
  "packer.html" = 4
  "2ddrawing.html" = 30
  "dialog.html" = 12
  "sound.html" = 14
  "toolbar.html" = 11
  "menu.html" = 20
  "screen.html" = 15
  "cipher.html" = 22
  "memory.html" = 26
  "preference.html" = 27
  "sprite.html" = 22
  "vectordrawing.html" = 60
  "xml.html" = 42
  "array.html" = 3
  "clipboard.html" = 1
  "debugger.html" = 3
  "requester.html" = 4
  "sort.html" = 4
  "mobile.html" = 36
}
$cipherPage = Get-Content -LiteralPath (Join-Path $HelpRoot "cipher.html") -Raw -Encoding UTF8
$cipherArticles = [regex]::Matches($cipherPage, '(?is)<article\b[^>]*>.*?</article>')
Assert-Check ($cipherArticles.Count -eq 22) "cipher.html: $($cipherArticles.Count) Detailartikel gefunden, erwartet 22."
foreach ($article in $cipherArticles) {
  $articleText = $article.Value
  $command = [regex]::Match($articleText, '(?is)<h2>([^<]+)</h2>').Groups[1].Value
  Assert-Check ($articleText -match '(?is)<h3>Parameter</h3>') "cipher.html / $command`: Parameterabschnitt fehlt."
  Assert-Check ($articleText -match '(?is)<h3>Rückgabewert</h3>') "cipher.html / $command`: Rückgabewertabschnitt fehlt."
  Assert-Check ($articleText -match '(?is)<h3>Hinweise</h3>') "cipher.html / $command`: Hinweisabschnitt fehlt."
}

$detailPages = @{ "gadget.html" = 73; "mobile.html" = 36; "vectordrawing.html" = 60; "xml.html" = 42; "sprite.html" = 22; "preference.html" = 27; "array.html" = 3; "clipboard.html" = 1; "requester.html" = 4; "sort.html" = 4; "debugger.html" = 3; "memory.html" = 26 }
foreach ($entry in $detailPages.GetEnumerator()) {
  $detailPage = Get-Content -LiteralPath (Join-Path $HelpRoot $entry.Key) -Raw -Encoding UTF8
  $detailArticles = [regex]::Matches($detailPage, '(?is)<article\b[^>]*>.*?</article>')
  Assert-Check ($detailArticles.Count -eq $entry.Value) "$($entry.Key): $($detailArticles.Count) Detailartikel gefunden, erwartet $($entry.Value)."
  foreach ($article in $detailArticles) {
    foreach ($section in @("Parameter", "Rückgabewert", "Hinweise")) {
      Assert-Check ($article.Value.Contains("<h3>$section</h3>")) "$($entry.Key): Abschnitt '$section' fehlt."
    }
  }
}

foreach ($entry in $libraryCounts.GetEnumerator()) {
  $libraryPage = Get-Content -LiteralPath (Join-Path $HelpRoot $entry.Key) -Raw -Encoding UTF8
  $count = [regex]::Matches($libraryPage, '<article id="').Count
  Assert-Check ($count -eq $entry.Value) "$($entry.Key): $count Befehle gefunden, erwartet $($entry.Value)."
}

$expandedReferences = @{
  "runtime.html" = 7
  "system.html" = 14
  "websocket.html" = 5
  "regulaere_ausdruecke.html" = 7
  "http.html" = 5
}
foreach ($entry in $expandedReferences.GetEnumerator()) {
  $referencePage = Get-Content -LiteralPath (Join-Path $HelpRoot $entry.Key) -Raw -Encoding UTF8
  $signatures = [regex]::Matches($referencePage, '<h3 class=["'']sig["'']>')
  $parameterSections = [regex]::Matches($referencePage, '<h3>Parameter</h3>')
  $returnSections = [regex]::Matches($referencePage, '<h3>Rückgabewert</h3>')
  $hintSections = [regex]::Matches($referencePage, '<h3>Hinweise</h3>')
  Assert-Check ($signatures.Count -eq $entry.Value) "$($entry.Key): $($signatures.Count) Funktionssignaturen gefunden, erwartet $($entry.Value)."
  Assert-Check ($parameterSections.Count -eq $entry.Value) "$($entry.Key): $($parameterSections.Count) Parameterabschnitte gefunden, erwartet $($entry.Value)."
  Assert-Check ($returnSections.Count -eq $entry.Value) "$($entry.Key): $($returnSections.Count) Rückgabewertabschnitte gefunden, erwartet $($entry.Value)."
  Assert-Check ($hintSections.Count -eq $entry.Value) "$($entry.Key): $($hintSections.Count) Hinweisabschnitte gefunden, erwartet $($entry.Value)."
}

$jsonPage = Get-Content -LiteralPath (Join-Path $HelpRoot "json.html") -Raw -Encoding UTF8
$jsonArticles = [regex]::Matches($jsonPage, '<article class=["'']json-command-detail["'']')
Assert-Check ($jsonArticles.Count -eq 50) "json.html: $($jsonArticles.Count) Einzelreferenzen gefunden, erwartet 50."
foreach ($article in $jsonArticles) {
  foreach ($section in @("Parameter", "Rückgabewert", "Hinweise")) {
    Assert-Check ($article.Value.Contains("<h4>$section</h4>")) "json.html: Abschnitt '$section' fehlt."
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
