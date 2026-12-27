<<<<<<< Updated upstream
# Windows-Build – SpiderBasic-IDE mit minimalem RunOnce-Kompatibilitätspatch

**Phase 0.1.0 / PARTIAL – ausschließlich x86 (32 Bit). Der frühere x64-Build ist als Baseline verworfen; x86-Compiler-Ausgaben liegen vor, der korrigierte x86-Build ist noch nicht praktisch abgenommen.**

## 1. Voraussetzungen

- Windows, vorhandene vollständige Installationen von **PureBasic 6.50 x86 (32 Bit)** und **SpiderBasic 4.00 x86 (32 Bit)**. Beide Versionsausgaben sind vom Anwender bestätigt. Die IDE muss ausschließlich als x86 kompiliert werden; x64-Compiler sind nicht zulässig. Die Laufzeitkompatibilität von IDE, DLLs und Browser-Komponenten ist noch praktisch zu prüfen.
- `cmd.exe`, Windows PowerShell 5.1 und Robocopy (Windows-Bordmittel). Git for Windows ist für die Revisionsabfrage des originalen Hilfsprogramms hilfreich, aber keine Git-Historie des ZIP-Archivs wird vorausgesetzt.
- Entpacktes, unverändertes `purebasic-devel.zip` mit SHA-256 `70430aa7bc59b6429799af022ea44a15f0160bfafb6a7a857869e600dd5d86d8`. In PowerShell prüfbar mit `Get-FileHash -Algorithm SHA256`. Alternativ eine lokale Quellkopie mit den exakt dokumentierten RunOnce-Korrekturen aus dem früheren Commit `b9fc15d`.
=======
# Windows-Build – unveränderte SpiderBasic-IDE

**Phase 0.1.0 / PARTIAL – Skript statisch geprüft; Windows-Ausführung noch offen.**

## 1. Voraussetzungen

- Windows, vorhandene vollständige Installationen von **PureBasic 6.50 x64** (vom Projektinhaber angegeben) und **SpiderBasic 4.00**. Exakte Kompatibilität der x64-IDE und ihrer DLLs/Browser-Komponenten noch nicht nachgewiesen.
- `cmd.exe`, Windows PowerShell 5.1 und Robocopy (Windows-Bordmittel). Git for Windows ist für die Revisionsabfrage des originalen Hilfsprogramms hilfreich, aber keine Git-Historie des ZIP-Archivs wird vorausgesetzt.
- Entpacktes, unverändertes `purebasic-devel.zip` mit SHA-256 `70430aa7bc59b6429799af022ea44a15f0160bfafb6a7a857869e600dd5d86d8`. In PowerShell prüfbar mit `Get-FileHash -Algorithm SHA256`.
>>>>>>> Stashed changes
- Genügend freier Speicher für eine zusätzliche vollständige Quellcode-, PureBasic- und SpiderBasic-Kopie pro Build.
- Normale lokale, disjunkte Verzeichnisse auf direkten Laufwerkspfaden (keine UNC-/Netzlaufwerke, SUBST-Laufwerke, 8.3-Alias-Pfade oder Reparse Points, einschließlich Junctions/Symlinks). Bestehender Ausgabe-Elternordner, neuer noch nicht existierender Ausgabeordner. Pfade mit Leerzeichen immer in Anführungszeichen. Exotische CMD-Sonderzeichen, Nicht-ASCII-Pfade und sehr lange Pfade sind nicht praktisch geprüft.
- Keine Administratorrechte erforderlich. Originale IDEs vor Teststart schließen. Keine Produktivprojekte öffnen. Für stärkste Isolation separates Windows-Benutzerprofil/VM.

GNU Make, Unix-Tools, ZIP-Programm, Java SDK, Cordova, Android- oder iOS-Tools sind für diesen vorgesehenen WebApp-Build nicht notwendig.

## 2. Aufbau der lokalen Verzeichnisse

Beispiel (an eigene Verzeichnisse anpassen):

