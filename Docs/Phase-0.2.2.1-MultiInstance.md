# Phase 0.2.2.1 – Multi-Instance-Unterstützung

Stand: 20.12.2026 · **Implementierung auf `develop` erfolgt; Kompilierung und Windows-Laufzeitabnahme noch OFFEN.**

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

Zusätzlich müssen die vorhandenen HTTP-/Sicherheitsprüfungen in `Tests/Test-WebServer.ps1` weiter ausgeführt werden. Für die Abnahme sind PureBasic 6.50 x64 und danach x86 getrennt zu kompilieren und auszuführen. Die Windows-Laufzeittests wurden von ChatGPT nicht ausgeführt; bis zur Rückmeldung bleiben sie OFFEN.

## Abgrenzung

Diese Teilphase integriert das Modul noch nicht in `CompilerInterface.pb`. Die bisherige Mongoose-Anbindung bleibt unverändert. Vor der Integration sind Kompilierung und Laufzeitprüfung der neuen Multi-Instance-API erforderlich. Danach folgt Phase 0.2.2.2 mit der IDE-Integration, Eventloop-Pump und Server-Lebenszyklus.
