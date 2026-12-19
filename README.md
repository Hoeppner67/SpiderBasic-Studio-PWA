# SpiderBasic Studio PWA

Eigenständiges, natives Entwicklungswerkzeug für SpiderBasic-WebApps und PWAs auf Windows, auf Basis des veröffentlichten IDE-Quellcodes von Fantaisie Software. Zielplattform für die erste Prüfung: Windows mit SpiderBasic 4.00.

## Status: Phase 0.1.0 – PARTIAL

Die Quellcodebasis und die Build-Anforderungen wurden statisch geprüft; ein natives Build-Skript für PureBasic 6.50 x64 / SpiderBasic 4.00 ist vorbereitet. Der originale Windows-Build und die Laufzeitkompatibilität mit SpiderBasic 4.00 sind noch nicht nachgewiesen. Es gibt noch keine fertige Studio-EXE.

## Zielumfang

- Originalen SpiderBasic-Compiler und bewährten Editor weiterverwenden.
- Deutsche Oberfläche, Englisch als Alternative.
- WebApp/PWA im Fokus; native Android-/iOS-Exporte später ausblenden, nicht vorschnell löschen.
- Vorhandenen PWA-Builder, PWA-Manager und sbGit später möglichst unverändert anbinden.
- Einfache ChatGPT-Zusammenarbeit über Kontextvorschau, Zwischenablage und Browser; keine zwingende API-Anbindung.
- Keine Modulverwaltung, direkte Codex-/API-Anbindung oder automatisierten Veröffentlichungen im ersten Entwicklungsumfang.

## Dokumentation

- [Entwicklungsplan](Docs/Entwicklungsplan.md)
- [BuildSpiderBasic.cmd](BuildSpiderBasic.cmd) (statisch geprüft; tatsächlicher Windows-Build offen)
- [Windows-Build-Anleitung](Docs/Build-Windows.md)
- [Analyse und Abnahme Phase 0.1.0](Docs/Phase-0.1.0.md)
- [Entwicklungsanweisungen](AGENTS.md)

## Quellcodebasis

Die aktuelle Baseline ist das bereitgestellte Archiv `purebasic-devel.zip` (SHA-256 siehe Phasenbericht). In diesem ersten Dokumentationsstand wird es lokal unter `.local/` entpackt; der IDE-Quellcode wurde noch nicht ins öffentliche Repository importiert oder geändert. Vor einem Source-Import müssen die genaue Revision und mitgelieferte Lizenz-/Urheberhinweise geklärt und dokumentiert werden. Der proprietäre Compiler, die installierten Laufzeitbibliotheken und Zugangsdaten gehören nicht ins Repository.

## Branches

- `main`: nur der vom Projektinhaber freigegebene Initialisierungscommit; später geprüfte Releases.
- `develop`: aktive Entwicklung. Keine ungeprüfte Übernahme auf main.

Repository: https://github.com/Hoeppner67/SpiderBasic-Studio-PWA
