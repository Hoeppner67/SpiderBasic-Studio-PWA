# Phase 0.2.1 – Webserver-Abnahme

Stand: 20.12.2026 · **PARTIAL – Funktionstest der SpiderBasic-App bestätigt, weitere Abnahme offen.**

## Ausgangslage und Ziel

Der Anwender hat die Darstellung einer echten SpiderBasic-App mit dem nativen Server und WebView bestätigt, anschließend ausdrücklich auch den erfolgreichen x64-Test. Der erste einfache HTML-/JS-Test war bereits erfolgreich. Die x86-Referenz wurde im Dialog positiv bewertet; die einzelnen Compiler-/Laufprotokolle liegen nicht vor. Das ist ein Anwenderbefund, keine unabhängige Windows-Testausführung durch ChatGPT.

Die Zielarchitektur für die zukünftige IDE bleibt **Windows x64 / PureBasic 6.50 x64 / SpiderBasic 4.00 x64**. Das Webserver-Modul bleibt grundsätzlich für x86 und x64 ausgelegt, ohne die x86-IDE dauerhaft weiterzuentwickeln.

Diese Phase verändert den Webserverkern, das IDE-Build-Skript, Original-IDE-Quellen und Installationen nicht. Sie ergänzt die gezielte Abnahme und erlaubt im bestehenden WebView-Testprogramm einen explizit gewählten Port. Keine Mongoose-Ablösung in der IDE vor der Abnahme. Testprinzip: so viele Tests wie nötig, so wenige wie möglich.

## 1. Automatisierte Windows-Abnahme (Codex oder lokal)

Die vorhandenen HTTP-/Sicherheitsprüfungen in [Test-WebServer.ps1](../Tests/Test-WebServer.ps1) beibehalten, nicht vervielfachen. Sie decken Loopback, Host, Methoden, fragmentierten Request, Binärdateien, Pfad-/Runtime-Isolation (einschließlich Junction/Hardlink) und Portkonflikt ab. Neu ist [WebServerLifecycle.pb](../Tests/WebServerLifecycle.pb) für den Wiederanlauf **im selben Prozess**: ungültiger Root, ungültiger Runtime-Root, Fehlerzustand, Start, Doppelstart, idempotenter Stop, Neustart auf demselben Port, abschließender Stop.

Aus dem Repository-Ordner in PowerShell mit dem tatsächlichen PureBasic-6.50-x64-Compiler (Beispielpfad anpassen):

```powershell
$pb = "$env:LOCALAPPDATA\Programs\PureBasic\Compilers\pbcompiler.exe"
& $pb /VERSION
$out = Join-Path ([IO.Path]::GetTempPath()) ("SBStudio021-" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $out | Out-Null
& $pb /CONSOLE ".\Examples\WebServerPreview.pb" /EXE "$out\WebServerPreview.exe"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath "$out\WebServerPreview.exe")) { throw "Preview-Build failed" }
& ".\Tests\Test-WebServer.ps1" -PreviewExe "$out\WebServerPreview.exe"
& $pb /CONSOLE ".\Tests\WebServerLifecycle.pb" /EXE "$out\WebServerLifecycle.exe"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath "$out\WebServerLifecycle.exe")) { throw "Lifecycle-Build failed" }
& "$out\WebServerLifecycle.exe" (Resolve-Path ".\Tests\PWA").Path
if ($LASTEXITCODE -ne 0) { throw "Lifecycle test failed" }
```

Entsprechende Ausführung mit PB 6.50 x86 (neuer Ausgabepfad) als begrenzte Kompatibilitätsprüfung des Moduls. Keine Produktivprojekte testen, nicht als Administrator ausführen. Die synthetischen Testdateien des HTTP-Tests werden in einem separaten NTFS-Temp-Verzeichnis erstellt. Falls Konsolenumleitung oder PowerShell-Prüfungen scheitern, das genaue Ergebnis sichern und nicht als PASS werten. Der Prozess-Stop im HTTP-Test ist erzwungen; regulärer Stop wird im Lebenszyklustest separat geprüft.

## 2. PWA-Funktionstest mit Test-Origin

