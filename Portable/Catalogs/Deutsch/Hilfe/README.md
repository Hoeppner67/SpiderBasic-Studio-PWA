# Deutsche SpiderBasic-Hilfe

Eigenständige, lokal/offline nutzbare HTML-Testfassung der SpiderBasic-Hilfe.

## Teststart

1. Den aktuellen Stand aus dem Branch `develop` verwenden. Die deutsche Hilfe ist in `develop` integriert.
2. Den Ordner `Source/Documentation/SpiderBasic/Deutsch/` öffnen.
3. Im Repository-Stammverzeichnis `Tests\\Start-GermanHelp.cmd` doppelklicken. Alternativ `index.html` direkt mit Chromium, Chrome oder Edge öffnen.
4. Über das Inhaltsverzeichnis den Befehlsindex A–Z öffnen. Dort können alle 857 Funktionssignaturen nach Befehlsname, Bibliothek oder Signatur durchsucht und alphabetisch aufgerufen werden. Die Signaturen verweisen auf die zugehörigen Bibliothekslisten.

Ein lokaler Webserver ist für den ersten Test nicht erforderlich. Alle HTML-Seiten verwenden relative Links, eingebettetes CSS und JavaScript. Es werden keine externen Skripte, Stylesheets, Schriftarten oder sonstigen Ressourcen nachgeladen.

## Test mit SpiderBasic Studio PWA

Die Hilfe liegt als statische HTML-Ausgabe unter diesem Ordner. In SpiderBasic Studio PWA öffnet **Hilfe → Deutsche Hilfe** die Startdatei `index.html` in einem eigenen WebView-Fenster mit Zurück-, Vorwärts- und Start-Schaltflächen. Die Hilfe ist nicht vom Debugger-WebView abhängig und benötigt keine PWA-Installation. Unter GTK2 steht WebView nicht zur Verfügung.

## Umfang der Testfassung

Derzeit sind 56 HTML-Seiten einschließlich Startseite und Befehlsindex vorhanden. Der alphabetische Befehlsindex umfasst 857 Funktionssignaturen aus allen 46 offiziellen Bibliotheksdateien. Die vier alphabetischen Übersichtsseiten verlinken die Befehle nach Anfangsbuchstaben. Ein zusätzlicher Quellabgleich ordnet jede der 857 offiziellen Funktionsdeklarationen aus den 46 englischen Bibliotheksdateien einer deutschen Referenzseite zu.

Die 46 Bibliotheken sind jeweils einer deutschen Übersichts- oder Referenzseite zugeordnet. Ausführliche Funktionsreferenzen mit Beschreibungen, Parametern, Rückgabewerten und Hinweisen liegen unter anderem für Window (41), Gadget (73), Image (17), 2DDrawing (30), Sprite (22), VectorDrawing (60), XML (42), Mobile (36), Memory (26), Preference (27), Cipher (22), Array (3), Clipboard (1), Debugger (3), Requester (4), Sort (4), Runtime (7), System (14), WebSocket (5), HTTP (5) und Reguläre Ausdrücke (7) vor. Für zahlreiche dieser Bibliotheken sind zusätzlich die Beispiele aus den offiziellen Quelldateien enthalten.

JSON wurde um eine Einzelreferenz mit deutschen Parameter-, Rückgabewert- und Hinweisabschnitten für alle 50 Befehle erweitert. Weitere Bibliotheksseiten – insbesondere File, FileSystem, Database und Date – enthalten thematisch gegliederte Funktionsreferenzen und Anwendungshinweise. Die deutsche Fassung bleibt eine Arbeitsversion: Die Übersetzungstiefe ist je nach Bibliothek unterschiedlich; einzelne Remarks und Beispielkommentare können noch ergänzt oder fachlich gegengeprüft werden.

## Automatischer Strukturtest

Im Repository-Stammverzeichnis PowerShell ausführen:

```powershell
.\Tests\Test-GermanHelp.ps1
```

Der Test prüft:
- vorhandene HTML-Dateien und UTF-8-/Deutsch-Kennzeichnung,
- lokale Links und Sprungmarken,
- doppelte HTML-IDs,
- externe Ressourcen-Einbindungen,
- den Abgleich aller 857 offiziellen Funktionsdeklarationen aus 46 englischen Bibliotheksdateien mit den deutschen Referenzseiten,
- die abgeglichene Anzahl der Funktionen der bereits übertragenen Bibliotheksseiten sowie die Detailseiten mit 41 Window-, 17 Image-, 9 InAppPurchase-, 6 Accelerometer-, 8 Geolocation-, 8 Notification-, 5 Keyboard-, 10 Mouse-, 7 Joystick- und 6 TouchScreen-, 22 Cipher-, 26 Memory-, 27 Preference-, 22 Sprite-, 60 VectorDrawing-, 42 Xml-, 3 Array-, 1 Clipboard-, 3 Debugger-, 4 Requester-, 4 Sort- und 36 Mobile-Einträgen.

Der Test ist ein Strukturtest. Er ersetzt nicht den visuellen Test in Chromium/WebView und keine fachliche Prüfung der Übersetzungen.

## Grundsätze

- Die englischen Originaldateien unter `English/` bleiben unverändert.
- Befehlsnamen, Parameter, Konstanten und Codeelemente werden nicht übersetzt.
- Keine externen CDN- oder Netzwerkabhängigkeiten.
- Die Ausgabe ist für Chromium/WebView und die lokale Offline-Nutzung ausgelegt.
