# PWA-Integrationstest für erzeugte SpiderBasic-WebApps

Dieser Test prüft den tatsächlichen Output des PWA-Builds. Er ist vom isolierten Browser-Akzeptanztest in `index.html` getrennt.

## Voraussetzungen

- Eine mit SpiderBasic Studio im PWA-Tab erzeugte WebApp.
- Ein lokaler HTTP-Server, der die Testseite und den erzeugten Output unter derselben Origin ausliefert.
- Ein eigener Port für diesen Test, z. B. `19119`. Nicht den Port des isolierten Akzeptanztests verwenden, weil dort bereits ein eigener Test-Service-Worker registriert werden kann.

## Ordner vorbereiten

Lege lokal einen Ordner an, z. B. `C:\SBStudio-PWA-Integration`.

Kopiere aus diesem Repository:

- `Tests/PWA/integration.html` nach `C:\SBStudio-PWA-Integration\integration.html`

Kopiere anschließend den vollständigen Output deiner erzeugten PWA in:

- `C:\SBStudio-PWA-Integration\generated\`

Die erzeugte Startdatei muss dann beispielsweise hier liegen:

`C:\SBStudio-PWA-Integration\generated\index.html`

Manifest, `service-worker.js`, JavaScript-Dateien, Ressourcen und Icon-Unterordner müssen ihre relative Verzeichnisstruktur behalten.

## Server starten

PowerShell im Ordner `C:\SBStudio-PWA-Integration` öffnen und den bereits verwendeten PowerShell-.NET-HTTP-Server auf Port 19119 starten. Für `.webmanifest` muss der MIME-Typ `application/manifest+json`, für `.wasm` `application/wasm` sein.

Danach öffnen:

`http://127.0.0.1:19119/integration.html`

Im Eingabefeld steht standardmäßig:

`./generated/index.html`

Falls deine Startdatei anders heißt oder in einem anderen Unterordner liegt, den relativen Pfad entsprechend ändern.

## Testablauf

1. Integrationstest starten.
2. Ergebnisse zu HTML, Manifest, Start-URL, Icons, Service-Worker-Datei und aktiver Kontrolle prüfen.
3. Bei Fehlern die Diagnose und die vollständigen FAIL-Meldungen sichern.
4. Nur wenn alle Online-Prüfungen bestanden sind, den Server in PowerShell mit `Strg+C` beenden.
5. In der weiterhin geöffneten Testseite „Offline-Navigation prüfen“ anklicken.
6. Danach den Server wieder starten, falls weitere Tests nötig sind.

Der Offline-Test navigiert die eingebettete WebApp auf eine neue URL-Variante. Damit muss der Service Worker die Navigation aus seinem gespeicherten Navigations-Fallback liefern. Das bestätigt die Offline-Navigation, aber nicht automatisch, dass jede Funktion oder jede Ressource der Anwendung offline arbeitet.

## Hinweise

- Die Testseite darf nicht per Doppelklick geöffnet werden.
- Testseite und erzeugte PWA müssen dieselbe Origin (Protokoll, Host und Port) haben.
- Die Testseite registriert selbst keinen Service Worker. Dadurch kann der Service Worker der erzeugten PWA seinen eigenen Scope verwenden.
- Die erzeugte PWA muss im Unterordner `generated` liegen, damit ihr Service-Worker-Scope auf diesen Ordner begrenzt bleibt.
- Nach Änderungen an der erzeugten PWA ggf. alte Service-Worker-/Cache-Daten für genau diese Test-Origin im Browser entfernen oder einen neuen Test-Port verwenden.
