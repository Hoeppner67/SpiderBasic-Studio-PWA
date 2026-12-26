# FluentTheme – Vorbereitung und Icon-Zuordnung

## Ziel

Ein zweites, eigenständiges Theme mit originalen, mehrfarbigen Fluent UI System Icons als SVG. Der Funktionsumfang und die Einträge in `Theme.prefs` sollen dem vorhandenen TablerTheme entsprechen. TablerTheme und SilkTheme bleiben während der Erstellung unverändert.

Quelle: https://github.com/microsoft/fluentui-system-icons  
Lizenz: MIT, Copyright © 2020 Microsoft Corporation. Die vollständige Original-Lizenzdatei muss dem Theme-Archiv beiliegen.

## Technische Festlegungen

- Ausschließlich originale SVG-Dateien aus dem Unterordner `assets/<Iconname>/SVG/` verwenden.
- Für die Toolbar bevorzugt die Variante `32_color`; falls sie für ein Symbol nicht existiert, eine passende vorhandene Farbvariante verwenden und die tatsächliche ViewBox prüfen.
- Nicht die monochromen `regular`- oder `filled`-Varianten als Ersatz für ein fehlendes Farbsymbol verwenden, ohne dies ausdrücklich zu dokumentieren.
- SVG-Dateien unverändert übernehmen. Keine automatische Umfärbung und keine Rasterkonvertierung.
- Dateinamen im Theme vereinheitlichen (z. B. `new.svg`, `open.svg`), während die Herkunft im Zuordnungsmanifest erhalten bleibt.
- `Theme.prefs` soll alle Bereiche des TablerThemes abdecken: Menu, WebView, Template, FileViewer, Help, Compiler, ProjectPanel, Diff, Explorer, History, Misc und ProcedureBrowser.
- Die SVG-Unterstützung des vorhandenen Renderers ist bereits mit originalen Tabler-SVGs erfolgreich verwendet worden. Fluent-SVGs werden vor Freigabe auf unterstützte SVG-Elemente und Farbverläufe/Masken geprüft.

## Vorläufige Symbolzuordnung

| Tabler-Funktion / bisheriger Dateiname | Fluent UI Symbolkandidat |
|---|---|
| file-plus.svg / New | Document Add |
| folder-open.svg / Open | Folder Open |
| save.svg / Save | Save |
| close-file.svg / Close | Dismiss |
| preferences.svg / Preferences | Settings |
| undo.svg / Undo | Arrow Undo |
| redo.svg / Redo | Arrow Redo |
| cut.svg / Cut | Cut |
| copy.svg / Copy | Copy |
| clipboard.svg / Paste | Clipboard Paste |
| comment-add.svg | Comment Add |
| comment-remove.svg | Comment Dismiss |
| bookmark-add.svg | Bookmark Add |
| bookmark.svg | Bookmark |
| find.svg / Find | Search |
| search-files.svg | Search |
| play.svg / Compile | Play |
| compile-exe.svg / CreateEXE | App Generic / Document |
| bug.svg / Debugger | Bug |
| close.svg / Stop, Kill | Dismiss |
| debug-continue.svg / Run | Play Circle |
| debug-step.svg / Step | Arrow Step In |
| debug-step-over.svg / StepOver | Arrow Step Over |
| debug-step-out.svg / StepOut | Arrow Step Out |
| breakpoint.svg | Circle / Target |
| output.svg | Document / Text |
| watch.svg | Eye |
| variables.svg | Code |
| memory.svg | Memory |
| tools.svg | Wrench |
| folder-open.svg / Directory, FileViewer, Explorer | Folder |
| file.svg / File | Document |
| help.svg | Book Help |
| arrows-exchange.svg / GitHubSync | Arrow Sync |
| brand-github.svg / GitHubManager | GitHub brand mark (separat auf Lizenz/Markenbedingungen prüfen) |
| world-www.svg / Browser | Globe |

Die Zuordnung ist eine semantische Vorauswahl. Vor dem Archivbau müssen die konkreten Fluent-Dateien in der offiziellen Bibliothek vorhanden sein und visuell zur jeweiligen Funktion passen. Für Symbole ohne echte Fluent-Farbvariante ist ein klar erkennbarer Alternativkandidat zu wählen, nicht ein beliebiges Ersatzsymbol.

## Lizenzhinweis für das spätere Archiv

Das Archiv muss die vollständige Microsoft-MIT-Lizenzdatei unter `LICENSE-Fluent-UI-System-Icons.txt` enthalten. Zusätzlich eine `ATTRIBUTION.txt` mit Repository-URL, Projektname und Hinweis, dass die enthaltenen Symbole aus Microsoft Fluent UI System Icons stammen. Die Lizenz erlaubt Weitergabe und Veränderung unter Beibehaltung des Copyright- und Lizenzhinweises.

