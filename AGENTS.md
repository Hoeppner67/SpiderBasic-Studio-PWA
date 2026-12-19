# Entwicklungsanweisungen – SpiderBasic Studio PWA

## Ziel und Umfang
- Native Windows-IDE auf PureBasic-Basis für WebApps/PWA; originalen SpiderBasic-Compiler verwenden.
- Zuerst eine unveränderte SpiderBasic-IDE reproduzierbar bauen und prüfen. Bis zur Abnahme der Phase 0.1.0 keine PWA-, Git-, KI- oder Branding-Änderungen.
- Einfachheit und Wiederverwendung vor Neuentwicklung. Erweiterungen später möglichst modular und updatefreundlich; vorhandene sbGit-/PWA-Komponenten nicht ohne Prüfung umschreiben.
- Deutsche Benutzeroberfläche als spätere Standardsprache; Englisch und bestehende SpiderBasic-Syntax erhalten.
- Native Android-/iOS-Exporte erst in Phase 0.2.0 ausblenden/deaktivieren; Web- und mobile Browserfunktionen erhalten.

## Arbeitsweise
- Auf develop bzw. Aufgabenbranches arbeiten; main nur nach ausdrücklicher Freigabe ändern. Kein Force-Push, keine eigenmächtigen Merges/Releases.
- Originalinstallationen nie verändern. Getrennte, beschreibbare PureBasic-/SpiderBasic-Testkopien nutzen; zunächst Original-IDE schließen und mit /PORTABLE starten. Bei unerwarteten Schreibzielen abbrechen.
- Upstream-Dateien unverändert lassen, bis die Baseline dokumentiert und geprüft ist. Herkunft, Hash, Lizenzen und Änderungen nachvollziehbar halten.
- Neue Quellcode- und Dokumentationsdateien UTF-8; Encoding von Upstream-Dateien nicht pauschal konvertieren. Entwicklungsquellcode bei späteren Veröffentlichungen im Verzeichnis Source.
- Keine Compiler-/Runtime-Binärdateien aus lokalen Installationen, Zugangsdaten, privaten Projektdaten oder produktiven Datenbanken in das öffentliche Repository übernehmen.
- KI-Weitergabe nur nach Kontextauswahl und Freigabe; keine vertraulichen oder personenbezogenen Daten. Keine automatischen Schreib-/Netzwerkaktionen ohne Auftrag.

## Tests und Berichte
**So viele Tests wie nötig, so wenige wie möglich.** Risikoorientiert, bestehende sinnvolle Regressionen erhalten, keine redundanten Belastungstests. Keine Abstriche bei Sicherheit oder Funktionskorrektheit.
- PASS nur bei tatsächlich vorliegendem Nachweis, PARTIAL bei offenen Prüfungen, BLOCKED bei einem Hindernis. Statische Analyse ist kein erfolgreicher Windows-Build.
- Testumgebung, konkrete Schritte, Ergebnis, Compiler-Versionen, offene Punkte und nächste Abnahmeentscheidung dokumentieren.
- Bei generierten Copilot-Aufträgen Modell-Empfehlung mit kostengünstigerer Alternative und kurzer Begründung außerhalb des kopierbaren Prompts angeben.
