# Release-Inventar – Sprachdateien und Build-Quellen

Stand: 26.12.2026  
Branch: `develop`

## 1. Sprachkataloge – Prüfung des aktuellen Repository-Inhalts

Die aktuellen Dateien wurden im Branch `develop` eingesehen. Die Prüfung bestätigt Studio-spezifische Einträge in den folgenden Katalogen:

| Repository-Datei | Sichtbare Studio-Ergänzungen | Status |
|---|---|---|
| `Portable/Catalogs/Editor.catalog` | ChatGPT-/WebView-/PWA-Diagnose-Einträge | Kandidat, Basisvergleich fehlt |
| `Portable/Catalogs/Deutsch/Editor.catalog` | KI-Prompt-Modi, Vorschau, Einfügen, WebView, PWA, GitHub | Kandidat, Basisvergleich fehlt |
| `Portable/Catalogs/Francais/Editor.catalog` | KI-/WebView-/PWA-/GitHub-Einträge | Kandidat, Basisvergleich fehlt |
| `Portable/Catalogs/Italian/Editor.Catalog` | WebView-/PWA-Einträge; weniger sichtbare KI-/GitHub-Ergänzungen | Kandidat, Basisvergleich fehlt |
| `Portable/Catalogs/Spanish/Editor.catalog` | KI-/WebView-/PWA-/GitHub-Einträge | Kandidat, Basisvergleich fehlt |

Wichtig: Die bloße Existenz zusätzlicher Schlüssel beweist noch nicht, dass die gesamte Datei gegenüber der offiziellen SpiderBasic-Version geändert werden muss. Für eine belastbare Positivliste ist ein byte-/zeilenweiser Vergleich mit den Originalkatalogen derselben SpiderBasic-Version erforderlich. Diese Originaldateien liegen nicht als unabhängige Referenz im Studio-Repository vor. Daher wird hier bewusst keine endgültige Kopierfreigabe behauptet.

Die Katalogdateien befinden sich im Repository unter `Portable/Catalogs/`, dürfen aber **nicht** direkt in ein Release-Archiv übernommen werden. Für das Setup müssen die freigegebenen Dateien aus einer separaten Staging-Struktur stammen und einzeln an die vorhandene Installation kopiert werden. Das Verzeichnis `Portable` bleibt vollständig aus beiden Release-Paketen ausgeschlossen.

## 2. Studio-spezifische Includes im IDE-Einstiegspunkt

Die Prüfung von `Source/PureBasicIDE/PureBasicIncludes.pb` zeigt folgende Studio-Integrationen:

- `../../Modules/GitHubIntegration.pbi` – nur bei `#SpiderBasic`
- `ToolBarExAdapter.pb`
- `ChatGPTPromptSupport.pb` und `ChatGPTPromptIDE.pb` – bedingt durch SpiderBasic-Konfiguration
- `WebView.pb` – bedingt durch SpiderBasic-Konfiguration
- `ChatGPTIntegration.pb` – bedingt durch SpiderBasic-Konfiguration und WebView-Unterstützung
- `../../Modules/sbWebViewDiagnostics.pbi` – bedingt durch SpiderBasic-Konfiguration

Daraus ergibt sich ein erster sicherer Source-Inventar-Kern:

### Studio-eigene Module

- `Modules/ToolBarExModule.pbi`
- `Modules/UseSVGImageModule.pbi`
- `Modules/GitHubIntegration.pbi`
- `Modules/sbWebViewDiagnostics.pbi`
- weitere Module, die von diesen Dateien transitiv eingebunden werden (vor allem `UseIconModule.pbi` und `sbWebServer`-Abhängigkeiten, sofern tatsächlich referenziert)

### Studio-spezifische IDE-Dateien

