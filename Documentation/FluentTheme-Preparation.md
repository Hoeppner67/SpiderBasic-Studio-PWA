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
| folder.svg / Directory | Folder |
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
