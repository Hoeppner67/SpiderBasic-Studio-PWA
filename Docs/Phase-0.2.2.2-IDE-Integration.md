# Phase 0.2.2.2 – IDE-Integration

Stand: 22.12.2026 · **Wiederherstellungsstand auf `develop`; Windows-Kompilierung und Laufzeitprüfung noch OFFEN.**

## Ziel

Das native Modul `Modules/sbWebServer.pbi` wird in den Windows-Build der SpiderBasic-IDE eingebunden. Der bisherige Mongoose-Pfad bleibt als Rückfallweg für benutzerdefinierte Serveradressen und für andere Plattformen erhalten.

## Umgesetzter Umfang

- `CompilerInterface.pb` bindet das native Modul nur für `#SpiderBasic And #CompileWindows` ein.
- Beim normalen lokalen Start ohne benutzerdefinierte `WebServerAddress` wird `sbWebServer::Start()` mit dem Ausgabeordner und dem SpiderBasic-Verzeichnis `Libraries\JavaScript` aufgerufen.
- Die Server-ID wird je Ausgabeordner gespeichert; vorhandene Instanzen werden wiederverwendet.
- Die von `GetURL()` gelieferte Adresse wird für den bisherigen URL-Aufbau der IDE verwendet.
- Die Windows-Vorschau ignoriert vorhandene benutzerdefinierte `WebServerAddress`-Einstellungen bewusst und bindet ausschließlich an `127.0.0.1`. Die Einstellung bleibt in Projektdateien erhalten. Nicht-Windows-Builds verwenden weiterhin den bisherigen Mongoose-Pfad.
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
6. Ein Projekt mit einer gespeicherten benutzerdefinierten Serveradresse starten und prüfen, dass die Windows-Vorschau trotzdem lokal über `127.0.0.1` läuft.

Die Kompilierung und Windows-Laufzeitprüfung wurden noch nicht bestätigt. Bestehende HTTP-/Security- und Lifecycle-Tests der Phase 0.2.2.1 bleiben die Modulbasis; sie ersetzen nicht die IDE-Integrationstests.

## Abgrenzung

Dies ist die erste Integrationsstufe. Es wird keine Unterstützung für externe Bind-Adressen durch den nativen Server eingeführt. Mongoose bleibt für Nicht-Windows-Builds erhalten; die Windows-Vorschau verwendet den nativen Server.


## Wiederherstellung vor der PWA-Diagnose – 22.12.2026

Die PWA-Diagnoseoberfläche und der JavaScript-Diagnosecallback wurden aus `WebView.pb` entfernt. Der WebView-Grundpfad und die Schaltfläche zum Auswählen und Laden einer HTML-Startdatei bleiben erhalten. Das Gadget wird mit einer gültigen Anfangsgröße erzeugt; die Diagnose wird erst nach abgeschlossener Funktionsabnahme wieder ergänzt.

Bei der Quellcodeprüfung wurde außerdem eine Inkonsistenz in der Runtime-Zuordnung gefunden:

- Die IDE und die Testprogramme übergeben `Libraries\JavaScript` als Runtime-Root.
- Der HTTP-Handler entfernte bisher nur `/spiderbasic/` aus der URL. Dadurch wurde `libraries\javascript\...` nochmals an den bereits auf `Libraries\JavaScript` zeigenden Root angehängt.
- Die Runtime-Validierung akzeptierte bisher nur `<WebApp>\spiderbasic` und wies den explizit übergebenen Installationspfad zurück.

Der reservierte URL-Alias lautet nun vollständig `/spiderbasic/libraries/javascript/`. Er wird auf genau den übergebenen Runtime-Ordner abgebildet. Zulässig sind der entsprechende Runtime-Unterordner im Export oder der separate `Libraries\JavaScript`-Ordner der passenden SpiderBasic-Installation. Die vorhandene Prüfung der vier Runtime-Marker bleibt bestehen.

### Vierstufige Funktionsabnahme

| Prüfung | Quellcode vorhanden | Windows-Laufzeitnachweis |
|---|---|---|
| WebView-Fenster/Gadget wird erstellt | Ja; Gadget mit nicht-null Anfangsgröße | OFFEN |
| `sbWebServer` wird eingebunden und gestartet | Ja; IDE-Integration und HTML-Teststart | OFFEN |
| `Pump()` verarbeitet Anfragen | Ja; Aufruf in `EventLoopCallback()` | OFFEN |
| Ausgewählte HTML-Datei wird angezeigt | Ja; URL wird nach erfolgreichem Serverstart gesetzt | OFFEN |

**Abnahmegrenze:** Diese Quellcodekorrekturen sind noch kein Funktionsnachweis. Vor jeder erneuten PWA-Diagnose müssen alle vier Prüfungen unter Windows mit PureBasic 6.50 x64 und SpiderBasic 4.00 erfolgreich ausgeführt und dokumentiert werden.