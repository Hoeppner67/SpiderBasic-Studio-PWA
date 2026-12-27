# Deutsche SpiderBasic-Hilfe

Eigenständige, lokal/offline nutzbare HTML-Testfassung der SpiderBasic-Hilfe.

## Teststart

1. Repository auf den Branch `feature/spiderbasic-vollstaendiger-befehlsindex` wechseln bzw. diesen Branch auschecken.
2. Den Ordner `Source/Documentation/SpiderBasic/Deutsch/` öffnen.
3. Im Repository-Stammverzeichnis `Tests\\Start-GermanHelp.cmd` doppelklicken. Alternativ `index.html` direkt mit Chromium, Chrome oder Edge öffnen.
4. Über das Inhaltsverzeichnis den Befehlsindex A–Z öffnen. Dort können alle 857 Funktionssignaturen nach Befehlsname, Bibliothek oder Signatur durchsucht und alphabetisch aufgerufen werden. Die Signaturen verweisen auf die zugehörigen Bibliothekslisten.

Ein lokaler Webserver ist für den ersten Test nicht erforderlich. Alle HTML-Seiten verwenden relative Links, eingebettetes CSS und JavaScript. Es werden keine externen Skripte, Stylesheets, Schriftarten oder sonstigen Ressourcen nachgeladen.

## Test mit SpiderBasic Studio PWA

Die Hilfe liegt als statische HTML-Ausgabe unter diesem Ordner. Für einen WebView-Test kann der Ordner als lokaler Inhalt bereitgestellt werden. Als Startdatei ist `index.html` zu verwenden. Die Hilfe ist nicht vom Debugger-WebView abhängig und benötigt keine PWA-Installation.

## Umfang der Testfassung

Derzeit sind 56 HTML-Seiten einschließlich Startseite und Befehlsindex vorhanden. Der alphabetische Befehlsindex umfasst 857 Funktionssignaturen aus allen 46 offiziellen Bibliotheksdateien. Der Index deckt alle 46 offiziellen Bibliotheken ab. Für die Bedienung sind die Befehle zusätzlich in vier alphabetische Übersichtsseiten nach Anfangsbuchstaben gruppiert:

- Image (17), Gadget (73), Window (41), InAppPurchase (9), Accelerometer (6), Geolocation (8), Notification (8), Keyboard (5), Mouse (10), Joystick (7), TouchScreen (6), Desktop (16), Font (4), Packer (4), 2DDrawing (30), Dialog (12), Sound (14), Toolbar (11), Menu (20), Screen (15), String, Mathematik, Datum/Zeit
- Dateisystem, Dateien, JSON, Datenbank
- Reguläre Ausdrücke, HTTP, WebSocket
- Zwischenablage, Sortierung, Runtime, System und Window (41 detailliert erläuterte Befehle)