[Tests/PWA](../Tests/PWA) enthält eine kleine rein synthetische Testseite, keinen produktiven PWA-Builder. Sie benötigt keine SpiderBasic-Runtime. Die Testseite ist ausdrücklich auf **http://127.0.0.1:19118/** beschränkt, außerhalb des bisherigen automatischen Portbereichs. Keinen echten App-Server auf diesem Port betreiben. Der neue optionale WebView-Parameter `--port=19118` wählt diesen Port fest, ohne Fallback.

**WebView2:** In PureBasic 6.50 x64 [WebServerWebView.pb](../Examples/WebServerWebView.pb) öffnen und als Programmparameter setzen (Pfad anpassen):

```text
"C:\SBStudio\SpiderBasic Studio PWA\Tests\PWA" --port=19118
```

F5, dann **Online-Test starten**. Erwartet: vier PASS-Zeilen: isolierte sichere Test-Origin, Manifest und MIME, WASM-Streaming (echter Export answer() liefert 42), Service Worker mit Cache Storage und kontrolliertem Fetch. Bei fehlgeschlagenem Start keinen Port improvisieren: Port 19118 zuerst freigeben, ohne fremde Prozesse zu beenden. Im Test kann man die DevTools-Netzwerkemulation Offline verwenden, wenn das WebView-Backend dies anbietet. Ein Offline-Test ist nur PASS, wenn die uncachebare Manifest-Anfrage fehlschlägt und der markierte Cache-Fetch weiter funktioniert. Danach **Testdaten entfernen**, Fenster schließen. Die Seite entfernt nur die eigene Service-Worker-Registrierung und den eigenen Cache; bei fremden Registrierungen auf der Test-Origin bricht sie ab.

**Optionaler, aussagekräftiger Offline-Test im externen Browser:** Mit dem oben kompilierten Konsolenprogramm denselben Testordner und festen Port starten:

```powershell
& "$out\WebServerPreview.exe" (Resolve-Path ".\Tests\PWA").Path 19118
```

Im Browser die READY-URL öffnen, Online-Test ausführen. Konsolenserver mit Esc beenden, Browserseite offen lassen. **Offline-Test starten** muss PASS zeigen; anschließend **Testdaten entfernen** und Browserseite schließen. Die Offline-Prüfung prüft einen gezielten Cache-Abruf, **nicht** das vollständige Offline-Neuladen einer installierten PWA. Das Manifest enthält keine Installationsicons; die Installierbarkeit ist hier ausdrücklich nicht Gegenstand der Prüfung.

Referenzen: [Service Worker](https://developer.mozilla.org/en-US/docs/Web/API/ServiceWorker), [WASM instantiateStreaming](https://developer.mozilla.org/en-US/docs/WebAssembly/Reference/JavaScript_interface/instantiateStreaming_static).

## 3. Abnahmegrenze

| Prüfung | Status / Evidenz |
|---|---|
| Echte SpiderBasic-App in WebView2 | PASS (Anwenderbericht; x64 ausdrücklich erfolgreich) |
| JavaScript-Runtime-Alias | PASS für die getestete App (Anwenderbericht) |
| PWA-Fixture JS-Syntax, Manifest-JSON und Dateipfade | PASS (statisch) |
| WASM-Fixture answer() = 42 | PASS in Node.js; kein HTTP/MIME- oder Windows-Nachweis |
| Browser-Fixture Referenzlauf | BLOCKED in Analyseumgebung; Chromium-Wrapper ohne ausführbare Browserdatei |
| HTTP-/Sicherheits-Smoke-Test Windows x64/x86 | OFFEN |
| Modul-Stop und Wiederanlauf Windows | OFFEN |
| WebView2-Manifest, WASM und Service Worker | OFFEN |
| Offline-Cache-Fetch und Aufräumen | OFFEN |
| IDE-Integration | NICHT BEGONNEN |

Der Webserver ist weiterhin eine ausschließlich lokale Entwicklungsfunktion. Noch keine allgemeine Sicherheits-, PWA- oder Produktionsfreigabe. Bei fehlerhaften Tests erst gezielt korrigieren. Erst nach dokumentierter risikoorientierter Abnahme Phase 0.2.2 beginnen: Mongoose-Anbindung in der IDE durch das native Modul ersetzen, gültige URL nur nach erfolgreichem Serverstart, Projekt-/Port-Lebensdauer, Debugger und x64-Build separat behandeln.
