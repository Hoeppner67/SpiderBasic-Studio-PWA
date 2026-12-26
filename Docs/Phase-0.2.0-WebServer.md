# Phase 0.2.0 – Beginn des Mongoose-Ersatzes

Stand: 20.12.2026 · **Funktionsprototyp bestätigt (Anwenderbericht, x64); Multi-Instance-Refaktorierung implementiert, neue Windows-Abnahme offen. Gesamtstatus PARTIAL.**

## Ziel und Abgrenzung

Der Anwender hat den Ersatz von Mongoose wegen des fehlgeschlagenen App-Starts vorgezogen. Der neue lokale Server soll langfristig mit der nativen Windows-x64-IDE und SpiderBasic x64 betrieben werden. Die derzeitige x86-Baseline und ihr Build-Skript bleiben unverändert. Das neue Modul soll unter PureBasic 6.50 sowohl x86 als auch x64 kompilierbar sein; beides ist noch zu testen. SpiderBasic-Compiler und Runtime werden nicht portiert oder verändert.

**Diese Phase ist der erste separate Funktionsprototyp**, kein bereits erfolgter Austausch von Mongoose in der IDE. Keine Änderung des Originalarchivs, der Originalinstallationen oder der IDE-Quellen. Keine neuen Netzwerkabhängigkeiten außer PureBasic und vorhandenen Windows-System-APIs; das optionale WebView-Beispiel benötigt das vorhandene WebView-Backend.

## Befund am ursprünglichen IDE-Code

Quelle: purebasic-devel.zip (SHA-256 siehe Phase-0.1.0.md), PureBasicIDE/CompilerInterface.pb:1905–2029.

- Die IDE startet pro Ausgabeordner einen Mongoose-Prozess mit `-listening_ports`, `-document_root`, `-spiderbasic_root` und `-parent_pid`.
- Sie akzeptiert einen festen Ziel-Webserver oder wählt standardmäßig 127.0.0.1:19080 plus Portindex. Ein erfolgreicher Start wird an einer bestimmten Zeile auf stdout erkannt.
- Der Start kann auch aus anderen Gründen als einem belegten Port scheitern. Im Fehlerzweig wird Error nicht auf True gesetzt; dadurch kann anschließend die ungültige URL http:///SpiderBasic_Compilation0.html entstehen. Das erklärt den beobachteten Folgefehler; es beweist nicht, warum Mongoose nicht startet.
- Der Servercode von sbmongoose ist im ursprünglichen ZIP nicht enthalten. Der Anwender hat inzwischen `Examples.zip` mit einer kompilierten SB-4.00-HTML und `spiderbasic.js` bereitgestellt. Die HTML referenziert `/spiderbasic/libraries/javascript/` für platform.js, init.js, dojo/dojo.js, debug.js, main.js, xdate.min.js und mehrere CSS-Dateien; dojoConfig.baseUrl verweist ebenfalls dorthin. Die App-Dateien enthalten diese Runtime nicht. Das erklärt den beobachteten Leerbildschirm plausibel; der echte Browser-Netzwerkfehler ist noch nicht praktisch geprüft. Die Runtime-Zuordnung ist nun optional implementiert, ohne die restliche Installation zu veröffentlichen. Das Beispielarchiv (mit lokalen Debug-Quellpfaden) wird nicht ins Repository übernommen.
- Die IDE startet den WebView oder externen Browser nach erfolgreichem Serverstart. Im späteren Integrationsschritt müssen die Webserver-Lebensdauer, mehrere Root-Verzeichnisse, der Fehlerpfad, stabile Origins je Projekt sowie die Debugger-Anbindung separat geprüft werden.

## Neuer Server

