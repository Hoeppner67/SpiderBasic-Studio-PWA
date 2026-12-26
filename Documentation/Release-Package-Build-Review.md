# Release-Paketprüfung – Build- und Quellabhängigkeiten (Fortsetzung)

Stand: 26.12.2026  
Branch: `develop`

## 1. Korrektur und Präzisierung des Build-Audits

Die Prüfung der aktuellen Dateien bestätigt:

### Windows

`Source/PureBasicIDE/MakeWindows.cmd` erstellt den SpiderBasic-IDE-Build lokal unter `Source/PureBasicIDE/Build/<Architektur>/SpiderBasic.exe`. Der Build schreibt die fertige EXE nicht in die installierte SpiderBasic-Installation. Das ist die richtige Grundlage für das Anwenderpaket.

Für das Release-Artefakt muss die Ausgabe nach erfolgreichem Build in das Setup-Staging kopiert und dort als `sbStudioPWA.exe` benannt werden. Die Quelldatei `SpiderBasic.exe` im Build-Verzeichnis wird nicht in der Installation umbenannt; die Originalinstallation bleibt unverändert.

### Linux/macOS

Das vorhandene Makefile verwendet im SpiderBasic-Modus `HOME=$(SPIDERBASIC_HOME)` und setzt das IDE-Ziel auf `$(HOME)/SpiderBasic` bzw. `$(HOME)/SpiderBasic.app`. Es bindet außerdem Produktressourcen wie ColorTable, ColorSchemes und Theme-Verzeichnisse aus der vorhandenen Installation ein; die Theme-Ziele verweisen unter anderem auf `$(THEMEFOLDER)/SilkTheme.zip`.

Daher darf das bestehende Makefile für einen Release-Build nicht unverändert als paketierender Build-Aufruf verwendet werden: Es kann in die vorhandene Produktinstallation schreiben. Für Linux/macOS ist ein isoliertes Output-/Staging-Override oder ein separates Release-Makefile erforderlich. Die vorhandene Installation darf nur als Quelle für notwendige Build-Abhängigkeiten dienen.

## 2. Studio-spezifische Include-Einstiegspunkte bestätigt

Die aktuelle `PureBasicIncludes.pb` bindet bei der SpiderBasic-Konfiguration direkt ein:

- `Modules/GitHubIntegration.pbi`
- `Source/PureBasicIDE/ToolBarExAdapter.pb`
- `Source/PureBasicIDE/ChatGPTPromptSupport.pb`
- `Source/PureBasicIDE/ChatGPTPromptIDE.pb`
- `Source/PureBasicIDE/WebView.pb`
- `Source/PureBasicIDE/ChatGPTIntegration.pb`
- `Modules/sbWebViewDiagnostics.pbi`

Die folgenden Module sind im Repository vorhanden und sind Teil des Source-Inventars:

- `Modules/ToolBarExModule.pbi`
- `Modules/UseSVGImageModule.pbi`
- `Modules/GitHubIntegration.pbi`
- `Modules/sbWebViewDiagnostics.pbi`

Die vier genannten Module enthalten derzeit keine eigenen `XIncludeFile`-/`IncludeFile`-Anweisungen. Das bedeutet nicht, dass keine Laufzeit-/Compilerabhängigkeiten bestehen; es grenzt aber die direkte PureBasic-Include-Kette ein.

## 3. Geänderte IDE-Dateien – Vorgehen

Nicht den gesamten `Source/PureBasicIDE`-Ordner blind als Studio-Source veröffentlichen. Das Repository enthält auch den IDE-Quellbaum der Originalsoftware.

Empfohlene Release-Form:

- eigene Studio-Dateien und Module separat aufnehmen;
- Änderungen an Originaldateien als Patch-Dateien oder als klar dokumentiertes Overlay liefern;
- für das Anwenden der Patches eine lokal vorhandene, passende SpiderBasic-Quellcodebasis voraussetzen;
- nur dann vollständige Originaldateien mitliefern, wenn die konkrete Lizenz die Weitergabe erlaubt.

