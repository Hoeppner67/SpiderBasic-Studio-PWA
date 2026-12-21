# Phase 0.2.2.1 – Multi-Instance-Unterstützung

Stand: 21.12.2026 · **x64-Kompilierung und Windows-Laufzeitabnahme bestanden; x86 noch OFFEN.**

## Ziel

Das bisherige Modul `sbWebServer.pbi` konnte nur einen Listener pro Prozess verwalten. Die IDE kann dagegen mehrere SpiderBasic-Ausgabeordner und Serveradressen gleichzeitig verwalten. Diese Teilphase erweitert den Modulzustand, ohne die Original-IDE zu verändern.

## Änderungen

- Jede Serverinstanz erhält eine eindeutige positive ID.
- Listener, Port, Dokumenten-Root und optionaler Runtime-Root liegen im jeweiligen Instanzzustand.
- Client-Schlüssel kombinieren Server-ID und PureBasic-Verbindungs-ID. Verbindungen verschiedener Listener werden dadurch getrennt verwaltet.
- Das Clientlimit von 32 gilt pro Instanz.
- `Pump()` verarbeitet die Ereignisse aller aktiven Instanzen.
- `Stop(ID)` beendet nur die angegebene Instanz; `StopAll()` beendet alle.
- Der gemeinsame Windows-API-Funktionszeiger bleibt geladen, solange mindestens eine Instanz läuft, und wird nach dem letzten Stop bzw. fehlgeschlagenen Start freigegeben.
- Die bisherige Loopback-Bindung, Host-Prüfung, URI-Prüfung, Root-Prüfung, Datei-Handle-Prüfung, MIME-Behandlung und Timeout-Grenzen wurden nicht absichtlich gelockert.

## API

```purebasic
ServerID = sbWebServer::Start(RootPath, RequestedPort, RuntimePath)
sbWebServer::Pump()
sbWebServer::Stop(ServerID)
sbWebServer::StopAll()

Running = sbWebServer::IsRunning(ServerID)
Port    = sbWebServer::GetPort(ServerID)
URL     = sbWebServer::GetURL(ServerID)
Error   = sbWebServer::GetLastError(ServerID)
```

- `Start()` liefert eine positive Server-ID oder 0.
- `GetLastError(0)` liefert den Fehler des zuletzt fehlgeschlagenen Starts.
- Ein nicht vorhandener Server liefert bei Status-/Port-/URL-Abfragen einen neutralen Wert.
- `Stop()` einer unbekannten oder bereits beendeten ID ist wirkungslos.
- Ports bleiben pro Instanz unabhängig; Port 0 versucht weiterhin 19080 bis 19111.

Die Bindung bleibt auf `127.0.0.1` beschränkt. Individuelle Netzwerkadressen aus IDE-Projekteinstellungen werden in dieser Teilphase ausdrücklich nicht unterstützt und dürfen bei der späteren Integration nicht stillschweigend umgeschrieben werden.

## Geänderte Dateien

- `Modules/sbWebServer.pbi`
- `Tests/WebServerLifecycle.pb`
- `Examples/WebServerPreview.pb`
- `Examples/WebServerWebView.pb`
- `Docs/Phase-0.2.0-WebServer.md`

## Gezielte Abnahme

Der Lifecycle-Test prüft:

1. harmlose Aufrufe mit ungültiger ID,
2. Ablehnung ungültiger Roots und Runtime-Roots,
3. Start zweier Instanzen mit unterschiedlichen IDs und Ports,
4. unabhängige Status-/URL-Abfragen,
5. Ablehnung eines belegten Ports ohne Beeinträchtigung der laufenden Instanzen,
6. Stop einer Instanz bei weiterlaufender zweiter Instanz,
7. Wiederverwendung des freigegebenen Ports durch eine neue ID,
8. wiederholten Stop und StopAll.

## Abnahmeergebnis – Windows x64 (Nutzerrückmeldung, 21.12.2026)

- `Tests/WebServerLifecycle.pb`: nach Korrektur der PureBasic-Vergleichsausdrücke unter PureBasic 6.50 x64 erfolgreich kompiliert. Der Nutzer bestätigte die Ausführung der aktuellen Version; Prozess-Exitcode **0**. Da jeder fehlgeschlagene `Check()` mit Exitcode 1 beendet, sind damit alle 18 Prüfschritte regulär durchlaufen. Konsolenausgabe war in der verwendeten Startkonfiguration nicht sichtbar; der Exitcode wurde separat mit `Start-Process -Wait -PassThru` ermittelt.
- `Tests/Test-WebServer.ps1`: **29/29 PASS** auf Windows x64 nach dem Multi-Instance-Umbau. Enthalten sind Loopback-Bindung, HTTP-Verarbeitung, MIME-/Binärdateien, Pfad-/Datei-Isolation, Runtime-Alias und Ablehnung eines belegten Ports bei weiterlaufendem Originalserver.
- Ergebnis gilt für den vom Nutzer getesteten Windows-x64-Aufbau. ChatGPT hat die Windows-Laufzeittests nicht selbst ausgeführt.
- PureBasic 6.50 x86 Kompilierung und Laufzeitprüfung bleiben OFFEN.

## Abnahmeentscheidung

**Phase 0.2.2.1 ist für PureBasic 6.50 x64 funktional abgenommen.** Die x86-Kompatibilität ist nicht abgenommen. Vor der IDE-Integration folgt Phase 0.2.2.2; dabei sind insbesondere die Integration der Server-IDs, der Pump-Aufruf im Eventloop und der bestehende Compiler-/Server-Lebenszyklus zu prüfen.

## Abgrenzung

Diese Teilphase integriert das Modul noch nicht in `CompilerInterface.pb`. Die bisherige Mongoose-Anbindung bleibt unverändert. Vor der Integration sind Kompilierung und Laufzeitprüfung der neuen Multi-Instance-API erforderlich. Danach folgt Phase 0.2.2.2 mit der IDE-Integration, Eventloop-Pump und Server-Lebenszyklus.
