# Phase 0.1.0 – Statische Analyse und Abnahme

Stand: 19.12.2026. **Gesamtstatus: PARTIAL.**

## Baseline

- Datei: purebasic-devel.zip, 31.081.824 Bytes.
- SHA-256: `70430aa7bc59b6429799af022ea44a15f0160bfafb6a7a857869e600dd5d86d8`.
- 3.857 ZIP-Einträge, davon 3.721 Dateien; ZIP-CRC-Prüfung ohne Fehler.
- Quellcode-Wurzel: purebasic-devel/. README.md verweist auf https://github.com/fantaisie-software/purebasic. Exakter Commit/Tag im Snapshot nicht nachgewiesen.
- README.md nennt GPLv3 und Fantaisie Software License; Lizenzdateien im Archiv vorhanden. Vor Import öffentlicher Quellcodebestand und Lizenz-/Urheberhinweise abgleichen. Keine Compiler-/Runtime-Binärdateien aus Installationen übernehmen.
<<<<<<< Updated upstream
- Das bereitgestellte Originalarchiv blieb unverändert. Der Anwender hatte Quellcode nach develop importiert (purebasic-devel/) und RunOnce-Korrekturen eingecheckt (b9fc15d). Der aktuelle develop-Stand enthält nur Skript und Dokumentation; lokale Archivkopie verwenden. Keine Quellcodeänderung durch die x86-Umstellung.
=======
- Das Archiv blieb unverändert. Kein Quellcode-Import in das öffentliche Repository bis zur gesonderten Baseline-Übernahme; diese Phase enthält Dokumentation und ein externes Build-Skript, keinen IDE-Source-Import.
>>>>>>> Stashed changes

## Windows-Build: statische Befunde

| Datei | Befund |
|---|---|
| BUILD.md | Native PureBasic-Installation und getrennte, beschreibbare Kopie vorausgesetzt. Build überschreibt die Ziel-IDE. |
| BuildEnv.cmd | PB_JAVASCRIPT=1 im SB-Zweig, PB_PROCESSOR dort nicht erkannt; PUREBASIC_HOME wird auf den Parameter gesetzt. |
| PureBasicIDE/Makefile | PB_JAVASCRIPT=1 wählt SPIDERBASIC_HOME/SpiderBasic.exe, SB-Icon und /CONSTANT SpiderBasic=1. Native Kompilierung nutzt PUREBASIC_HOME. PB_PROCESSOR erforderlich. |
| PureBasicIDE/MakeWindows.cmd | PureBasic.exe und PureBasic-Icon fest verdrahtet; keine SB-Variante. |
<<<<<<< Updated upstream
| PureBasicIDE/CompilerFlags.pb:27–69 | Plattform-Buildordner `Build/x86/` für x86, #SpiderBasic, Dateiendungen und #CatalogFileIDE = "SB_IDE". |
| PureBasicIDE/WindowsMisc.pb:84–103 | Interner Debug-Konfigurationszweig fordert ausdrücklich `Use PureBasic x86 to compile the SpiderBasic IDE on Windows`. Projektvorgabe: ausschließlich x86, auch für Release-Builds. |
=======
| PureBasicIDE/CompilerFlags.pb:27–69 | Plattform-Buildordner, #SpiderBasic, Dateiendungen und #CatalogFileIDE = "SB_IDE". |
| PureBasicIDE/WindowsMisc.pb:84–103 | Interner Debug-Konfigurationszweig fordert für SB x86 statt x64; allgemeine Release-Kompatibilität/Architektur noch offen. |
>>>>>>> Stashed changes
| PureBasicIDE/tools/makeversion.pb:123–162 | Wählt sbcompiler.exe bei PB_JAVASCRIPT=1; erwartet spezifisches Versionsausgabeformat. |
| PureBasicIDE/tools/makebuildinfo.pb | Nutzt Git und nativen PureBasic-Compiler für Buildinformationen. |
| PureBasicIDE/Commandline.pb:435–443 | /PORTABLE für lokale Einstellungen und keine Dateiendungsregistrierung. |
| PureBasicIDE/PureBasic.pb:62–64 | Sprache laden, Compiler starten. |

<<<<<<< Updated upstream
Der notwendige genaue PureBasic-Versionsstand ist nicht im statischen Befund belegt. Keine pauschale Behauptung, eine bestimmte Version genüge. Die DLL-/WebView-Abhängigkeiten sind praktisch mit der x86-Zielinstallation zu prüfen. PB 6.50 x86 und SB 4.00 x86 sind nun verbindliche Projektvoraussetzungen.
=======
Der notwendige genaue PureBasic-Versionsstand ist nicht im statischen Befund belegt. Keine pauschale Behauptung, eine bestimmte Version genüge. Die DLL-/WebView-Abhängigkeiten sind praktisch mit der Zielinstallation zu prüfen.
>>>>>>> Stashed changes