```text
C:\SBStudio\
  SpiderBasic-Studio-PWA\      Git-Arbeitskopie (develop)
    BuildSpiderBasic.cmd
    Docs\
  Source\purebasic-devel\     unverändertes entpacktes Quellarchiv
  PureBasic-Test\             vorhandene vollständige PB-Installation/Testkopie
  SpiderBasic-Test\           vorhandene vollständige SB-Installation/Testkopie
  SmokeTest\                   separate Beispieldateien
```

<<<<<<< Updated upstream
Die drei Eingabepfade werden nur als Kopierquellen genutzt. Der aktuelle GitHub-Arbeitsstand enthält nur das Build-Skript und die Dokumentation; das Archiv lokal unter `Source/purebasic-devel/` entpacken (oder vorhandene lokale Quellkopie verwenden). Der Build läuft bewusst in einer zusätzlichen frischen Arbeitskopie. Auch bereits angelegte Testinstallationen können daher unverändert bleiben. Wenn du stattdessen die Originalinstallationen als Eingabepfade angibst, kopiert das Skript diese und startet ausschließlich die kopierten Compiler. Bei bereits geöffneten IDEs können gesperrte Dateien die Kopie verhindern; dann abbrechen und die IDEs schließen.
=======
Die drei Eingabepfade werden nur als Kopierquellen genutzt. Der Build läuft bewusst in einer zusätzlichen frischen Arbeitskopie. Auch bereits angelegte Testinstallationen können daher unverändert bleiben. Wenn du stattdessen die Originalinstallationen als Eingabepfade angibst, kopiert das Skript diese und startet ausschließlich die kopierten Compiler. Bei bereits geöffneten IDEs können gesperrte Dateien die Kopie verhindern; dann abbrechen und die IDEs schließen.
>>>>>>> Stashed changes

## 3. Skript starten

Repository lokal auf `develop` aktualisieren (keine Änderungen an main). In der Windows-Eingabeaufforderung:

```bat
cd /d "C:\SBStudio\SpiderBasic-Studio-PWA"
git switch develop
git pull --ff-only
```

Das Skript akzeptiert exakt vier Positionsargumente: Quellcode-Wurzel, PureBasic-Wurzel, SpiderBasic-Wurzel, **neuer** Ausgabeordner. Beispiel mit einem Leerzeichen im Ausgabepfad:

```bat
BuildSpiderBasic.cmd "C:\SBStudio\Source\purebasic-devel" "C:\SBStudio\PureBasic-Test" "C:\SBStudio\SpiderBasic-Test" "C:\SBStudio\Build 001"
```

<<<<<<< Updated upstream
Aktueller lokaler Projektpfad (PowerShell; ohne personenbezogenen Benutzernamen im Repository):

```powershell
Set-Location "$env:USERPROFILE\Documents\Entwicklung\PureBasic\SpiderBasic Studio PWA"
git switch develop
git pull --ff-only
.\BuildSpiderBasic.cmd ".\Source\purebasic-devel" "$env:LOCALAPPDATA\Programs\PureBasic" "C:\Program Files (x86)\SpiderBasic" ".\Build 002"
```

Alternativ als ersten Parameter `.\purebasic-devel` verwenden, falls der Quellcode dort lokal vorhanden ist. Der zweite Parameter muss auf die tatsächlich installierte x86-Ausgabe von PureBasic zeigen; wenn x86 und x64 parallel installiert sind, den x86-Pfad ausdrücklich wählen. Build 002 muss neu sein; andernfalls eine freie Nummer wählen. Build-Ordner enthalten lokale Compiler-/Runtime-Kopien und dürfen nicht eingecheckt oder veröffentlicht werden. Wenn die Dateien woanders liegen, nur die Pfade anpassen. Der vierte Pfad darf nicht existieren, sein Elternordner muss bereits vorhanden sein. Das Skript startet keine IDE automatisch. Nach einem Fehler den ausgegebenen Schritt und die Konsolenausgabe sichern; zum Wiederholen einen neuen Build-Ordner verwenden (z. B. Build 002). Keine automatische Bereinigung oder Überschreibung alter Builds.
=======
Wenn die Dateien woanders liegen, nur die Pfade anpassen. Der vierte Pfad darf nicht existieren, sein Elternordner muss bereits vorhanden sein. Das Skript startet keine IDE automatisch. Nach einem Fehler den ausgegebenen Schritt und die Konsolenausgabe sichern; zum Wiederholen einen neuen Build-Ordner verwenden (z. B. Build 002). Keine automatische Bereinigung oder Überschreibung alter Builds.
>>>>>>> Stashed changes

