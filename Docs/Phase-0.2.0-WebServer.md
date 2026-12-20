# Phase 0.2.0 – Beginn des Mongoose-Ersatzes

Stand: 20.12.2026 · **PARTIAL / experimentell; keine Freigabe zur IDE-Integration.**

## Ziel und Abgrenzung

Der Anwender hat den Ersatz von Mongoose wegen des fehlgeschlagenen App-Starts vorgezogen. Der neue lokale Server soll langfristig mit der nativen Windows-x64-IDE und SpiderBasic x64 betrieben werden. Die derzeitige x86-Baseline und ihr Build-Skript bleiben unverändert. Das neue Modul soll unter PureBasic 6.50 sowohl x86 als auch x64 kompilierbar sein; beides ist noch zu testen. SpiderBasic-Compiler und Runtime werden nicht portiert oder verändert.

**Diese Phase ist der erste separate Funktionsprototyp**, kein bereits erfolgter Austausch von Mongoose in der IDE. Keine Änderung des Originalarchivs, der Originalinstallationen oder der IDE-Quellen. Keine neuen Netzwerkabhängigkeiten außer PureBasic und vorhandenen Windows-System-APIs; das optionale WebView-Beispiel benötigt das vorhandene WebView-Backend.

## Befund am ursprünglichen IDE-Code

Quelle: purebasic-devel.zip (SHA-256 siehe Phase-0.1.0.md), PureBasicIDE/CompilerInterface.pb:1905–2029.

- Die IDE startet pro Ausgabeordner einen Mongoose-Prozess mit `-listening_ports`, `-document_root`, `-spiderbasic_root` und `-parent_pid`.
- Sie akzeptiert einen festen Ziel-Webserver oder wählt standardmäßig 127.0.0.1:19080 plus Portindex. Ein erfolgreicher Start wird an einer bestimmten Zeile auf stdout erkannt.
- Der Start kann auch aus anderen Gründen als einem belegten Port scheitern. Im Fehlerzweig wird Error nicht auf True gesetzt; dadurch kann anschließend die ungültige URL http:///SpiderBasic_Compilation0.html entstehen. Das erklärt den beobachteten Folgefehler; es beweist nicht, warum Mongoose nicht startet.
- Der Servercode von sbmongoose und konkrete, mit SB 4.00 erzeugte HTML-Dateien sind im vorliegenden ZIP nicht enthalten. Die Bedeutung der speziellen Runtime-URLs und Zuordnung des spiderbasic_root ist daher **nicht** bestätigt. Der Prototyp veröffentlicht absichtlich nicht die SpiderBasic-Installation oder beliebige Quellordner. Die Integration benötigt eine echte kompilierte HTML-Datei bzw. die fehlgeschlagenen Network-Requests aus dem Browser/WebView.
- Die IDE startet den WebView oder externen Browser nach erfolgreichem Serverstart. Im späteren Integrationsschritt müssen die Webserver-Lebensdauer, mehrere Root-Verzeichnisse, der Fehlerpfad, stabile Origins je Projekt sowie die Debugger-Anbindung separat geprüft werden.

## Neuer Server

- [Modules/sbWebServer.pbi](../Modules/sbWebServer.pbi): separates Modul, ein Server (eine Root) pro Prozess, Single-Owner-API. Kein Thread erforderlich; Pump muss regelmäßig im Eventloop desselben Threads aufgerufen werden. `Start(RootPath, Port=19080)`, `Pump()`, `Stop()`, `IsRunning()`, `GetPort()`, `GetURL()`, `GetLastError()`.
- [Examples/WebServerPreview.pb](../Examples/WebServerPreview.pb): eigenständige native Konsolen-Testanwendung; zeigt READY mit tatsächlich gebundener URL oder ERROR. Esc beendet den Server und schließt die Handles. Das ist noch kein Drop-in-Ersatz für sbmongoose.
- [Examples/WebServerWebView.pb](../Examples/WebServerWebView.pb): eigenständige native WebView-Testanwendung (kein IDE-Patch). Prüft die Kombination aus Server und WebView2 unabhängig von SpiderBasic Studio.
- [Tests/Test-WebServer.ps1](../Tests/Test-WebServer.ps1): kompakter Windows-Smoke-Test mit synthetischen Testdateien. Keine Produktivprojekte oder Installationen verändern.

### Vorläufiger Funktionsumfang und Grenzen