## SpiderBasic 4.00

CompilerInterface.pb:68–82 und 337–425: Auf Windows startet die SB-Variante Compilers\sbcompiler.exe mit /STANDBY, ergänzt /JDK, setzt SPIDERBASIC_HOME und erwartet STARTING (tab-getrennt mit Version) und anschließend READY (Zeilen 433–460). Die Versionserkennung entfernt Punkte und füllt auf drei Stellen auf. Die Sprachübergabe /LANGUAGE ist bei Version >= 430 bedingt; bei Version 400 wird sie jedenfalls nach erfolgreicher Erkennung nicht automatisch erwartet. Prüfen, ob beim initialen Start ein anderer Versionswert gesetzt ist (siehe Zeile 327) und wie SB 4.00 tatsächlich reagiert.

Das ist eine vorhandene Compileranbindung, aber kein Nachweis der Protokoll-, WebApp-, Debugger- oder Sprachkompatibilität mit SB 4.00. Die reale Windows-Installation steht hier nicht zur Verfügung.

## Deutsche Sprachdateien

Unter Documentation/SpiderBasic/Catalogs/Deutsch/ liegen vier Kataloge. Statische, case-sensible Schlüsselzählung pro Abschnitt, ohne LanguageInfo, im Vergleich zu den jeweiligen englischen Archivkatalogen (einfache INI-artige Zeilenanalyse; keine Laufzeitabdeckung):

| Datei | EN-Schlüssel | DE-Schlüssel | EN ohne DE | DE Application |
|---|---:|---:|---:|---|
| Editor.catalog | 1407 | 1407 | 0 | PB_IDE |
| Compiler.catalog | 308 | 308 | 0 | PB_Compiler |
| Debugger.catalog | 121 | 121 | 0 | PB_Debugger |
| Libraries.catalog | 213 | 213 | 0 | PB_Libraries |

Deutsche Kataloge sind nicht als UTF-8 decodierbar; Legacy-Encoding ist zu klären (CP1252 ist ein Kandidat). Keine pauschale Umkodierung. Englische Kataloge sind hier UTF-8-decodierbar. Der Vergleich weist keine fehlenden Keys gegenüber den englischen Archivdateien nach, jedoch **keine Vollständigkeit gegenüber dem aktuellen IDE-Code**. Eine grobe, bedingungsübergreifende Zählung literaler Data$-Schlüssel in Language.pb ergibt 1.546 eindeutige Schlüssel, 154 davon nicht im deutschen Editor-Katalog (einschließlich nicht gleichzeitig aktiver Varianten, z. B. Mobile- und App-Texte). Das ist keine präzise SB-Windows-Abdeckungszahl.

Konkreter Blocker für die Wiederverwendung: Language.pb:27–49 akzeptiert nur den zur IDE passenden Application-Wert; CompilerFlags.pb:57 erwartet SB_IDE. Der deutsche Editor-Katalog aus diesem Archiv wird so nicht als SB-IDE-Sprache erkannt. Language.pb:69–99 sucht in Catalogs und Unterordnern; 229–308 lädt Texte, fällt bei fehlenden Katalogen/Schlüsseln auf interne englische Texte zurück. Preferences.pb:147 setzt English als Standard. Deutsch-Unterstützung ist somit konzeptionell möglich, aber der Katalog ist nicht ohne Prüfung einsatzbereit.

Phase 0.1.0 verändert weder den Katalog noch Preferences oder Spracheinstellungen im Quellcode. In der Testinstallation zunächst die vorhandenen SB-Kataloge prüfen. In Phase 0.2.0 korrekte SB-Kennung, Encoding, aktive Schlüssel, Platzhalter und deutsche Defaults gezielt prüfen und korrigieren.

## Windows-Build-Skript (19.12.2026)

<<<<<<< Updated upstream
Der direkte IDE-Kompilierversuch meldete die fehlende generierte Build/x64/BuildInfo.pb. Deshalb wurde [BuildSpiderBasic.cmd](../BuildSpiderBasic.cmd) neu erstellt: kopiert die drei Eingabeverzeichnisse in einen frischen Build-Ordner, prüft Compiler-Versionen, verwendet die originalen Theme-, BuildInfo- und RC-Generatoren, übernimmt die SB-Makefile-Flags und schreibt das Ergebnis ausschließlich in die neue SB-Testkopie. Behandelt Leerzeichen durch quoted paths / LiteralPath; Leerzeichen sowie die spätere Patch-/Versionsprüfung beim x64-Build wurden vom Anwender bestätigt; der neue x86-Build ist noch offen. Kein IDE-Start und keine Änderung der Ursprungsdateien.