## 4. Was das Skript macht

| Schritt | Grundlage / Ergebnis |
|---|---|
| Pfadprüfung | Literalpfade, getrennte Eingabe-/Ausgabeordner, bestehendes Ziel und Reparse Points ablehnen. Robocopy ohne Spiegelung oder Löschung. |
| Kopien | Jeweils frische Source-, PB- und SB-Kopie; Build/.git im Quellcode werden nicht übernommen. Übliche lokale SB-IDE-Statusdateien werden ausgelassen. |
<<<<<<< Updated upstream
| RunOnce-Patch | Nur in der frisch kopierten Source: prüft den SHA-256 des LF-normalisierten Prozedurblocks; ergänzt fehlende lokale Deklarationen und bereinigt zwei Typzusätze im Originalzustand. Bereits exakt korrigierte Prozedur bleibt unverändert; abweichender Kontext führt zum Abbruch. |
| Umgebung | PUREBASIC_HOME, SPIDERBASIC_HOME, PB_JAVASCRIPT=1, PB_WINDOWS=1, PB_PROCESSOR=X86, PB_SUBSYSTEM=purelibraries/. Keine globale Änderung von PATH. |
| Versionsprüfung | Tatsächliche /VERSION-Ausgaben der **kopierten** Compiler; PB 6.50 (auch 6.5) x86, SB 4.00 Windows x86; x64 wird abgelehnt. SB /VERSION kann trotz gültiger Ausgabe nicht null sein; geparster Text ist entscheidend. Wortlautabweichungen/Beta-Versionen führen bewusst zum Abbruch. |
| Themes | Originales tools/maketheme.pb kompilieren und DefaultTheme.zip (in die IDE eingebettet) sowie SilkTheme.zip erzeugen. |
| BuildInfo | Originales tools/makebuildinfo.pb kompilieren und Build/x86/BuildInfo.pb erstellen. |
| Versionsressource | Originales tools/makeversion.pb kompilieren; PB_JAVASCRIPT=1 und SPIDERBASIC_HOME wählen den SB-Compiler. Erzeugt Build/x86/VersionInfo.rc mit SB-Icon und SB-Versionsinformation. |
| Native Kompilierung | Originales PureBasic.pb mit PB-Compiler und Makefile-Flags einschließlich /CONSTANT SpiderBasic=1, /RESOURCE, SB-Icon und /OPTIMIZER. |
| Dateiprüfung | Tool-Exitcodes, erzeugte Dateien, BuildInfo-Schlüssel, nichtleere ZIPs, RC-Produktname und numerische Produkt-/Dateiversion, x86-PE-Header (I386 `0x014c`, PE32 `0x010b`), feste numerische EXE-Produkt-/Dateiversion 4.0.0.0, optionale widerspruchsfreie Textfelder und binärer Vergleich nach Kopie. |
=======
| Umgebung | PUREBASIC_HOME, SPIDERBASIC_HOME, PB_JAVASCRIPT=1, PB_WINDOWS=1, PB_PROCESSOR=X64, PB_SUBSYSTEM=purelibraries/. Keine globale Änderung von PATH. |
| Versionsprüfung | Tatsächliche /VERSION-Ausgaben der **kopierten** Compiler; PB 6.50 (auch 6.5) x64, SB 4.00 Windows. SB /VERSION kann trotz gültiger Ausgabe nicht null sein; geparster Text ist entscheidend. Wortlautabweichungen/Beta-Versionen führen bewusst zum Abbruch. |
| Themes | Originales tools/maketheme.pb kompilieren und DefaultTheme.zip (in die IDE eingebettet) sowie SilkTheme.zip erzeugen. |
| BuildInfo | Originales tools/makebuildinfo.pb kompilieren und Build/x64/BuildInfo.pb erstellen. |
| Versionsressource | Originales tools/makeversion.pb kompilieren; PB_JAVASCRIPT=1 und SPIDERBASIC_HOME wählen den SB-Compiler. Erzeugt Build/x64/VersionInfo.rc mit SB-Icon und SB-Versionsinformation. |
| Native Kompilierung | Originales PureBasic.pb mit PB-Compiler und Makefile-Flags einschließlich /CONSTANT SpiderBasic=1, /RESOURCE, SB-Icon und /OPTIMIZER. |
| Dateiprüfung | Tool-Exitcodes, erzeugte Dateien, BuildInfo-Schlüssel, nichtleere ZIPs, RC-Produktversion, x64-PE-Header, EXE-Produktressource und binärer Vergleich nach Kopie. |
>>>>>>> Stashed changes
| Bereitstellung | Übernahme von ColorTable.xml, SilkTheme.zip, DefaultColorSchemes und der neuen EXE ausschließlich in die frische SB-Testkopie. Bestehende SB-EXE dieser Kopie als SpiderBasic-original.exe im Build-Ordner gesichert. |