Für Array, Clipboard, Debugger, Requester und Sort wurden ergänzende Referenzseiten erstellt. Die Mobile-Bibliothek ist mit 36 Befehlen als deutsche Detailreferenz ergänzt. Für Cipher wurde die Referenz um deutsche Beschreibungen, Parametererläuterungen, Rückgabewerte und Hinweise für alle 22 Befehle erweitert. Für Memory wurde die Referenz mit 26 Befehlen um Parametererläuterungen, Rückgabewerte und Hinweise ergänzt. Für Preference wurde die Referenz auf alle 27 Befehle mit deutschen Beschreibungen, Parametererläuterungen, Rückgabewerten und Hinweisen erweitert. Die VectorDrawing-Referenz wurde für alle 60 Befehle um deutsche Beschreibungen, Parameter, Rückgabewerte, Hinweise und die Beispiele der Originalreferenz erweitert. Die Sprite-Referenz wurde um deutsche Beschreibungen, Parameter, Rückgabewerte, Hinweise und Originalbeispiele für alle 22 Befehle erweitert. Die XML-Referenz wurde für alle 42 Befehle um deutsche Beschreibungen, Parameter, Rückgabewerte und Hinweise ergänzt. Auch die Seiten für Array (3 Befehle) und Clipboard (1 Befehl) wurden um deutsche Parametererläuterungen, Rückgabewerte, Hinweise und Beispiele ergänzt. Requester (4 Befehle) und Sort (4 Befehle) wurden ebenfalls um Parametererläuterungen, Rückgabewerte und Hinweise ergänzt. Debugger (3 Befehle) wurde um Parameter-/Rückgabewertabschnitte, Hinweise und ein Beispiel ergänzt. Memory (26), Preference (27), Sprite (22), XML (42), VectorDrawing (60), Mobile (36) und Gadget (73) sind nun ausführlicher dokumentiert. Runtime (7), System (14), WebSocket (5), Reguläre Ausdrücke (7) und HTTP (5) besitzen ebenfalls ergänzte Parameter-, Rückgabewert- und Hinweisabschnitte. Die Mobile-Referenz wurde für alle 36 Befehle um Parameter, Rückgabewerte, Hinweise und die Beispiele der Originalreferenz ergänzt. Die Gadget-Referenz enthält nun für alle 73 Befehle zusätzliche Parameter- und Rückgabewertabschnitte; vorhandene Funktionsbeschreibungen und typspezifische Hinweise bleiben erhalten. Auch Runtime (7), System (14), WebSocket (5), Reguläre Ausdrücke (7) und HTTP (5) wurden um deutsche Parameter- und Rückgabewertabschnitte sowie Hinweise ergänzt.

Die deutsche Fassung ist eine Arbeits- und Testversion, noch keine vollständige Übersetzung sämtlicher englischer SpiderBasic-Dokumentationsdetails. Alle 46 Bibliotheken sind im Befehlsindex erfasst und einer deutschen Übersichts- oder Referenzseite zugeordnet; die Tiefe der Erläuterungen ist je nach Bibliothek unterschiedlich. Der vollständige Befehlsindex wurde aus den 46 offiziellen englischen Bibliotheksdateien unter `English/` erzeugt. Er enthält alle dort mit `@Function` definierten 857 Funktionssignaturen. Die zuvor fehlenden 73 Einträge der Gadget-Bibliothek wurden ergänzt. Für die Window-Bibliothek liegt eine eigenständige deutsche Detailreferenz mit Beschreibungen und Parametererläuterungen zu allen 41 Befehlen vor. Für die Image-Bibliothek sind alle 17 Befehle dokumentiert. Zusätzlich liegen Detailreferenzen für InAppPurchase (9), Accelerometer (6), Geolocation (8), Notification (8), Keyboard (5), Mouse (10), Joystick (7) TouchScreen (6), Desktop (16), Font (4), Packer (4) und 2DDrawing (30), Dialog (12), Sound (14) und Toolbar (11), Menu (20) und Screen (15) vor. Die Detailbeschreibungen, Parametererläuterungen, Querverweise und Beispielprogramme sind für die übrigen Bibliotheken noch nicht vollständig übertragen; der Index ersetzt diese Detaildokumentation nicht.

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
- die abgeglichene Anzahl der Funktionen der bereits übertragenen Bibliotheksseiten sowie die Detailseiten mit 41 Window-, 17 Image-, 9 InAppPurchase-, 6 Accelerometer-, 8 Geolocation-, 8 Notification-, 5 Keyboard-, 10 Mouse-, 7 Joystick- und 6 TouchScreen-, 22 Cipher-, 26 Memory-, 27 Preference-, 22 Sprite-, 60 VectorDrawing-, 42 Xml-, 3 Array-, 1 Clipboard-, 3 Debugger-, 4 Requester-, 4 Sort- und 36 Mobile-Einträgen.

Der Test ist ein Strukturtest. Er ersetzt nicht den visuellen Test in Chromium/WebView und keine fachliche Prüfung der Übersetzungen.

## Grundsätze

- Die englischen Originaldateien unter `English/` bleiben unverändert.
- Befehlsnamen, Parameter, Konstanten und Codeelemente werden nicht übersetzt.
- Keine externen CDN- oder Netzwerkabhängigkeiten.
- Die Ausgabe ist für Chromium/WebView und die lokale Offline-Nutzung ausgelegt.