Statisch geprüft: neun referenzierte Upstream-Dateien/-Verzeichnisse im Archiv, Sprungmarken, CMD-Zeilenlängen, Build-/Ressourcenflags, Reihenfolge Erzeugung vor Kompilierung und Prüfung vor Bereitstellung, keine Lösch-/Mirror-Befehle, ASCII/CRLF. Archivhash erneut bestätigt. Diese Teilprüfung ist PASS, keine Ausführung der Windows-Befehle und keine EXE-Prüfung in der Analyseumgebung; Status des Skripts PARTIAL. Die genaue Bedienung und Abnahme stehen in [Build-Windows.md](Build-Windows.md).

## Praktische Windows-Befunde (Anwenderbericht, 19.12.2026)

- PB 6.50 Windows x64, SB 4.00 Windows x86: Versionsausgaben und Preflight bestanden, auch bei Pfaden mit Leerzeichen.
- Ursprünglicher Build stoppte in WindowsMisc.pb / RunOnce_Startup wegen fehlender InstallationID-Deklaration. Anwender korrigierte InstallationID, Done, GiveUp, NoAnswer sowie die zwei typisierten Zuweisungen; die vorherige Quellcodeversion enthielt diese Änderungen (b9fc15d).
- Danach Kompilierung bis zur PE-/Versionsprüfung erfolgreich; MZ/PE/x64-Prüfung bestand. Die EXE wurde jedoch noch nicht in die Testinstallation übernommen.
- Windows zeigte für beide EXEs (Original aus der Testkopie und neuer x64-Build) leere Textwerte ProductName, ProductVersion, FileVersion und OriginalFilename; Produkt- und Dateiversion numerisch Hauptteil 4, Nebenteil 0. Die generierte RC-Datei enthält FILEVERSION/PRODUCTVERSION 4,00,0,0 und ProductName SpiderBasic. Keine Aussage über die noch nicht gemeldeten numerischen Build-/Private-Teile oder eigentliche String-Ressourcenursache.
- Anpassung: fehlende Textfelder nur Warnung; widersprüchliche Werte Abbruch; PE x64, vollständige numerische Produkt-/Dateiversion 4.0.0.0 und RC-Prüfungen zwingend. Upstream-Generator unverändert.
- Guarded Patch ausschließlich in neuer Build-Kopie, identische Prozedur wie im Anwendercommit. Der bereits korrigierte Stand wird nicht erneut bearbeitet. Unbekannte Prozedur-Hashes stoppen den Build.
- Statisch verifiziert: Originalprozedur aus dem Archiv und transformierter Prozedurblock entsprechen den zwei SHA-256-Werten; transformierter Block stimmt exakt mit dem GitHub-Stand überein. Kein erneuter Windows-Build durch ChatGPT.

## Architekturkorrektur: ausschließlich Windows x86 (19.12.2026)

- Nach der Anpassung der Textversionsprüfungen meldete der Anwender beim x64-Build `BUILD OK - file checks only`. Die fehlenden Textfelder wurden wie vorgesehen gewarnt. Der App-Start in der IDE scheiterte anschließend am Mongoose-Start auf `127.0.0.1:19080` und erzeugte eine ungültige URL ohne Host. Die genaue Ursache ist offen; das ist kein Nachweis eines Architekturfehlers.
- Der Anwender hat x86 als zwingende IDE-Architektur vorgegeben und den Lauf mit PB 6.50 (Windows - x86) und SB 4.00 (Windows - x86) gemeldet. Das alte Skript brach erwartungsgemäß bei `Expected PureBasic 6.50 x64.` ab, bevor es kompilierte.
- Korrigiert: PB_PROCESSOR=X86, alle aktiven Build-Pfade Build/x86, beide Compiler-Versionsprüfungen x86, BuildInfo x86, PE-Machine I386 (0x014c) und PE32-Magic (0x010b). Vorhandene Versionsstrings mit x64-Angabe werden abgelehnt; fehlende Strings bleiben Warnungen. Numerische 4.0.0.0-Prüfungen, RC-Prüfungen und RunOnce-Patch unverändert. Kein x64-Fallback.
- Statische Prüfung der geänderten Architekturpfade, Versionsmuster, PE-Felder und Reihenfolge der bestehenden Schutzprüfungen. Kein praktischer Windows-x86-Build durch ChatGPT. Erfolgreicher x64-Dateibuild gilt nur als historischer Befund und nicht als Abnahme der x86-Baseline.

=======
Der direkte IDE-Kompilierversuch meldete die fehlende generierte Build/x64/BuildInfo.pb. Deshalb wurde [BuildSpiderBasic.cmd](../BuildSpiderBasic.cmd) neu erstellt: kopiert die drei Eingabeverzeichnisse in einen frischen Build-Ordner, prüft Compiler-Versionen, verwendet die originalen Theme-, BuildInfo- und RC-Generatoren, übernimmt die SB-Makefile-Flags und schreibt das Ergebnis ausschließlich in die neue SB-Testkopie. Behandelt Leerzeichen durch quoted paths / LiteralPath; die unveränderten Upstream-Programme müssen dies auf Windows noch bestätigen. Kein IDE-Start und keine Änderung der Ursprungsdateien.