| Bereich | Umsetzung / Grenze |
|---|---|
| Bindung | Ausschließlich IPv4 127.0.0.1. Fester Port standardmäßig 19080; bei Konflikt Abbruch mit Fehler. Port 0 versucht die Ports 19080–19111 nacheinander durch tatsächliches Binden und meldet den gewählten Port (kein OS-Ephemeral-Port). |
| HTTP | GET und HEAD, HTTP/1.0 bzw. 1.1 mit explizitem exakt passendem Host. Ein Request pro Verbindung, Connection: close; keine Uploads, kein CORS, keine Request-Bodies, kein Upgrade oder Proxy. |
| Dateien | HTML, JS/MJS, CSS, JSON, WebManifest, WASM und ausgewählte Web-Assets. `index.html` bei abschließendem Slash; keine Verzeichnisauflistung, keine SPA-Fallbacks. 128 MiB je Datei; Übertragung in 16-KiB-Blöcken, Teilübertragungen werden berücksichtigt. |
| Pfade | Absoluter lokaler Dokumentordner; Pfadanteile der URL zunächst konservativ ASCII, Prozentkodierung für erlaubte Zeichen (z. B. %20). Keine doppelten/traversierenden Segmente, Backslashes, ADS, Gerätepfade, versteckten Datei-/Systemattribute, Doppel-Decodierung, UNC oder Laufwerkswurzel. Exakte Dateinamen-Schreibweise nötig. |
| Dateihandles | Windows-Handle für Root; zu liefernde Datei einmal öffnen, kanonischen Pfad mit erwartetem Pfad vergleichen und denselben Handle lesen. Abweisung von finalen Reparse Points, Mehrfach-Hardlinks, nicht regulären Dateien und abweichender kanonischer Zuordnung. Kein Anspruch auf Schutz vor sämtlichen lokalen Race Conditions/Dateisystemvarianten. |
| Grenzen | 32 Clients; Header max. 16 KiB, Header-Timeout 10 s, Sende-Inaktivitätsgrenze 30 s bei regelmäßigem Pump. Das tatsächliche Blockierungs-/Timeout-Verhalten der PB-Netzwerkfunktionen ist nicht nachgewiesen. |
| Cache / PWA | Cache-Control: no-store; eine explizit gespeicherte Portwahl ermöglicht dieselbe Origin. Korrekte MIME-Typen als Voraussetzung; Service Worker, Cache API, IndexedDB und Installierbarkeit noch nicht getestet. |
| Weitere Grenzen | Keine Range-Requests, HTTPS, WebSockets oder Live Reload. Keine Laufzeit-URL-Aliase, keine parallelen Projekt-Roots in einem Prozess. Keine Freigabe als Netzwerk- oder Produktionsserver. |

Sicherheit: ausschließlich ein eigener, vertrauenswürdiger, separater **WebApp-Exportordner** mit ausschließlich zu veröffentlichenden Dateien. Niemals Benutzerordner, Repository-Wurzel, Test-/Originalinstallation, Verzeichnisse mit privaten Daten oder fremde Inhalte freigeben. Loopback ist keine Zugriffsberechtigung; andere lokale Prozesse können den Server erreichen. Keine pauschale Behauptung, dieser Prototyp sei sicherer als Mongoose. Sicherheitsgrenzen und Laufzeitverhalten sind vor produktiver Nutzung unter Windows zu prüfen.

