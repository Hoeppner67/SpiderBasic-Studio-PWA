# Windows: PureBasic- und SpiderBasic-IDE getrennt bauen

Dieser Buildweg verwendet den vorhandenen Windows-IDE-Quellcode in `Source/PureBasicIDE`. Die IDE selbst wird immer als native Windows-Anwendung mit **PureBasic 6.50 x64** kompiliert. Für die SpiderBasic-Variante wird die bereits im Quellcode vorhandene Compile-Time-Konfiguration aktiviert.

Diese Anleitung beschreibt `PureBasicIDE/MakeWindows.cmd`. Sie ersetzt nicht den separaten, isolierten Build-/Patch-Ablauf in `BuildSpiderBasic.cmd` und ändert dessen bisherige x86-Abnahme nicht.

## Voraussetzungen

- PureBasic 6.50 x64 mit `Compilers\PBCompiler.exe`.
- SpiderBasic 4.10 Beta 1 mit `Compilers\sbcompiler.exe` (x86 ist zulässig).
- Beide Installationen vollständig und lokal vorhanden.
- Die SpiderBasic-Installation enthält den Compiler; Theme-Dateien werden aus den Repository-Quellressourcen lokal erzeugt.
- Das Repository ist auf Branch `develop`; die IDE-Quellen liegen unter `Source\PureBasicIDE`.

## PureBasic-IDE (bisheriger Standard)

Der bisherige Aufruf bleibt der Standard und baut weiterhin `PureBasic.exe`:

```bat
cd /d "C:\Pfad\zum\Repository\Source\PureBasicIDE"
MakeWindows.cmd "C:\PureBasic"
```

Ohne `PB_JAVASCRIPT=1` werden PureBasic-Logo, PureBasic-Versionstext und PureBasic-Zielverzeichnis verwendet.

## SpiderBasic-IDE

In einer Eingabeaufforderung die beiden Installationspfade setzen und den SpiderBasic-Modus aktivieren:

```bat
set "PUREBASIC_HOME=C:\PureBasic"
set "SPIDERBASIC_HOME=C:\SpiderBasic"
set "PB_JAVASCRIPT=1"

cd /d "C:\Pfad\zum\Repository\Source\PureBasicIDE"
MakeWindows.cmd "%PUREBASIC_HOME%"
```

Ergebnis:

```text
Source\PureBasicIDE\Build\x64\SpiderBasic.exe
```

Der native Compiler stammt weiterhin aus `PUREBASIC_HOME\Compilers\PBCompiler.exe`. Der SpiderBasic-Compiler wird vom Versionsressourcen-Generator nur zur Ermittlung der SpiderBasic-Version aufgerufen; er kompiliert nicht die native IDE und muss deshalb nicht selbst x64 sein. Die native IDE wird durch `PBCompiler.exe` als x64-Anwendung erzeugt.

## Was der SpiderBasic-Modus auswählt

| Bereich | SpiderBasic-Modus |
|---|---|
| Compile-Time-Konfiguration | `/CONSTANT SpiderBasic=1` |
| Native IDE-Kompilierung | PureBasic-Compiler aus `PUREBASIC_HOME` |
| Ziel | `Build\x64\SpiderBasic.exe` |
| Programm- und Dateibeschreibung | SpiderBasic |
| EXE- und Quellcode-Icon | `data\SpiderBasic\Logo.ico` |
| Versionsressource | `makeversion.pb` liest `SPIDERBASIC_HOME\Compilers\sbcompiler.exe /VERSION` |
| BuildInfo | weiterhin PureBasic 6.50 als nativer IDE-Compiler |
| Themes | `DefaultTheme.zip` und `SilkTheme.zip` lokal unter `Build\x64` |
| Build-Zwischenprodukte | architekturabhängig unter `Build\x64` |

Die Compileroption `/CONSTANT name=value` ist in der offiziellen PureBasic-CLI-Dokumentation beschrieben. Das Präfix `#` wird beim Namen des Parameters nicht angegeben; der Compiler stellt die Konstante `#SpiderBasic` bereit.

## Verhalten und Grenzen