### Hintergrund der Anpassungen

- `PureBasicIDE/MakeWindows.cmd`: erzeugt Hilfsprogramme und Ressourcen, baut aber **PureBasic.exe** mit PureBasic-Icon ohne SpiderBasic-Konstante und unterstützt Pfade nicht durchgängig mit Anführungszeichen.
<<<<<<< Updated upstream
- `PureBasicIDE/Makefile`: offizieller SB-Build verwendet PB_JAVASCRIPT=1, SB-Icon, zwei unterschiedliche Installationspfade, den architekturabhängigen Build-Ordner (`Build/x86` bei PB_PROCESSOR=X86) und die oben genannten Ressourcen. Das Skript übernimmt diese Release-Build-Schritte ohne GNU Make.
- `PureBasicIDE/CompilerFlags.pb:29–34`: wählt `Build/x86/` bei x86-Kompilierung. `WindowsMisc.pb:84–103` enthält im internen Debug-Konfigurationszweig ausdrücklich die Meldung `Use PureBasic x86 to compile the SpiderBasic IDE on Windows`. Für dieses Projekt ist x86 auch für Release-Builds verbindlich.
=======
- `PureBasicIDE/Makefile`: offizieller SB-Build verwendet PB_JAVASCRIPT=1, SB-Icon, zwei unterschiedliche Installationspfade, Build/x64 und die oben genannten Ressourcen. Das Skript übernimmt diese Release-Build-Schritte ohne GNU Make.
>>>>>>> Stashed changes
- `BuildEnv.cmd`: bei SB-Eingabe setzt der vorhandene Zweig PB_JAVASCRIPT, bestimmt aber PB_PROCESSOR nicht und setzt PUREBASIC_HOME auf den SB-Pfad; daher werden die Variablen direkt gesetzt.
- `PureBasicIDE/tools/makebuildinfo.pb`: erwartet die native PureBasic-Version über --version. Ohne echte Git-Metadaten dürfen Branch/Revision leer sein; die Archiv-SHA-256 ist unsere Baseline. GIT_CEILING_DIRECTORIES verhindert die irrtümliche Zuordnung einer übergeordneten Git-Arbeitskopie. Der Helper schreibt auch den lokalen Benutzernamen in die BuildInfo; keine solchen Artefakte ungeprüft veröffentlichen.
- `PureBasicIDE/tools/makeversion.pb`: erwartet die originale /VERSION-Ausgabe mit dem Marker " - (c)" und nutzt die numerische Revision 0 für die RC-Datei. Sollte der Parser scheitern, genaue Ausgabe sichern, nicht VersionInfo fälschen.
- `PureBasicIDE/tools/maketheme.pb`: native ZIP-Erstellung flacher Theme-Verzeichnisse als Ersatz für das Unix-ZIP-Tool.

