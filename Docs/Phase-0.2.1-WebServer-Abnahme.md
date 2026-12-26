# Phase 0.2.1 – Webserver-Abnahme

Stand: 20.12.2026 · **PASS für die getestete Windows-x64-Konfiguration.** Die x86-Kompatibilitätsprüfung und IDE-Integration bleiben separate Aufgaben.

## Ausgangslage und Ziel

Der Anwender hat die Darstellung einer echten SpiderBasic-App mit dem nativen Server und WebView bestätigt, anschließend ausdrücklich auch den erfolgreichen x64-Test. Der erste einfache HTML-/JS-Test war bereits erfolgreich. Die x86-Referenz wurde im Dialog positiv bewertet; die einzelnen Compiler-/Laufprotokolle liegen nicht vor. Das ist ein Anwenderbefund, keine unabhängige Windows-Testausführung durch ChatGPT.

Die Zielarchitektur für die zukünftige IDE bleibt **Windows x64 / PureBasic 6.50 x64 / SpiderBasic 4.00 x64**. Das Webserver-Modul bleibt grundsätzlich für x86 und x64 ausgelegt, ohne die x86-IDE dauerhaft weiterzuentwickeln.

Diese Phase verändert den Webserverkern, das IDE-Build-Skript, Original-IDE-Quellen und Installationen nicht. Sie ergänzt die gezielte Abnahme und erlaubt im bestehenden WebView-Testprogramm einen explizit gewählten Port. Keine Mongoose-Ablösung in der IDE vor der Abnahme. Testprinzip: so viele Tests wie nötig, so wenige wie möglich.

## 1. Automatisierte Windows-Abnahme (Codex oder lokal)

Die vorhandenen HTTP-/Sicherheitsprüfungen in [Test-WebServer.ps1](../Tests/Test-WebServer.ps1) beibehalten, nicht vervielfachen. Sie decken Loopback, Host, Methoden, fragmentierten Request, Binärdateien, Pfad-/Runtime-Isolation (einschließlich Junction/Hardlink) und Portkonflikt ab. Neu ist [WebServerLifecycle.pb](../Tests/WebServerLifecycle.pb) für den Wiederanlauf **im selben Prozess**: ungültiger Root, ungültiger Runtime-Root, Fehlerzustand, Start, Doppelstart, idempotenter Stop, Neustart auf demselben Port, abschließender Stop.

Der Anwender führte die Tests mit PureBasic 6.50 x64 unter Windows aus. Ergebnis: HTTP-/Sicherheits-Smoke-Test **29/29 PASS**; Lifecycle-Test **13/13 PASS**. Diese Resultate sind Anwenderberichte und keine unabhängige Windows-Ausführung durch ChatGPT. Eine x86-Ausführung ist noch offen.

## 2. PWA-Funktionstest mit Test-Origin

[Tests/PWA](../Tests/PWA) enthält eine kleine rein synthetische Testseite, keinen produktiven PWA-Builder. Sie benötigt keine SpiderBasic-Runtime. Die Testseite ist ausdrücklich auf **http://127.0.0.1:19118/** beschränkt, außerhalb des bisherigen automatischen Portbereichs. Keinen echten App-Server auf diesem Port betreiben. Der neue optionale WebView-Parameter `--port=19118` wählt diesen Port fest, ohne Fallback.

**WebView2:** In PureBasic 6.50 x64 [WebServerWebView.pb](../Examples/WebServerWebView.pb) öffnen und als Programmparameter setzen (Pfad anpassen):

```text
"C:\SBStudio\SpiderBasic Studio PWA\Tests\PWA" --port=19118
```

Der Anwender bestätigte auf der exakten Test-Origin `http://127.0.0.1:19118/` folgende Online-Prüfungen:

- PASS: Isolierte sichere Test-Origin
- PASS: WebManifest und MIME
- PASS: WASM-Streaming und Ausführung (answer() liefert 42)
- PASS: Service Worker, Cache Storage und kontrollierter Fetch

Der Offline-Test wurde zunächst korrekt abgewiesen, solange der Server noch erreichbar war. Nach Aktivierung der Offline-Netzwerkemulation in den Entwicklerwerkzeugen wurde auch **PASS: Server nicht erreichbar, Cache-Antwort weiterhin verfügbar** gemeldet. Die eigene Testdatenbereinigung wurde ebenfalls mit PASS bestätigt. Der Offline-Nachweis bezieht sich auf den gezielten Cache-Fetch, **nicht** auf das vollständige Offline-Neuladen einer installierten PWA. Das Manifest enthält keine Installationsicons; die Installierbarkeit ist hier ausdrücklich nicht Gegenstand der Prüfung.

## 3. Abnahmegrenze

| Prüfung | Status / Evidenz |
|---|---|
| Echte SpiderBasic-App in WebView2 | PASS (Anwenderbericht; x64 ausdrücklich erfolgreich) |
| JavaScript-Runtime-Alias | PASS für die getestete App (Anwenderbericht) |
| HTTP-/Sicherheits-Smoke-Test Windows x64 | PASS – 29/29 (Anwenderbericht) |
| Modul-Stop und Wiederanlauf Windows x64 | PASS – 13/13 (Anwenderbericht) |
| PWA-Fixture JS-Syntax, Manifest-JSON und Dateipfade | PASS (statisch) |
| PWA Online: Origin, Manifest/MIME, WASM und Service Worker | PASS – 4/4 (Anwenderbericht, WebView2 x64) |
| PWA Offline-Cache-Fetch mit Offline-Netzwerkemulation | PASS (Anwenderbericht, Entwicklerwerkzeuge) |
| Eigene Testdatenbereinigung | PASS (Anwenderbericht) |
| HTTP-/Sicherheits-Smoke-Test Windows x86 | OFFEN |
| Modul-Stop und Wiederanlauf Windows x86 | OFFEN |
| IDE-Integration | NICHT BEGONNEN |

**Ergebnis:** 29 HTTP-/Sicherheitsprüfungen + 13 Lifecycle-Prüfungen + 4 Online-Prüfungen + 1 Offline-Prüfung = **47 bestandene funktionale Prüfungen** für die getestete Windows-x64-Konfiguration. Die Testdatenbereinigung ist zusätzlich bestätigt, wird aber nicht als funktionale Prüfung gezählt.

Der Webserver ist weiterhin eine ausschließlich lokale Entwicklungsfunktion. Diese Abnahme ist keine allgemeine Sicherheits-, PWA- oder Produktionsfreigabe. Phase 0.2.1 ist für die getestete x64-Konfiguration abgeschlossen. Phase 0.2.2 kann mit der IDE-Integration beginnen: Mongoose-Anbindung kontrolliert durch das native Modul ersetzen, gültige URL nur nach erfolgreichem Serverstart, Projekt-/Port-Lebensdauer, Debugger und x64-Build separat behandeln.


## Nachtrag – Phase 0.2.2.1

Die in dieser Abnahme dokumentierten **13/13 Lifecycle-Prüfungen** bezogen sich auf die vorherige Single-Instance-API. Sie bleiben als historischer Anwendernachweis für diese damalige Version erhalten, sind aber kein Nachweis für die neue Multi-Instance-Implementierung.

Die neue Multi-Instance-Lifecycle-Prüfung befindet sich in [Phase 0.2.2.1](Phase-0.2.2.1-MultiInstance.md). Ihre Kompilierung und Ausführung unter Windows x64/x86 sind noch offen. Die vorhandenen 29 HTTP-/Sicherheitsprüfungen müssen gegen die aktualisierte Modulversion erneut ausgeführt werden.
