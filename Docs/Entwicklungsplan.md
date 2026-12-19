# Entwicklungsplan

Der Plan ist bewusst schlank. Jede Phase endet mit einer gezielten Funktionsprüfung. Die Reihenfolge darf nach Abstimmung geändert werden.

| Version | Ziel | Abnahmekriterium |
|---|---|---|
| 0.1.0 | Technische Basis | Unveränderter IDE-Build in Testkopie; Start, Syntaxprüfung, Browserlauf, WebApp-Export und Debugger mit SB 4.00 nachgewiesen; Sprachbefund erfasst |
| 0.2.0 | Studio-Variante | Eigene Kennzeichnung und isolierte Einstellungen; Deutsch als Standard; native Android-/iOS-Exporte deaktiviert, WebApp-Funktionen intakt |
| 0.3.0 | PWA | Vorhandenen Builder/Manager über klar dokumentierte Schnittstellen aufrufen; Projektkonfiguration und PWA-Erstellung prüfen |
| 0.4.0 | Git | sbGit-Funktionen projektspezifisch anbinden; Status, Diff, sicheres Staging, Commit, Fetch/Pull/Push mit klarer Freigabe |
| 0.5.0 | ChatGPT/KI | Browser öffnen, ausgewählten Kontext und Compilerfehler nach Vorschau kopieren; optional gezieltes Kontextpaket; keine direkte API |
| 0.6.0 | Bedienkomfort | Kontextbezogene Buttons, Projektvorlagen soweit nötig, Einstellungen |
| 0.9.0 | Stabilisierung | Gezielte Sicherheits-, Kompatibilitäts- und Regressionstests |
| 1.0.0 | Erste stabile Version | Geprüftes Paket, Anleitung, Lizenz-/Herkunftshinweise, klarer Installationsweg |

## Phase 0.1.0
- Statische Analyse und Archividentität: durchgeführt.
- Natives Build-Skript und aktualisierte Build-Anleitung für PureBasic 6.50 x64 / SpiderBasic 4.00: statisch geprüft, noch nicht unter Windows ausgeführt.
- Beschaffung bzw. Nachweis der passenden PureBasic-Version und Architektur, Standby-Protokoll von SpiderBasic 4.00, deutsche Kataloge zur Laufzeit: offen.
- Kein IDE-Source-Import oder IDE-Produktivcode in dieser Initialisierung. Originalarchiv bleibt lokale Referenz.
- Nächste Aktion: Anleitung in einer isolierten Windows-Umgebung ausführen und Ergebnisse in [Phase-0.1.0.md](Phase-0.1.0.md) ergänzen. Erst danach Entscheidung über Phase 0.2.0.

## Bewusst zurückgestellt
Direkte KI-API, integrierte Codex CLI, KI-Chatfenster, automatische Codeänderungen, umfassende Modulverwaltung, responsive Vorschau und automatische Veröffentlichungen.