- [Modules/sbWebServer.pbi](../Modules/sbWebServer.pbi): separates Modul mit unabhängigen Serverinstanzen. Jede Instanz besitzt einen App-Root, optional einen JavaScript-Runtime-Root, einen eigenen Listener/Port und getrennte Client-Zustände. Kein Thread erforderlich; `Pump()` muss regelmäßig im Eventloop desselben Threads aufgerufen werden. API: `Start(RootPath, Port=19080, RuntimePath="")` liefert eine positive Server-ID oder 0; `Pump()`, `Stop(ServerID)`, `StopAll()`, `IsRunning(ServerID)`, `GetPort(ServerID)`, `GetURL(ServerID)`, `GetLastError(ServerID)`. Bei einem fehlgeschlagenen Start kann der Fehler über `GetLastError(0)` abgefragt werden.
- [Examples/WebServerPreview.pb](../Examples/WebServerPreview.pb): eigenständige native Konsolen-Testanwendung; zeigt READY mit tatsächlich gebundener URL oder ERROR. Esc beendet den Server und schließt die Handles. Das ist noch kein Drop-in-Ersatz für sbmongoose.
- [Examples/WebServerWebView.pb](../Examples/WebServerWebView.pb): eigenständige native WebView-Testanwendung (kein IDE-Patch). Prüft die Kombination aus Server und WebView2 unabhängig von SpiderBasic Studio.
- [Tests/Test-WebServer.ps1](../Tests/Test-WebServer.ps1): kompakter Windows-Smoke-Test mit synthetischen Testdateien. Keine Produktivprojekte oder Installationen verändern.

### Vorläufiger Funktionsumfang und Grenzen

| Bereich | Umsetzung / Grenze |
|---|---|
| Bindung | Ausschließlich IPv4 127.0.0.1. Jede Instanz bindet ihren eigenen Port. Fester Port standardmäßig 19080; bei Konflikt Abbruch mit Fehler. Port 0 versucht die Ports 19080–19111 nacheinander durch tatsächliches Binden und meldet den gewählten Port (kein OS-Ephemeral-Port). |
| HTTP | GET und HEAD, HTTP/1.0 bzw. 1.1 mit explizitem exakt passendem Host. Ein Request pro Verbindung, Connection: close; keine Uploads, kein CORS, keine Request-Bodies, kein Upgrade oder Proxy. |
| Dateien | HTML, JS/MJS, CSS, JSON, WebManifest, WASM und ausgewählte Web-Assets. `index.html` bei abschließendem Slash; keine Verzeichnisauflistung, keine SPA-Fallbacks. 128 MiB je Datei; Übertragung in 16-KiB-Blöcken, Teilübertragungen werden berücksichtigt. |
| Pfade | Absoluter lokaler Dokumentordner; Pfadanteile der URL zunächst konservativ ASCII, Prozentkodierung für erlaubte Zeichen (z. B. %20). Keine doppelten/traversierenden Segmente, Backslashes, ADS, Gerätepfade, versteckten Datei-/Systemattribute, Doppel-Decodierung, UNC oder Laufwerkswurzel. Exakte Dateinamen-Schreibweise nötig. |
| Dateihandles | Separate Windows-Handles für die beiden konfigurierten Roots; zu liefernde Datei einmal öffnen, kanonischen Pfad mit erwartetem Pfad vergleichen und denselben Handle lesen. Abweisung von finalen Reparse Points, Mehrfach-Hardlinks, nicht regulären Dateien und abweichender kanonischer Zuordnung. Kein Anspruch auf Schutz vor sämtlichen lokalen Race Conditions/Dateisystemvarianten. |
| Grenzen | 32 Clients; Header max. 16 KiB, Header-Timeout 10 s, Sende-Inaktivitätsgrenze 30 s bei regelmäßigem Pump. Das tatsächliche Blockierungs-/Timeout-Verhalten der PB-Netzwerkfunktionen ist nicht nachgewiesen. |
| Cache / PWA | Cache-Control: no-store; eine explizit gespeicherte Portwahl ermöglicht dieselbe Origin. Korrekte MIME-Typen als Voraussetzung; Service Worker, Cache API, IndexedDB und Installierbarkeit noch nicht getestet. |
| Weitere Grenzen | Keine Range-Requests, HTTPS, WebSockets oder Live Reload. Pro Instanz genau ein optionaler Runtime-Alias `/spiderbasic/libraries/javascript/`; keine weiteren Aliase innerhalb derselben Instanz. Mehrere unabhängige App-Roots/Listener sind pro Prozess möglich. Keine Freigabe als Netzwerk- oder Produktionsserver. |

