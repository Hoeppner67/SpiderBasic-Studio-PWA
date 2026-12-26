# sbStudioPWA Release-Pakete – Arbeitsinventar

Stand: 26.12.2026  
Branch: `develop`

Dieses Dokument legt die Trennung der beiden Release-Artefakte fest. Es ist ein Arbeitsinventar, noch keine Freigabe- oder Lizenzprüfung.

## 1. Paket A: sbStudioPWA-Setup (Anwenderpaket)

Zweck: Eine vorhandene, separat installierte SpiderBasic-Installation um die fertige Studio-IDE und ausdrücklich freigegebene Studio-Ressourcen ergänzen.

Vorgesehene Inhalte:

- `sbStudioPWA.exe`: fertige Windows-Anwendung. Sie wird aus der für SpiderBasic konfigurierten IDE erstellt und als eigenständige Datei neben `SpiderBasic.exe` installiert.
- Angepasste Sprachkataloge, jeweils nur die Studio-spezifischen bzw. tatsächlich geänderten Katalogdateien.
- `TablerTheme.zip` einschließlich der erforderlichen Tabler-Lizenz- und Attributionsdateien, soweit diese nicht bereits im Theme-Archiv enthalten sind.
- `Install.cmd` und/oder ein PowerShell-Installationsskript.
- Installationsmanifest und kurze Anleitung.

**Harte Ausschlussregel:** Das Release-Paket enthält kein Verzeichnis `Portable`, keine Dateien daraus und keine Kopien von Compiler, SDK, Residents, Libraries oder anderen SpiderBasic-Laufzeit-/Lizenzbestandteilen. Das vorhandene `Portable`-Verzeichnis der Zielinstallation wird nicht als Ganzes ersetzt. Die Installation darf nur die ausdrücklich erlaubten einzelnen Sprach- und Theme-Dateien in deren vorhandene Zielunterverzeichnisse kopieren.

Die Originaldatei `SpiderBasic.exe` wird nicht umbenannt oder überschrieben. Die fertige Studio-Anwendung wird zusätzlich als `sbStudioPWA.exe` installiert.

### Vorläufige Sprachkatalog-Kandidaten im Repository

Die folgenden Dateien enthalten nach dem aktuellen Quellstand Studio-/KI-/PWA-bezogene Ergänzungen oder müssen für die Release-Auswahl verglichen werden:

- `Portable/Catalogs/Deutsch/Editor.catalog`
- `Portable/Catalogs/Francais/Editor.catalog`
- `Portable/Catalogs/Italian/Editor.Catalog`
- `Portable/Catalogs/Spanish/Editor.catalog`
- `Portable/Catalogs/Editor.catalog`

Die Schreibweise der Dateinamen ist absichtlich wie im Repository wiedergegeben. Vor dem Erstellen des Setup-Pakets muss für jede Datei geklärt werden, ob sie gegenüber der unterstützten SpiderBasic-Basis tatsächlich geändert ist. Compiler-, Debugger- und Libraries-Kataloge werden nicht pauschal übernommen, nur weil sie im Repository liegen.

### Installationsverhalten

1. Vorhandenes SpiderBasic-Verzeichnis auswählen oder erkennen.
2. Installation und unterstützte Version prüfen.
3. Vorhandene Zieldateien sichern, soweit sie ersetzt werden sollen.
4. `sbStudioPWA.exe` und nur die freigegebenen Katalog-/Theme-Dateien installieren.
5. Keine Originaldatei `SpiderBasic.exe` verändern.
6. Installationsbericht schreiben.

Die Deinstallation bleibt Bestandteil der regulären SpiderBasic-Deinstallation. Deshalb muss vor Release geklärt sein, wie die reguläre Deinstallationsroutine die zusätzlich installierten Dateien erfasst. Der Studio-Installer erhält keine eigene Deinstallationsfunktion.

## 2. Paket B: sbStudioPWA-Source (Entwicklerpaket)

Zweck: Die Studio-spezifischen Quellen, Module, Ressourcen, Build-Skripte und Anleitungen bereitstellen, damit ein Entwickler mit einer separat bezogenen und lizenzierten SpiderBasic-/PureBasic-Entwicklungsumgebung die Anwendung selbst bauen kann.

Vorgesehene Inhalte aus diesem Repository:

- Studio-spezifische bzw. angepasste Dateien aus `Source/PureBasicIDE/`
- eigene Module aus `Modules/`
- benötigte Theme-Quelldateien und Ressourcen, insbesondere `Source/PureBasicIDE/data/TablerTheme/`
- erforderliche IDE-Ressourcen, Dialoge und Icons, soweit ihre Lizenz die Weitergabe erlaubt
- Build-Skripte und Dokumentation
- Lizenz- und Drittanbieterhinweise

Nicht enthalten:

- `Portable/` vollständig
- SpiderBasic-Compiler, PureBasic-Compiler, SDKs, Residents, Libraries oder andere nicht zur Weitergabe freigegebene Bestandteile
- fremde Originaldateien, deren Lizenz eine Weitergabe im Source-Paket nicht gestattet

**Wichtige Build-Voraussetzung:** Der vorhandene Windows-Build in `Source/PureBasicIDE/MakeWindows.cmd` baut die IDE mit dem nativen PureBasic-Compiler und schaltet über `PB_JAVASCRIPT=1` auf die SpiderBasic-Konfiguration um. Er verlangt derzeit eine lokale PureBasic-Installation sowie eine lokale SpiderBasic-Installation. Die im Skript festgelegten Compiler-Versionen müssen vor der Release-Automatisierung verifiziert und dokumentiert werden.

Ein vorhandenes `Source/PureBasicIDE/Makefile` ist für Linux/macOS vorhanden. Daraus allein folgt noch nicht, dass die vollständigen SpiderBasic-Studio-Konfigurationen auf beiden Plattformen bereits korrekt gebaut werden können. Linux- und macOS-Builds müssen anhand der tatsächlichen Build-Abhängigkeiten separat geprüft werden.

## 3. Plattform-Builds

Geplante Artefakte:

| Host-Plattform | Build-Artefakt |
|---|---|
| Windows | `sbStudioPWA.exe` |
| Linux | `sbStudioPWA` |
| macOS | `sbStudioPWA.app` |

Builds sollen auf der jeweiligen Zielplattform mit den dort installierten, lizenzierten Entwicklungsumgebungen erzeugt werden. Keine Compiler- oder SDK-Dateien werden in das Source-Paket kopiert.

## 4. Noch zu erledigende Inventarisierung

- [ ] Die tatsächlichen Änderungen der Sprachkataloge gegen die jeweilige unterstützte SpiderBasic-Basis vergleichen.
- [ ] Alle von `PureBasicIncludes.pb` eingebundenen Studio-Erweiterungen und deren Ressourcenabhängigkeiten erfassen.
- [ ] Den Windows-Buildpfad für das Studio-Artefakt nachvollziehen: Ausgabename, Ausgabeverzeichnis, Icons und Ressourcen.
- [ ] Linux- und macOS-Buildpfade für die SpiderBasic-Konfiguration anhand der vorhandenen Build-Dateien nachvollziehen.
- [ ] Rechte und Lizenzbedingungen für IDE-Originaldateien, angepasste Dateien, Icons, Theme-Ressourcen und Module prüfen.
- [ ] Mit dem regulären SpiderBasic-Installations-/Deinstallationsmechanismus klären, wie Zusatzdateien registriert werden.
- [ ] Erst danach das endgültige Setup-Manifest und die Source-Paketliste erzeugen.

## 5. Release-Grundsatz

Die beiden Pakete werden aus derselben Git-Revision und derselben Release-Version erzeugt. Das Setup enthält nur das fertige Windows-Programm und freigegebene Laufzeit-Ergänzungen. Das Source-Paket enthält nur weitergabefähige Studio-Quellen und Build-Hilfen. Das Verzeichnis `Portable` ist in beiden Paketen vollständig ausgeschlossen.


## Verbindliche Präzisierung des Anwenderpakets

Das Anwenderpaket muss **alle Sprachkataloge** aus dem Studio-Repository enthalten, nicht nur eine Auswahl der vermeintlich geänderten Kataloge. Die Kataloge werden im Release-Paket unter einem separaten Verzeichnis `Catalogs/` abgelegt. Das Paket enthält weiterhin keinen Ordner namens `Portable` und keine Compiler-, SDK-, Residents-, Libraries- oder sonstigen SpiderBasic-Laufzeitbestandteile.

Das Anwenderpaket enthält verbindlich:
- die fertige Windows-Anwendung `sbStudioPWA.exe`;
- sämtliche Sprachkataloge aus der vorgesehenen Katalogsammlung, einschließlich aller Sprachunterverzeichnisse und der Basis-/Root-Kataloge;
- `TablerTheme.zip`;
- das Installationsskript, Manifest und die Anleitung.

Der Installer kopiert die Katalogdateien einzeln in das bereits vorhandene Zielverzeichnis `Portable/Catalogs/` der SpiderBasic-Installation und `TablerTheme.zip` einzeln in deren vorhandenes Theme-Verzeichnis. Das vorhandene `Portable`-Verzeichnis wird weder mitgeliefert noch als Ganzes ersetzt. Die Original-EXE bleibt erhalten; die Studio-EXE wird zusätzlich als `sbStudioPWA.exe` installiert.

Diese Vorgabe ersetzt die frühere Annahme, dass nur geänderte Katalogdateien oder nur ausgewählte Sprachen in das Setup gehören.