Referenzdokumentation:
- [PureBasic CreateNetworkServer / BoundIP](https://www.purebasic.com/documentation/network/createnetworkserver.html)
- [PureBasic NetworkServerEvent](https://www.purebasic.com/documentation/network/networkserverevent.html)
- [PureBasic SendNetworkData](https://www.purebasic.com/documentation/network/sendnetworkdata.html)
- [Microsoft GetFinalPathNameByHandleW](https://learn.microsoft.com/de-de/windows/win32/api/fileapi/nf-fileapi-getfinalpathnamebyhandlew)
- [Microsoft CreateFileW](https://learn.microsoft.com/en-us/windows/win32/api/fileapi/nf-fileapi-createfilew)

## Praktischer Test (Windows, noch nicht ausgeführt)

Repository auf develop aktualisieren. Im Projektordner PowerShell öffnen. Zuerst die tatsächlich installierte PB 6.50 x86 oder x64 auswählen (Pfad anpassen):

```powershell
$pb = "$env:LOCALAPPDATA\Programs\PureBasic\Compilers\pbcompiler.exe"
& $pb /VERSION
$out = Join-Path ([IO.Path]::GetTempPath()) ("SBStudioPreview-" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $out | Out-Null
& $pb /CONSOLE ".\Examples\WebServerPreview.pb" /EXE "$out\WebServerPreview.exe"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath "$out\WebServerPreview.exe")) { throw "Preview-Kompilierung fehlgeschlagen" }
& ".\Tests\Test-WebServer.ps1" -PreviewExe "$out\WebServerPreview.exe"
```

Der Test setzt normales Windows mit NTFS im TEMP-Verzeichnis und den lokalen PowerShell-/NetTCPIP-Befehlen voraus. Er erzeugt ausschließlich eigene temporäre Testdaten (inkl. Junction und Hardlink zum synthetischen Außenordner), prüft tatsächliche Bindung, GET/HEAD, Headerfragmentierung, Dateibytes einschließlich WASM, MIME, Portkonflikt, Host-/Pfadschutz und beendet nur selbst gestartete Testprozesse. Keine Ausführung auf diesem Linux-Host; insbesondere ist die Konsolenumleitung von PureBasic unter Windows noch zu bestätigen. Bei Problemen kein positives Testergebnis verbuchen, sondern genaue Ausgabe sichern. Der automatische Test beendet die eigenen Prozesse am Ende; regulärer Stop mit Esc bzw. Fenster schließen wird zusätzlich manuell geprüft.

Nach erfolgreichen Smoke-Tests: einen **vollständigen** SB-4.00-WebApp-Export in einem separaten Testordner erstellen, nicht nur eine Compilation-HTML ohne Ressourcen. Aus dem Projektordner:

```powershell
& "$out\WebServerPreview.exe" "C:\SBStudio\Export-Test" 19080
```

Die ausgegebene READY-URL im externen Browser öffnen (falls die Startdatei nicht index.html heißt, den tatsächlichen Dateinamen anhängen). Bei belegtem Port einen anderen festen Port ausdrücklich wählen oder testweise Port 0 verwenden. Konsole mit Esc beenden. Im Browser Network/Console auf fehlende Dateien und Fehler prüfen.

WebView unabhängig davon testen:

```powershell
& $pb ".\Examples\WebServerWebView.pb" /EXE "$out\WebServerWebView.exe"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath "$out\WebServerWebView.exe")) { throw "WebView-Kompilierung fehlgeschlagen" }
& "$out\WebServerWebView.exe" "C:\SBStudio\Export-Test"
```

Das WebView-Beispiel öffnet die Root-URL; für diesen Test muss der Export `index.html` enthalten. Fenster schließen, danach sicherstellen, dass kein Listener dieses Prozesses verbleibt. Beide Compilerarchitekturen getrennt prüfen; insbesondere den x64-Compilerpfad ausdrücklich wählen.

## Nächste Schritte und Abnahme

| Schritt | Status |
|---|---|
| Originalanbindung statisch untersucht | PASS (Archiv) |
| Erste native Modul- und Testquellen | Erstellt; Struktur, API-Deklarationen, Loopback-Parameter, Handle-Datenfluss und Win32-Konstanten statisch geprüft |
| PureBasic 6.50 x86/x64-Kompilierung | OFFEN |
| Sicherheits-/HTTP-Smoke-Test unter Windows | OFFEN |
| Echte SpiderBasic-WebApp im Browser und WebView2 | OFFEN |
| Runtime-Pfade einer SB-4.00-IDE-Kompilierung erfassen | OFFEN |
| Server-Integration in die IDE, Debugger, mehrere Projekte, Stop/Neustart | NICHT BEGONNEN |
| PWA-Funktionen und x64-IDE-Abnahme | OFFEN |

**Abnahmegrenze:** Mongoose erst aus der IDE entfernen, wenn beide Zielarchitekturen mit dem Modul sowie echte SB-WebApps (einschließlich Runtime-Ressourcen, Browser und WebView) funktionieren. Erst danach die x64-IDE auf Basis der x64-SB-Installation integrieren und testen. Phase 0.1.0 bleibt in ihrem eigenen Abnahmezustand; ihre x86-Build-Vorgaben wurden nicht geändert. Testprinzip: so viele Tests wie nötig, so wenige wie möglich.
