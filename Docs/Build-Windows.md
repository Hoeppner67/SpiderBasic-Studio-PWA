# Windows-Build – unveränderte SpiderBasic-IDE

**Status: statisch hergeleitete Anleitung, nicht praktisch ausgeführt.** Ausschließlich mit getrennten lokalen Kopien arbeiten. Keine Administratorrechte oder Änderungen an der Originalinstallation voraussetzen.

## 1. Vorbereitung

- Windows mit einer funktionsfähigen, lizenzierten PureBasic-Installation (native IDE wird durch **pbcompiler.exe** gebaut). Exakte kompatible PureBasic-Version ist aus dem Snapshot nicht eindeutig ableitbar. Version und Architektur erfassen. WindowsMisc.pb:84–99 nennt x86 für die SpiderBasic-IDE in einer speziellen internen Debug-Konfiguration; daher ist x86 als erster Prüfversuch sinnvoll, aber kein allgemeiner Release-Zwang nachgewiesen. DLL-Architektur beachten.
- Funktionsfähige SpiderBasic-4.00-Installation, einschließlich originaler Compiler- und Runtime-Ressourcen, Browser und vorhandener IDE-Ressourcen. Beide Installationen vollständig in getrennte Arbeitsordner kopieren.
- Git for Windows (von makebuildinfo/makeversion für Revisionsinformationen verwendet), GNU Make und Windows-kompatible Tools `pwd`, `cp`, `rm`, `mkdir` und `touch`, `zip` verfügbar machen. Upstream BUILD.md verweist auf GnuWin bzw. UnixTools-4-Win. Nicht ungeprüfte Programme herunterladen; vorhandene Tools bevorzugen. Kein Android SDK, Xcode oder Cordova für diesen WebApp-Test installieren.
- Quellarchiv `purebasic-devel.zip` aus der bereitgestellten Datei in einem eigenen Arbeitsordner entpacken; Hash laut [Phasenbericht](Phase-0.1.0.md) vergleichen, z. B. PowerShell `Get-FileHash -Algorithm SHA256 <Pfad>`.
- Originale IDE schließen, vor dem Build Hash der Original-EXE(s) erfassen. Für die isolierte Windows-Prüfung ein separates Benutzerprofil oder eine VM bevorzugen, da weitere Einstellungen selbst mit /PORTABLE nicht vollständig ausgeschlossen sind.

Beispielpfade (anpassen, keine Leerzeichen; die Verzeichnisse müssen tatsächlich getrennte Kopien sein):

```text
C:\SBStudio\PB-test
C:\SBStudio\SB400-test
C:\SBStudio\purebasic-devel
C:\SBStudio\Smoke
```

## 2. Warum nicht MakeWindows.cmd?

`PureBasicIDE/MakeWindows.cmd` baut ausdrücklich PureBasic.exe mit PureBasic-Icon und ohne `SpiderBasic=1`. Für den unveränderten SpiderBasic-Build die Makefile-Route nutzen.

`BuildEnv.cmd` setzt bei Übergabe einer SpiderBasic-Installation zwar PB_JAVASCRIPT=1, setzt aber PUREBASIC_HOME auf den übergebenen Pfad und bestimmt in diesem Zweig PB_PROCESSOR nicht. Das Makefile verlangt gleichzeitig PUREBASIC_HOME für den nativen Compiler und SPIDERBASIC_HOME für das Ziel. Deshalb zunächst BuildEnv für die PureBasic-Testkopie ausführen und die SB-Variablen anschließend explizit setzen. Das verändert keine Upstream-Datei.

## 3. Build-Umgebung in cmd.exe

Die folgenden Befehle sind ein **zu prüfender** Ablauf, kein erfolgreich getestetes Skript. Jeden Schritt einzeln ausführen und bei Fehlern stoppen. Keine Pfade auf die produktiven Installationen setzen.

```bat
cd /d C:\SBStudio\purebasic-devel
set PB_BATCH=1
call BuildEnv.cmd C:\SBStudio\PB-test
set PB_JAVASCRIPT=1
set SPIDERBASIC_HOME=C:\SBStudio\SB400-test

echo %PUREBASIC_HOME%
echo %SPIDERBASIC_HOME%
echo %PB_PROCESSOR%
echo %PB_WINDOWS%
echo %PB_JAVASCRIPT%
where pbcompiler
where make
where pwd
where cp
where rm
where mkdir.exe
where touch
where zip
where git

"%PUREBASIC_HOME%\Compilers\pbcompiler.exe" /VERSION
"%SPIDERBASIC_HOME%\Compilers\sbcompiler.exe" /VERSION
```