<<<<<<< Updated upstream
## RunOnce-Kompatibilitätspatch

`PureBasicIDE/WindowsMisc.pb`, Prozedur `RunOnce_Startup`: die originale Prozedur benötigt unter EnableExplicit die Deklaration `Protected InstallationID.i, Done.i, GiveUp.q, NoAnswer.q`. Die Typsuffixe an den beiden Zuweisungen `GiveUp.q = ...` und `NoAnswer.q = ...` werden nach der lokalen q-Deklaration entfernt. Die vier Deklarationen und zwei Zuweisungen entsprechen dem bereits vom Anwender eingecheckten Stand b9fc15d. Das Skript berechnet den SHA-256 der Prozedur mit LF-Zeilenenden:

- Original: `e64876790ffac6798b940e701cd34bb0545b2555dfa6de18dc49d1c8f1614cce`
- Korrigiert: `c052ba2238956f310e752e0e3d51d9fc9435ccbc58e10b24b76fc73c64a837b7`

Nur der bekannte Originalzustand wird in der Build-Kopie angepasst; der bekannte korrigierte Zustand wird unverändert akzeptiert. Andere/teilweise korrigierte Varianten werden abgelehnt. BOM, sonstige Bytes und vorhandener einheitlicher LF-/CRLF-Stil bleiben erhalten. Die Quelldateien außerhalb des neu angelegten Build-Ordners werden nicht geschrieben.

## Versionsprüfung

Laut den Windows-Ausgaben des Anwenders sind ProductName, ProductVersion, FileVersion und OriginalFilename sowohl in der Original- als auch in der neu kompilierten EXE leer, die numerischen Haupt-/Nebenversionen lauten jeweils 4/0. VersionInfo.rc enthält ProductName SpiderBasic und numerische Produkt-/Dateiversion 4,00,0,0. Die Ursache der fehlenden Textwerte ist nicht abschließend geklärt. Fehlende Textwerte sind daher Warnungen. Vorhandene widersprüchliche Textwerte werden abgelehnt; falls ein Versionsstring eine Architektur nennt, muss sie x86 sein. Die tatsächliche IDE-Architektur wird separat anhand der PE-Machine `0x014c` (I386) und des PE32-Magic `0x010b` verbindlich geprüft. Beide numerischen Versionen (alle vier Komponenten) und die RC-Angaben bleiben zwingend. Der Generator makeversion bleibt unverändert.

Keine Übersetzungs-, PWA-, Git- oder KI-Erweiterungen.
=======
**Keine Änderungen an ursprünglichen IDE-Quelldateien** – nur generierte Build-Dateien in der frischen Source-Kopie. Keine Übersetzungs-, PWA-, Git- oder KI-Erweiterungen.
>>>>>>> Stashed changes

### Ausgabe nach erfolgreichem Build

```text
C:\SBStudio\Build 001\
  PureBasic-Test\
<<<<<<< Updated upstream
  Source\PureBasicIDE\Build\x86\
=======
  Source\PureBasicIDE\Build\x64\
>>>>>>> Stashed changes
    PureBasic-version.txt
    SpiderBasic-version.txt
    BuildInfo.pb
    VersionInfo.rc
    DefaultTheme.zip
    SilkTheme.zip
    SpiderBasic-original.exe
    SpiderBasic.exe
  SpiderBasic-Test\SpiderBasic.exe
```

Ein Rückgabecode 0 und die Meldung BUILD OK bestätigen nur Build-/Dateiprüfungen im tatsächlichen Windows-Lauf, nicht die Laufzeitkompatibilität. Bei BUILD FAILED die Testkopie nicht starten.

## 5. Praktische Abnahme