Sicherheit: ausschließlich ein eigener, vertrauenswürdiger, separater **WebApp-Ausgabeordner** mit ausschließlich zu veröffentlichenden Dateien. Zusätzlich darf optional nur der separate JavaScript-Runtime-Unterordner `Libraries\JavaScript` der passenden SB-Installation angegeben werden. Niemals Benutzerordner, Repository-Wurzel, gesamte Test-/Originalinstallation, Verzeichnisse mit privaten Daten oder fremde Inhalte freigeben. Loopback ist keine Zugriffsberechtigung; andere lokale Prozesse können den Server erreichen. Keine pauschale Behauptung, dieser Prototyp sei sicherer als Mongoose. Sicherheitsgrenzen und Laufzeitverhalten sind vor produktiver Nutzung unter Windows zu prüfen.

Referenzdokumentation:
- [PureBasic CreateNetworkServer / BoundIP](https://www.purebasic.com/documentation/network/createnetworkserver.html)
- [PureBasic NetworkServerEvent](https://www.purebasic.com/documentation/network/networkserverevent.html)
- [PureBasic SendNetworkData](https://www.purebasic.com/documentation/network/sendnetworkdata.html)
- [Microsoft GetFinalPathNameByHandleW](https://learn.microsoft.com/de-de/windows/win32/api/fileapi/nf-fileapi-getfinalpathnamebyhandlew)
- [Microsoft CreateFileW](https://learn.microsoft.com/en-us/windows/win32/api/fileapi/nf-fileapi-createfilew)

## Runtime-Kompatibilität: Korrektur nach Anwenderbericht

Der einfache HTML-/JavaScript-WebView-Test war laut Anwender erfolgreich, die kompilierte SpiderBasic-App zeigte dagegen nur eine leere Seite. Zunächst war die Architektur nicht ausdrücklich bestätigt. Nach Einführung des Runtime-Alias meldete der Anwender die erfolgreiche App-Darstellung und anschließend ausdrücklich den erfolgreichen x64-Test. Die neue Version reserviert `/spiderbasic/` vollständig; nur `/spiderbasic/libraries/javascript/` wird bei gesetztem Runtime-Pfad auf den exakt angegebenen Ordner abgebildet. Der Pfad muss kanonisch auf `Libraries\JavaScript` enden, die Roots müssen disjunkt sein und die vier Runtime-Marker (platform.js, init.js, main.js, dojo/dojo.js) existieren. Dieselbe Pfad- und Dateihandle-Prüfung gilt für beide Roots. Fehlende Runtime-Dateien und andere Installationspfade liefern keine App-Root-Fallbacks. Ergänzt wurden MIME-Typen für EOT/CUR. Keine Veränderung von `index.html`, `spiderbasic.js` oder der Installation.

## Praktischer Test (Windows, aktualisierte Quellen noch nicht ausgeführt)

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

Der Test setzt normales Windows mit NTFS im TEMP-Verzeichnis und den lokalen PowerShell-/NetTCPIP-Befehlen voraus. Er erzeugt ausschließlich eigene temporäre Testdaten (inkl. Junction und Hardlink zum synthetischen Außenordner), prüft tatsächliche Bindung, GET/HEAD, Headerfragmentierung, Dateibytes einschließlich WASM, MIME, Portkonflikt, Host-/Pfadschutz und isolierte Runtime-Zuordnung (einschließlich Decoys und Junction) und beendet nur selbst gestartete Testprozesse. Keine Ausführung auf diesem Linux-Host; insbesondere ist die Konsolenumleitung von PureBasic unter Windows noch zu bestätigen. Bei Problemen kein positives Testergebnis verbuchen, sondern genaue Ausgabe sichern. Der automatische Test beendet die eigenen Prozesse am Ende; regulärer Stop mit Esc bzw. Fenster schließen wird zusätzlich manuell geprüft.

Nach erfolgreichen Smoke-Tests: die beiden Dateien aus `Examples.zip` in einem separaten Ausgabeordner entpacken und den JavaScript-Ordner der **passenden** SB-4.00-Installation als dritten Konsolenparameter bzw. zweiten WebView-Parameter angeben. Beispielpfade anpassen. Bei vollständigen selbstständigen Exporten kann der Runtime-Parameter entfallen. Aus dem Projektordner:

```powershell
& "$out\WebServerPreview.exe" "C:\SBStudio\Export-Test" 19080 "C:\Program Files\SpiderBasic\Libraries\JavaScript"
```

Die ausgegebene READY-URL im externen Browser öffnen (falls die Startdatei nicht index.html heißt, den tatsächlichen Dateinamen anhängen). Bei belegtem Port einen anderen festen Port ausdrücklich wählen oder testweise Port 0 verwenden. Konsole mit Esc beenden. Im Browser Network/Console auf fehlende Dateien und Fehler prüfen.

WebView unabhängig davon testen:

```powershell
& $pb ".\Examples\WebServerWebView.pb" /EXE "$out\WebServerWebView.exe"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath "$out\WebServerWebView.exe")) { throw "WebView-Kompilierung fehlgeschlagen" }
& "$out\WebServerWebView.exe" "C:\SBStudio\Export-Test" "C:\Program Files\SpiderBasic\Libraries\JavaScript"
```

Alternativ in PureBasic beim Kompilieren/Starten über F5 die beiden Verzeichnisse als getrennte, jeweils in Anführungszeichen gesetzte Programmparameter eintragen. Das WebView-Beispiel öffnet die Root-URL; für diesen Test muss der Export `index.html` enthalten. Fenster schließen, danach sicherstellen, dass kein Listener dieses Prozesses verbleibt. Beide Compilerarchitekturen getrennt prüfen; insbesondere den x64-Compilerpfad ausdrücklich wählen.

## Nächste Schritte und Abnahme

| Schritt | Status |
|---|---|
| Originalanbindung statisch untersucht | PASS (Archiv) |
| Erste native Modul- und Testquellen | Erstellt; Struktur, API-Deklarationen, Loopback-Parameter, Handle-Datenfluss und Win32-Konstanten statisch geprüft |
| PureBasic 6.50 x86/x64-Kompilierung | Erfolgreiche Kompilierung und x64-Funktionstest laut Anwender; separate automatisierte Abnahme offen |
| Sicherheits-/HTTP-Smoke-Test unter Windows | OFFEN |
| Einfache HTML-/JavaScript-WebView | PASS (Anwenderbericht zur ersten Version) |
| Echte SpiderBasic-WebApp in WebView2 | PASS (Anwenderbericht nach Runtime-Alias, anschließend x64 erfolgreich); separater externer Browser-Test offen |
| Runtime-Pfade einer SB-4.00-IDE-Kompilierung erfassen | PASS für HTML-Referenzen im Anwenderarchiv; zusätzliche dynamische Anforderungen praktisch prüfen |
| Multi-Instance-Modul und Lifecycle-Regression | Implementiert; Windows-Kompilierung und Laufzeittest dieser Änderung OFFEN |
| Server-Integration in die IDE, Debugger, mehrere Projekte, Stop/Neustart | NICHT BEGONNEN |
| PWA-Funktionen und x64-IDE-Abnahme | OFFEN |

**Abnahmegrenze:** Mongoose erst aus der IDE entfernen, wenn beide Zielarchitekturen mit dem Modul sowie echte SB-WebApps (einschließlich Runtime-Ressourcen, Browser und WebView) funktionieren. Erst danach die x64-IDE auf Basis der x64-SB-Installation integrieren und testen. Phase 0.1.0 bleibt in ihrem eigenen Abnahmezustand; ihre x86-Build-Vorgaben wurden nicht geändert. Testprinzip: so viele Tests wie nötig, so wenige wie möglich.

Die gezielte weitere Abnahme wird in [Phase 0.2.1](Phase-0.2.1-WebServer-Abnahme.md) geführt. Mongoose bleibt bis zur Freigabe in der IDE erhalten.
