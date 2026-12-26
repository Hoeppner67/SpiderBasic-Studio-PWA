# Release-Build-Audit – sbStudioPWA

Stand: 26.12.2026  
Branch: `develop`

## Ergebnis der zweiten Release-Prüfung

Die vorhandenen Build-Dateien sind eine gute Grundlage, erzeugen aber noch nicht automatisch zwei fertige Release-Pakete. Insbesondere muss zwischen einem Build in einer lokalen SpiderBasic-Entwicklungsinstallation und einem paketfähigen Build-Artefakt unterschieden werden.

## 1. Windows-Build

Datei: `Source/PureBasicIDE/MakeWindows.cmd`

Der SpiderBasic-Modus:

- verwendet den nativen PureBasic-Compiler zum Erstellen der IDE;
- verlangt eine lokale PureBasic-Installation;
- verlangt eine lokale SpiderBasic-Installation mit `Compilers/sbcompiler.exe`;
- schaltet über `PB_JAVASCRIPT=1` auf die SpiderBasic-Konfiguration;
- schreibt das Ergebnis aktuell nach `Build/<Architektur>/SpiderBasic.exe`;
- verwendet SpiderBasic-Logo und Versionsinformationen.

Das ist für den lokalen Build bereits günstig, weil die Ausgabe im Build-Verzeichnis bleibt und nicht in die installierte Produktdatei schreibt. Für das Setup muss das Artefakt nach erfolgreichem Build kontrolliert als `sbStudioPWA.exe` bereitgestellt werden. Die originale `SpiderBasic.exe` bleibt unverändert.

Der Versionscheck im Skript enthält derzeit konkrete Versionsvorgaben (PureBasic 6.50 x64 sowie SpiderBasic-Beta-Version). Diese müssen vor einem Release mit der tatsächlich unterstützten SpiderBasic-Version abgeglichen und zentral dokumentiert werden.

## 2. Linux- und macOS-Build

Datei: `Source/PureBasicIDE/Makefile`

Das Makefile unterstützt bereits die SpiderBasic-Konfiguration über `PB_JAVASCRIPT=1`. Es setzt dann:

- `HOME=$(SPIDERBASIC_HOME)`
- `IDENAME=SpiderBasic`
- SpiderBasic-Icon und SpiderBasic-Dokumentationspfad
- `SpiderBasic=1` als Compilerkonstante

**Wichtige Abweichung zum Windows-Skript:** Das Makefile setzt das Ziel aktuell auf die installierte Produktposition (`$(HOME)/SpiderBasic` bzw. unter macOS `$(HOME)/SpiderBasic.app`). Außerdem können Build-Abhängigkeiten Dateien wie ColorTable, ColorSchemes und SilkTheme in das Produktverzeichnis kopieren. Das ist für einen reproduzierbaren Paket-Build nicht geeignet, solange es nicht durch ein separates lokales Staging-/Output-Verzeichnis gesteuert wird.

Daher ist die Aussage „Linux/macOS-Build bereits paketfertig“ noch nicht belegt. Vor einem Release ist ein eigener, nicht-destruktiver SpiderBasic-Studio-Buildpfad erforderlich, der:

1. die vorhandene SpiderBasic-Installation nur als Eingabe/Abhängigkeit verwendet;
2. alle erzeugten Dateien in ein lokales Build-/Staging-Verzeichnis schreibt;
3. die IDE-Ausgabe als `sbStudioPWA` bzw. `sbStudioPWA.app` benennt;
4. keine Compiler-, SDK-, Residents- oder Library-Dateien kopiert;
5. keine Originaldateien der installierten SpiderBasic-Version überschreibt.

## 3. Theme- und Sprachressourcen