<<<<<<< Updated upstream
Der Anwender hat beim früheren x64-Build die Ressourcen-Erzeugung, Kompilierung, PE-/numerische Versionsprüfung und nach Anpassung der Textprüfungen auch die erfolgreiche Bereitstellung bestätigt. Beim App-Start scheiterte Mongoose auf 127.0.0.1:19080; die Ursache ist nicht bestätigt. Der nächste Lauf mit PB 6.50 x86 und SB 4.00 x86 wurde vom alten x64-Versionsfilter abgebrochen. Die Umstellung auf x86 ist statisch geprüft; Kompilierung, Bereitstellung und Laufzeit mit x86 sind noch offen. Die Git-Meldung 'not a git repository' bei Revisionsabfragen im kopierten ZIP-Quellcode ist erwartbar und war nicht der Abbruchgrund.

Gezielte Minimalprüfung:

1. Vor dem Build Hash der Original-EXE(s) erfassen. Einmal mit neuem Build-Ordner mit Leerzeichen ausführen. Beim versehentlich bestehenden Ziel muss das Skript vor dem Kopieren ablehnen. Bei falscher Compiler-Version oder x64-Compiler muss es vor der Kompilierung stoppen.
=======
In der aktuellen Linux-Analyseumgebung war weder Windows cmd.exe/PowerShell noch der native PureBasic-/SpiderBasic-Compiler verfügbar. Das Skript ist noch nicht praktisch verifiziert; insbesondere die Behandlung von Leerzeichen durch die unveränderten Upstream-Hilfsprogramme, die Versionserkennung und x64-DLL-Kompatibilität bleiben zu testen.

Gezielte Minimalprüfung:

1. Vor dem Build Hash der Original-EXE(s) erfassen. Einmal mit neuem Build-Ordner mit Leerzeichen ausführen. Beim versehentlich bestehenden Ziel muss das Skript vor dem Kopieren ablehnen. Bei falscher Compiler-Version muss es vor der Kompilierung stoppen.
>>>>>>> Stashed changes
2. Nach BUILD OK Hash der Original-EXE(s) vergleichen (unverändert). Build-Ausgabe und Versionstexte sichern. Keine produktiven Einstellungen oder Registry-Zuordnungen aus Testinstallation anlegen.
3. Nur danach die neu erzeugte IDE manuell starten:

```bat
cd /d "C:\SBStudio\Build 001\SpiderBasic-Test"
SpiderBasic.exe /PORTABLE
```

Der Schalter ist in Commandline.pb:435–443 vorgesehen und nutzt lokale Einstellungen sowie keine Dateiendungsregistrierung. /PORTABLE ist keine vollständige Sandbox: überprüfe die IDE-Pfade und schließe die Originalinstanz vorab. Der Build-Launcher startet nichts selbst.

Anschließend zunächst auf Englisch in einem separaten SmokeTest-Ordner eine Datei Smoke.sb anlegen:

```spiderbasic
EnableExplicit
OpenWindow(0, 0, 0, 400, 180, "Studio Smoke")
TextGadget(0, 20, 20, 350, 30, "SpiderBasic 4.00 - Smoke-Test")
Debug "Studio Smoke OK"
```

- Öffnen, speichern und Syntaxprüfung ausführen.
<<<<<<< Updated upstream
- Kompilieren/ausführen im WebView und im externen Browser; gültige lokale HTTP-Adresse, sichtbaren Text und Debug-Ausgabe prüfen. Falls Mongoose erneut nicht startet, Port und Serverprozess gezielt untersuchen; x86 allein ist kein Nachweis der Behebung.
=======
- Kompilieren/ausführen im Browser; sichtbaren Text und Debug-Ausgabe prüfen.
>>>>>>> Stashed changes
- WebApp in eigenen Testordner exportieren und im Browser prüfen.
- Einen Syntaxfehler einfügen, Diagnose/Zeilensprung prüfen und korrigieren.
- Deutsch im Sprachdialog prüfen, vorhandene Kataloge nicht ungeprüft ersetzen. Siehe Phasenbericht.
- IDE schließen, neu starten, lokale Einstellungen prüfen.

Ergebnisse in [Phase-0.1.0.md](Phase-0.1.0.md) erfassen. Bis zum echten Build und Smoke-Test bleibt der Gesamtstatus PARTIAL.
