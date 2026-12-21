# Phase 0.2.2.2 – IDE-Integration

Stand: 21.12.2026 · **Erste Integration auf `develop`; Kompilierung und Laufzeitprüfung noch OFFEN.**

## Ziel

Das native Modul `Modules/sbWebServer.pbi` wird in den Windows-Build der SpiderBasic-IDE eingebunden. Der bisherige Mongoose-Pfad bleibt als Rückfallweg für benutzerdefinierte Serveradressen und für andere Plattformen erhalten.

## Umgesetzter Umfang

- `CompilerInterface.pb` bindet das native Modul nur für `#SpiderBasic And #CompileWindows` ein.
- Beim normalen lokalen Start ohne benutzerdefinierte `WebServerAddress` wird `sbWebServer::Start()` mit dem Ausgabeordner und dem SpiderBasic-Verzeichnis `Libraries\JavaScript` aufgerufen.
- Die Server-ID wird je Ausgabeordner gespeichert; vorhandene Instanzen werden wiederverwendet.
- Die von `GetURL()` gelieferte Adresse wird für den bisherigen URL-Aufbau der IDE verwendet.
- Benutzerdefinierte `WebServerAddress`-Einstellungen laufen weiterhin über den bestehenden Mongoose-Code. Der native Server bindet unverändert ausschließlich an `127.0.0.1`.
- `UserInterface.pb` ruft `sbWebServer::Pump()` über `EventLoopCallback()` auf.
- `CompilerCleanup()` ruft unter Windows `sbWebServer::StopAll()` auf; die bisherige Mongoose-Prozessbereinigung bleibt bestehen.
- Nicht-Windows-Builds behalten den bisherigen Mongoose-Pfad.

## Geänderte Dateien

- `Source/PureBasicIDE/CompilerInterface.pb`
- `Source/PureBasicIDE/UserInterface.pb`

## Abnahme – noch offen

1. SpiderBasic-IDE mit PureBasic 6.50 x64 kompilieren.
2. IDE starten und ein kleines SpiderBasic-Projekt lokal ausführen.
3. Prüfen, ob die WebView die Anwendung lädt und der Debugger wie bisher arbeitet.
4. Eine zweite Anwendung aus einem anderen Ausgabeordner starten und prüfen, dass beide Serverinstanzen unabhängig erreichbar bleiben.
5. IDE regulär schließen und prüfen, dass die nativen Listener beendet werden.
6. Ein Projekt mit benutzerdefinierter Serveradresse starten und prüfen, dass weiterhin Mongoose verwendet wird.

Die Kompilierung und Windows-Laufzeitprüfung wurden noch nicht bestätigt. Bestehende HTTP-/Security- und Lifecycle-Tests der Phase 0.2.2.1 bleiben die Modulbasis; sie ersetzen nicht die IDE-Integrationstests.

## Abgrenzung

Dies ist die erste Integrationsstufe. Es wird noch keine Unterstützung für externe Bind-Adressen durch den nativen Server eingeführt. Eine vollständige Ablösung von Mongoose ist nicht Bestandteil dieser Phase.