- Die Quelldateien des TablerThemes liegen unter `Source/PureBasicIDE/data/TablerTheme/`.
- Dort liegen auch `ATTRIBUTION.txt` und `LICENSE-Tabler-Icons.txt`.
- Das Theme-Archiv im Produktverzeichnis ist ein separates Release-Artefakt und muss aus diesen freigegebenen Theme-Quelldateien erzeugt werden.
- Die Sprachkataloge im Repository liegen unter `Portable/Catalogs/`; dieses Verzeichnis darf nicht in ein Release-Archiv übernommen werden.
- Für das Setup müssen nur ausdrücklich freigegebene, gegenüber der unterstützten SpiderBasic-Basis geänderte Katalogdateien in eine separate Staging-Struktur kopiert werden. Der Installer installiert diese Dateien einzeln in die vorhandene Zielinstallation.

Die Dateien `Editor.catalog` (Root) sowie die Sprachvarianten Deutsch, Francais, Italian und Spanish sind Kandidaten für den Katalogvergleich. Vorläufig nicht pauschal aufnehmen: Compiler-, Debugger- und Libraries-Kataloge.

## 4. Source-Paket: Mindestumfang und Lizenzprüfung

Das Source-Paket muss den vollständigen Studio-spezifischen Quellcode enthalten, aber keine SpiderBasic- oder PureBasic-Produktdateien. Dazu gehören mindestens:

- angepasste IDE-Quellen und Include-Dateien aus `Source/PureBasicIDE/`;
- eigene Module aus `Modules/`;
- erforderliche eigene Ressourcen und Dialoge;
- Build-Skripte, Tests, Beispiele und Dokumentation;
- Lizenz- und Attributionsdateien für eigene und eingebundene Drittanbieter-Komponenten.

Nicht jede Datei unter `Source/PureBasicIDE/` darf automatisch weitergegeben werden. Der Repository-Kopf weist für IDE-Quellen auf Fantaisie Software-Lizenzbedingungen hin (GPL und Fantaisie Software dual licensing). Deshalb muss vor der Veröffentlichung jede Original- oder angepasste IDE-Datei auf ihre konkrete Weitergabeberechtigung geprüft werden. Ein öffentliches Git-Repository allein ist keine ausreichende Freigabe für ein beliebiges Binär- oder Source-Release.

## 5. Nächste konkrete Arbeitspakete

1. **Katalog-Diff:** Kandidaten gegen die passende SpiderBasic-Originalversion vergleichen und eine Positivliste erzeugen.
2. **Windows-Artefakt:** Build-Ausgabe nach erfolgreichem Build in ein Setup-Staging kopieren/umbenennen; keine Änderung an der Originalinstallation.
3. **Linux/macOS-Staging:** Makefile-Overrides oder separates Studio-Release-Makefile erstellen, damit weder IDE noch Ressourcen in `SPIDERBASIC_HOME` geschrieben werden.
4. **Source-Whitelist:** Studio-eigene Module und geänderte IDE-Dateien von unveränderten/lizenzbeschränkten Originaldateien trennen.
5. **Setup-Manifest:** Nur die fertige Windows-EXE und die freigegebenen Katalog-/Theme-Dateien auflisten.
6. **Installer-Integration:** Prüfen, wie die reguläre SpiderBasic-Installation die Zusatzdateien bei Updates und Deinstallation verwaltet.

## 6. Release-Sperren

Noch nicht erstellen oder veröffentlichen:

- keine endgültige Setup-ZIP;
- kein Source-ZIP mit ungeprüften IDE-Originaldateien;
- keine Linux-/macOS-Binärdateien ohne erfolgreiche Builds auf den Zielplattformen;
- keine Änderung der installierten `SpiderBasic.exe`;
- keine Übernahme des Verzeichnisses `Portable` oder seiner Inhalte als Ganzes.

## Fazit

Windows besitzt bereits einen brauchbaren lokalen SpiderBasic-Buildpfad. Das Makefile zeigt auch die nötige Plattformkonfiguration für Linux/macOS, schreibt derzeit aber in die installierte SpiderBasic-Produktstruktur und muss für sichere Release-Builds entkoppelt werden. Der nächste risikoarme Schritt ist der Sprachkatalogvergleich und danach ein isoliertes Staging für die Windows-Ausgabe.