## Fertigstellungskriterien

1. Jede in TablerTheme verwendete Funktion besitzt einen Fluent-Gegenpart oder eine dokumentierte Ausnahme.
2. Alle referenzierten SVG-Dateien sind im Archiv vorhanden.
3. Keine defekten oder nicht unterstützten SVG-Features.
4. Farbige Darstellung bleibt bei 16/24/32-Pixel-Toolbargrößen erkennbar.
5. Theme-Archiv enthält `Theme.prefs`, SVGs, Lizenz und Attribution.
6. Erst danach wird FluentTheme in die Theme-Auswahl aufgenommen. Unvollständige bestehende Themes werden erst nach ausdrücklicher Freigabe aus der Auswahl entfernt.


## Zwischenstand: Prüfung der offiziellen Farb-SVGs (26.12.2026)

Die offizielle Repository-Struktur wurde anhand des rekursiven Git-Baums geprüft. Dabei zeigt sich eine wichtige Einschränkung: Die Farbvarianten sind **nicht für alle Fluent-Symbole vorhanden**. Die bloße Existenz eines Symbols im Fluent-Katalog bedeutet nicht, dass auch eine originale `*_color.svg`-Datei existiert. Die erste Symboltabelle oben ist daher nur eine Kandidatenliste und noch keine freigegebene Zuordnung.

### Direkt bestätigte Farb-SVGs

| Funktion | Offizielles Symbol | Vorhandene Farbdatei | Status |
|---|---|---|---|
| Neu | Document Add | `ic_fluent_document_add_24_color.svg` | vorhanden, 24 px |
| Lesezeichen | Bookmark | `ic_fluent_bookmark_32_color.svg` | vorhanden, 32 px |
| Dokument / Ausgabe | Document | `ic_fluent_document_32_color.svg` | vorhanden, 32 px |
| Variablen / Code | Code | `ic_fluent_code_24_color.svg` | vorhanden, 24 px |
| GitHub-Synchronisierung | Arrow Sync | `ic_fluent_arrow_sync_24_color.svg` | vorhanden, 24 px |
| Browser | Globe | `ic_fluent_globe_24_color.svg` | vorhanden, 24 px |

Quelle aller Dateien: `microsoft/fluentui-system-icons/assets/<Symbol>/SVG/` auf dem offiziellen Repository-Hauptzweig. Die Dateinamen und Größen müssen beim späteren Abruf exakt beibehalten bzw. im Theme-Archiv eindeutig umbenannt werden.

### Konsequenz für die Theme-Planung

- Eine vollständige FluentTheme-Entsprechung zum TablerTheme ist mit ausschließlich originalen Farb-SVGs derzeit **nicht nachgewiesen**.
- Für die vielen Toolbar-Aktionen (Speichern, Rückgängig, Wiederholen, Ausschneiden, Kopieren, Einfügen, Debugger, Einzelschritte, Einstellungen usw.) darf nicht stillschweigend auf monochrome SVGs zurückgegriffen werden. Das würde das Ziel eines durchgehend farbigen Themes verwässern.
- Auch die Größen 16/24/32 px sind pro Symbol nicht einheitlich verfügbar. Eine vorhandene 24-px-Datei kann technisch skaliert werden, aber das ist keine separate 32-px-Originalvariante.
- Bevorzugte Lösung bleibt: ausschließlich originale Farb-SVGs. Fehlende Funktionen müssen entweder mit einem semantisch passenden vorhandenen Farbsymbol abgedeckt oder ausdrücklich als nicht verfügbar dokumentiert werden.
- Falls die Abdeckung zu gering bleibt, sollten wir vor dem Archivbau entscheiden, ob ein anderes vollständiges farbiges SVG-Iconset besser geeignet ist. Keine Mischlösung ohne ausdrückliche Freigabe.

### Lizenz

Die offizielle `LICENSE`-Datei des Fluent-Repositorys wurde geprüft. Sie enthält die MIT-Lizenz mit Copyright-Hinweis © 2020 Microsoft Corporation. Für das spätere Archiv wird diese Datei unverändert als `LICENSE-Fluent-UI-System-Icons.txt` übernommen; zusätzlich kommt eine Attribution mit Projekt-URL und Herkunftshinweis hinzu.

### Nächster Arbeitsschritt

Die Symbolzuordnung wird erst dann als vollständig markiert, wenn für **jeden Eintrag aus allen Gruppen der TablerTheme-Theme.prefs** ein tatsächlicher Farb-SVG-Dateipfad bestätigt ist. Bis dahin wird weder ein unvollständiges ZIP erzeugt noch die Theme-Auswahl verändert.