Die relevanten geänderten Dateien müssen aus dem Git-Diff gegen den tatsächlich verwendeten Upstream-Stand ermittelt werden. Ein Vergleich nur mit einem möglicherweise anderen SpiderBasic-Release ist nicht ausreichend.

## 4. Sprachkataloge – Freigabe weiterhin offen

Die aktuellen Studio-Katalogkandidaten befinden sich im Repository unter `Portable/Catalogs/`, werden aber nicht direkt aus diesem Verzeichnis in ein Release übernommen.

Die Kandidaten sind:

- Root: `Editor.catalog`
- `Deutsch/Editor.catalog`
- `Francais/Editor.catalog`
- `Italian/Editor.Catalog`
- `Spanish/Editor.catalog`

In diesen Dateien sind Studio-spezifische Schlüssel für KI, GitHub, WebView und PWA sichtbar. Für eine sichere Freigabe ist ein inhaltlicher Vergleich mit den Katalogen aus exakt der unterstützten SpiderBasic-Basis notwendig. Ohne diese Referenzdateien ist eine definitive Whitelist nicht möglich.

## 5. Paketmanifest – vorgeschlagene Trennung

### Anwenderpaket

Enthält ausschließlich:

- `sbStudioPWA.exe` (Windows-Build-Artefakt)
- einzeln freigegebene, angepasste Sprachkataloge
- `TablerTheme.zip` und erforderliche Theme-Lizenz-/Attributionsdateien
- `Install.cmd` / `Install.ps1`
- Installationsmanifest und Anleitung

Das Paket enthält **keinen Ordner `Portable`**, keine Dateien daraus und keine SpiderBasic-Compiler-/SDK-/Library-Bestandteile.

### Source-Paket

Enthält ausschließlich weitergabefähige Inhalte:

- Studio-eigene Module
- Studio-spezifische IDE-Dateien
- Patches für geänderte Originaldateien
- eigene Ressourcen, Examples, Build-Skripte, Dokumentation und Lizenzhinweise

Keine Compiler, SDKs, Residents, Libraries oder vollständigen Original-IDE-Quellbäume ohne geklärtes Weitergaberecht.

## 6. Noch offene Voraussetzung

Der Installer soll nur Ergänzungen einer bestehenden SpiderBasic-Installation bereitstellen. Da die Deinstallation über die reguläre SpiderBasic-Installation erfolgen soll, muss vor dem Release geklärt werden, wie deren vorhandene Deinstallations-/Installationsverwaltung zusätzliche Dateien registriert. Der Studio-Installer erhält keine eigene Deinstallationsfunktion.

## 7. Nächster risikoarmer Schritt

Als nächstes sollten wir einen exakten Upstream-Vergleich erstellen. Dafür wird die Originalquelle der tatsächlich unterstützten SpiderBasic-Version benötigt, insbesondere:

1. die passenden Sprachkataloge;
2. die passenden IDE-Quelldateien;
3. die zugehörigen Lizenzbedingungen.

Erst mit diesem Referenzstand können wir automatisiert eine präzise Liste geänderter IDE-Dateien und Sprachkataloge erstellen. Bis dahin bleibt die Freigabe der Kandidaten vorläufig.


## Verbindliche Präzisierung des Setup-Inhalts

Das Setup enthält zwingend:
- `sbStudioPWA.exe`;
- **alle Sprachkataloge** der Studio-Katalogsammlung, unabhängig davon, ob einzelne Dateien gegenüber der SpiderBasic-Basis geändert wurden;
- `TablerTheme.zip`;
- Installer, Manifest und Anleitung.

Die Katalogdateien werden im Setup außerhalb eines `Portable`-Verzeichnisses unter `Catalogs/` gesammelt und bei der Installation einzeln in die vorhandene SpiderBasic-Struktur unter `Portable/Catalogs/` kopiert. Das Verzeichnis `Portable` selbst und sämtliche übrigen Inhalte daraus bleiben vollständig ausgeschlossen.