- Der Standardmodus bleibt PureBasic; die SpiderBasic-Variante wird ausdrücklich über `PB_JAVASCRIPT=1` ausgewählt.
- Die bestehende SpiderBasic-Konfiguration in `CompilerFlags.pb`, die SpiderBasic-Ressourcen und die Auswahl im offiziellen Makefile werden genutzt; es werden keine parallelen Produktkonstanten erfunden.
- Beide Builds verwenden dasselbe architekturabhängige Zwischenverzeichnis. Daher nicht gleichzeitig aus derselben Arbeitskopie bauen.
- Der SpiderBasic-Modus benötigt eine vollständige SpiderBasic-4.10-Beta-1-Installation mit Compiler und SilkTheme-Datei. Die Build-Prüfung verlangt diese Compiler-Version ausdrücklich. `sbcompiler.exe` darf ein 32-Bit-Prozess sein; die x64-Anforderung gilt für den nativen PureBasic-Compiler und die erzeugte IDE. Bei fehlenden Pfaden/Dateien bricht das Skript vor dem Build ab.
- Der SpiderBasic-Build schreibt keine Dateien in die SpiderBasic-Installation. `SpiderBasic.exe`, `DefaultTheme.zip` und `SilkTheme.zip` bleiben lokal unter `Source\PureBasicIDE\Build\x64`. Die vorhandene PureBasic-IDE wird nicht überschrieben.
- Der Build und erste Laufzeitprüfungen wurden am 21.12.2026 auf einem Windows-System praktisch durchgeführt. Der bestätigte Umfang und die noch offenen Prüfungen sind im Abschnitt **Lokaler Abnahmestand** dokumentiert.

## Lokaler Abnahmestand (21.12.2026)

Die folgenden Ergebnisse wurden nach dem Build mit `MakeWindows.cmd` lokal bestätigt:

| Prüfung | Ergebnis | Umfang |
|---|---|---|
| Native SpiderBasic-IDE bauen | PASS | `Build\\x64\\SpiderBasic.exe` wurde erfolgreich erzeugt. |
| IDE starten | PASS | Die erzeugte native IDE ließ sich starten. |
| SpiderBasic-Compilerintegration | PASS | Der installierte SpiderBasic-Compiler wurde von der IDE erkannt. |
| SpiderBasic-Test | PASS | Der vom Nutzer durchgeführte Compiler-Test war erfolgreich. |
| Themewechsel | PASS | Der Wechsel zwischen den verfügbaren Themes funktionierte. |
| WebView-Vorschau und lokaler Webserver | PASS | Das Testprogramm wurde in der integrierten Vorschau unter `http://127.0.0.1:19080/SpiderBasic_Compilation0.html` angezeigt. |
| EXE-Versionsressourcen | PASS | Windows zeigt Dateibeschreibung, Dateiversion 4.10.0.0, Produktname SpiderBasic, Produktversion „SpiderBasic 4.10 beta 1 (Windows - x86)“, Copyright und Originaldateiname korrekt an. |
| PE-Architektur | PASS | Die erzeugte EXE wurde per PE-Header geprüft; Machine-Wert `0x8664` bestätigt AMD64/x64. |
| PureBasic-Standardbuild | PASS | Der Build ohne `PB_JAVASCRIPT=1` erzeugte erfolgreich `C:\\Users\\Thors\\AppData\\Local\\Programs\\PureBasic\\PureBasic.exe`. |
| Portable-Testinstallation | PASS | Die durch `BuildSpiderBasic.cmd` erzeugte isolierte SpiderBasic-Testinstallation startete mit `/PORTABLE`; Compilererkennung und Testkompilierung funktionierten. Der Nutzer bestätigte die Funktionsfähigkeit der Testumgebung. |
| Desktop-Portable-Distribution ohne Android | PASS | Eine separate Kopie ohne `Android`, Deinstallationsdateien und zuvor vorhandene Benutzereinstellungen startete nach einem Windows-Neustart mit `/PORTABLE`; WebApp-Kompilierung und WebView funktionierten. Der erste Startversuch scheiterte am bereits belegten lokalen Port `127.0.0.1:19080`; nach Neustart war der Webserver verfügbar. |

Noch nicht durch diese Ergebnisse abgedeckt sind:




Der Status **PASS** gilt nur für die jeweils ausdrücklich bestätigte Prüfung. Die offenen Punkte bleiben bis zu ihrer praktischen Prüfung offen.

## Minimale Abnahme

1. PureBasic-Modus bauen und bestätigen, dass weiterhin `PureBasic.exe` im PureBasic-Ziel entsteht.
2. SpiderBasic-Modus bauen und bestätigen, dass `SpiderBasic.exe` sowie beide Theme-Dateien unter `Source\\PureBasicIDE\\Build\\x64` entstehen.
3. Dateieigenschaften der SpiderBasic-EXE prüfen: **PASS am 21.12.2026**. Produktname, Produktversion, Dateibeschreibung, Dateiversion, Copyright und Originaldateiname werden korrekt angezeigt.
4. SpiderBasic-IDE starten; About-Dialog und SpiderBasic-Projekt-/Dateierweiterungen kontrollieren.
5. Ein kleines `.sb`-Projekt kompilieren und die lokale WebView-Vorschau einschließlich des integrierten lokalen Webservers testen.

Keine dieser Laufzeitprüfungen gilt allein aufgrund erfolgreicher statischer Quelltextprüfung als bestanden.