PB_PROCESSOR muss mit der Architektur des nativen PB-Compilers übereinstimmen (z. B. X86). PB_WINDOWS=1 und PB_JAVASCRIPT=1. Prüfe insbesondere, dass pbcompiler aus PB-test verwendet wird; keine Leerzeichen in den Build-Pfaden. SB-Version anhand tatsächlicher Ausgabe prüfen (nicht nur anhand Exit-Code; /VERSION kann bei SB 4.00 trotz gültiger Ausgabe nicht null sein). Der konkrete PureBasic-Minimalstand bleibt offen.

## 4. Build

```bat
cd /d C:\SBStudio\purebasic-devel\PureBasicIDE
make -n ide
```

Vor Ausführung kontrollieren: Ziel muss **C:/SBStudio/SB400-test/SpiderBasic.exe** sein (Schreibweise kann variieren), verwendeter Compiler aus PB-test, Compiler-Konstante `/CONSTANT SpiderBasic=1`, SB-Icon, keine Befehle gegen Produktivpfade. Das Makefile erzeugt Build/<Architektur>/BuildInfo.pb, VersionInfo.rc und Themes; kopiert außerdem ColorTable.xml, Themes und Farbschemata in die Zielkopie. Fehlende Ziel-Unterordner ausschließlich in SB400-test anlegen.

```bat
make ide
```

Exit-Code, vollständige Fehlerausgabe, neue EXE (Zeitstempel/Hash) und Build-Architektur sichern. Bei erster Kompilierabweichung Ursache dokumentieren. Keine Quellcodekorrektur in dieser Phase ohne Freigabe.

Sollte makeversion die Versionsausgabe nicht verstehen, die Ausgabe der Originalcompiler festhalten; es erwartet unter anderem den Textmarker " - (c)" (tools/makeversion.pb:158–162). Bei einem Problem mit DLLs, WebView oder Compilerstandby keine produktiven Ressourcen austauschen.

Hinweis: Der Snapshot enthält keine verifizierbare Upstream-Commit-ID. Bei einem entpackten ZIP können die Git-Revisionsinformationen leer sein; die Archiv-SHA-256 ist dann die dokumentierte Identität. Keinen Upstream-Commit vortäuschen.

## 5. Start und Smoke-Test

Nur falls der Build erfolgreich war:

```bat
cd /d C:\SBStudio\SB400-test
SpiderBasic.exe /PORTABLE
```

Der Schalter ist in Commandline.pb:435–443 vorhanden und aktiviert lokale Einstellungen sowie das Unterlassen der Dateiendungsregistrierung. Prüfe die Pfade in der IDE und dass keine bestehende SpiderBasic-Instanz übernommen wird. Andere Seiteneffekte sind nicht praktisch ausgeschlossen. Teste zunächst auf Englisch, ohne Update- oder Mobile-Setup zu starten.

Lege in C:\SBStudio\Smoke eine Datei Smoke.sb an:

```spiderbasic
EnableExplicit
OpenWindow(0, 0, 0, 400, 180, "Studio Smoke")
TextGadget(0, 20, 20, 350, 30, "SpiderBasic 4.00 – Smoke-Test")
Debug "Studio Smoke OK"
```

1. Öffnen und als .sb speichern; Syntaxprüfung durchführen.
2. Kompilieren/ausführen im Browser; sichtbaren Text und Debug-Ausgabe prüfen.
3. Über den vorhandenen Erstellungsdialog die WebApp in einem separaten Testordner exportieren und im Browser prüfen (gegebenenfalls lokaler Testserver).
4. Gezielt einen Syntaxfehler einfügen, Diagnose und Zeilensprung prüfen, danach korrigieren.
5. Im Sprachdialog nach Deutsch suchen. Vorhandene Installationskataloge anhand LanguageInfo/Application prüfen; den ZIP-Katalog nicht ungeprüft über bestehende Dateien kopieren. Englischen Fallback dokumentieren.
6. IDE schließen und neu starten; lokale Einstellungen prüfen. Hash der Original-EXE(s) muss unverändert sein. Testkopie darf geändert sein.

Ergebnisse in [Phase-0.1.0.md](Phase-0.1.0.md) notieren. Ohne echten Windows-Build und Browserprüfung bleibt die Phase PARTIAL. Die Sprachkorrektur und alle neuen Funktionen gehören in spätere Phasen.