Statisch geprüft: neun referenzierte Upstream-Dateien/-Verzeichnisse im Archiv, Sprungmarken, CMD-Zeilenlängen, Build-/Ressourcenflags, Reihenfolge Erzeugung vor Kompilierung und Prüfung vor Bereitstellung, keine Lösch-/Mirror-Befehle, ASCII/CRLF. Archivhash erneut bestätigt. Diese Teilprüfung ist PASS, keine Ausführung der Windows-Befehle und keine EXE-Prüfung in der Analyseumgebung; Status des Skripts PARTIAL. Die genaue Bedienung und Abnahme stehen in [Build-Windows.md](Build-Windows.md).

>>>>>>> Stashed changes
## Abnahmeprotokoll

| Prüfung | Status | Nachweis/Offener Punkt |
|---|---|---|
| ZIP-Integrität und Hash | PASS | CRC erfolgreich, SHA-256 oben |
| Statische Build-Analyse | PASS | Makefile-/Script-Befunde dokumentiert |
| Deutsche Kataloge statisch untersucht | PASS | Kennungsproblem und Abdeckungsgrenze dokumentiert |
<<<<<<< Updated upstream
| PureBasic-Version/Architektur | PARTIAL | PB 6.50 x86 / SB 4.00 x86 laut Anwender; korrigierter Filter statisch geprüft |
| Native Build-Automatisierung | PARTIAL | x64-Dateibuild historisch erfolgreich; x86-Windows-Ausführung offen |
| Windows-Kompilierung mit RunOnce-Patch | PARTIAL | x64-PE historisch erzeugt; x86-Kompilierung offen |
| Korrigiertes Build-Skript / Bereitstellung | PARTIAL | x86 statisch geprüft; neuer Windows-Lauf offen |
| IDE-Start und SB-4.00-Handshake | PARTIAL | x64-IDE gestartet (Anwenderbericht); vollständiger Handshake und x86-Test offen |
| Syntaxprüfung, Fehlerdiagnose, Browserlauf, WebApp-Export, Debugger | PARTIAL | App-Start im x64-Build wegen Mongoose fehlgeschlagen; x86-Smoke-Test offen |
=======
| PureBasic-Version/Architektur | PARTIAL | Nutzer meldet PureBasic 6.50 x64; Build-Kompatibilität unbestätigt |
| Native Build-Automatisierung | PARTIAL | Skript statisch geprüft, Windows-Ausführung offen |
| Unveränderter Windows-Build | NICHT AUSGEFÜHRT | Keine Windows-/PB-/SB-Installation im Analyseumfeld |
| IDE-Start und SB-4.00-Handshake | NICHT AUSGEFÜHRT | Windows-Test erforderlich |
| Syntaxprüfung, Fehlerdiagnose, Browserlauf, WebApp-Export, Debugger | NICHT AUSGEFÜHRT | Smoke-Test laut Build-Anleitung |
>>>>>>> Stashed changes
| Sprache zur Laufzeit | NICHT AUSGEFÜHRT | SB_IDE-Kennung/Encoding und echte Kataloge prüfen |
| Originalinstallationen | Nicht angefasst | Nur bereitgestelltes ZIP im Linux-Analyseumfeld gelesen |
| PWA-/Git-/KI-Implementierung | Nicht begonnen | Absichtlich außerhalb des Phasenumfangs |

<<<<<<< Updated upstream
**Abnahmegrenze:** Phase 0.2.0 nicht als freigegeben betrachten, bis der x86-Build mit dokumentiertem minimalem Patch und die WebApp-Grundfunktionen unter Windows mit SB 4.00 nachgewiesen sind. Bekannte Katalogprobleme für 0.2.0 vormerken; keine Übersetzungsänderung im Baseline-Build.

Ergänzende statische Prüfung: LF-/CRLF-Prozedurmatch und Transformation, RC-Muster anhand der gemeldeten Zeilen, positive/negative Versionsstring-Beispiele als äquivalente Regex-Prüfungen, Schutzprüfungen/Reihenfolge und CMD-Zeilenlänge. PASS für diese statischen Prüfungen; PowerShell-/CMD-Ausführung auf Windows nicht getestet.
=======
**Abnahmegrenze:** Phase 0.2.0 nicht als freigegeben betrachten, bis der unveränderte Build und die WebApp-Grundfunktionen unter Windows mit SB 4.00 nachgewiesen sind. Bekannte Katalogprobleme für 0.2.0 vormerken; keine Übersetzungsänderung im Baseline-Build.
>>>>>>> Stashed changes