- `Source/PureBasicIDE/ToolBarExAdapter.pb`
- `Source/PureBasicIDE/ChatGPTPromptSupport.pb`
- `Source/PureBasicIDE/ChatGPTPromptIDE.pb`
- `Source/PureBasicIDE/ChatGPTIntegration.pb`
- `Source/PureBasicIDE/WebView.pb` (vor Source-Paketaufnahme gegen Originaldatei vergleichen)
- geänderte Dateien wie `PureBasicIncludes.pb`, `Declarations.pb`, `ToolbarManagement.pb`, `UserInterface.pb`, `CompilerWindow.pb`, `IDEDebugger.pb`, `Preferences.pb`, `Language.pb`, `ThemeManagement.pb` und weitere nur nach vollständigem Diff gegen den passenden Upstream-Stand aufnehmen oder als Patch bereitstellen.

## 3. Kritische Lizenz- und Build-Abhängigkeit

Der IDE-Einstiegspunkt bindet viele weitere Originaldateien aus `Source/PureBasicIDE/` und `Source/PureBasicDebugger/` ein. Die fertige IDE kann daher nicht allein aus den oben aufgelisteten Studio-Dateien gebaut werden.

Das Entwicklerpaket darf nicht automatisch den gesamten IDE-Quellbaum enthalten. Die IDE-Dateien im Projektkopf unterliegen den dort angegebenen Fantaisie-Software-Lizenzbedingungen. Vor Weitergabe sind die konkreten Rechte für Quellcode, Änderungen und Weiterverteilung zu klären.

Wenn die Originalquellen nicht mit dem Source-Paket weitergegeben werden dürfen, muss das Entwicklerpaket stattdessen:
- die Studio-eigenen Module vollständig enthalten;
- die eigenen Änderungen als Patch/Overlay oder klar abgegrenzte geänderte Dateien enthalten;
- eine Anleitung enthalten, wie der Nutzer diese auf eine separat bezogene, passende SpiderBasic-IDE-Quellcodebasis anwendet;
- die benötigte SpiderBasic-/PureBasic-Version dokumentieren.

## 4. Nächste Schritte ohne unnötige Tests

1. Originalkataloge derselben SpiderBasic-Version als Referenz beschaffen (aus einer lokalen, lizenzierten Installation oder einem berechtigten Original-Source-Paket).
2. Nur die tatsächlich abweichenden Kataloge und Schlüssel ermitteln.
3. Vollständige Include-Kette der Studio-Module nachverfolgen und daraus eine Source-Whitelist erzeugen.
4. Änderungen der IDE-Dateien gegen den Upstream-Stand als Patchliste erfassen.
5. Lizenzfreigabe für Source- und Binärverteilung klären.
6. Erst danach Setup-Manifest und Source-Paketmanifest erstellen.

## Ergebnis

Die sichtbaren Studio-Sprachergänzungen sind in Deutsch, Französisch und Spanisch besonders umfangreich; Italienisch und der Root-Katalog enthalten ebenfalls PWA-/WebView-Ergänzungen. Eine endgültige Installations-Whitelist ist ohne den passenden Originalvergleich noch nicht seriös möglich. Die Studio-spezifischen Include-Einstiegspunkte sind dagegen bereits klar identifiziert.


## Verbindliche Release-Entscheidung

Für das Anwenderpaket werden **alle Sprachkataloge** der vorgesehenen Studio-Katalogsammlung übernommen. Eine Beschränkung auf nur geänderte Dateien oder ausgewählte Sprachen findet nicht statt. Im Release-Paket liegen sie unter `Catalogs/` und werden bei der Installation einzeln in das vorhandene `Portable/Catalogs/` kopiert.

Damit wird nicht das Verzeichnis `Portable` mitgeliefert. Ausschließlich die benötigten Katalogdateien werden aus der Repository-Katalogsammlung in eine separate Paketstruktur übernommen. Die fertige `sbStudioPWA.exe` und `TablerTheme.zip` gehören ebenfalls verbindlich in das Anwenderpaket.
