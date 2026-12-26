# KI-Fenster – Planung der Funktionsleiste

## Ziel

Das KI-Fenster bleibt ein eingebetteter WebView für ChatGPT und alternative KI-Dienste. Die IDE stellt darüber eine eigene Funktionsleiste bereit. Die Funktionen übergeben Inhalte zunächst kontrolliert an die Zwischenablage bzw. an den Browser; es ist keine provider-spezifische API und kein API-Schlüssel erforderlich.

## Vorgeschlagener Aufbau

Die vorhandene Anbieter-Auswahl und Browsernavigation bleiben in der ersten Zeile:

- Anbieter-Combobox (ChatGPT, Claude, Gemini, DeepSeek, Qwen)
- Zurück, Vorwärts, Neu laden, Startseite, externer Browser

Darunter kommt eine kompakte, zweizeilige KI-Funktionsleiste. Die Schaltflächen erhalten kurze Beschriftungen und Tooltips:

| Zeile | Schaltfläche | Aufgabe |
|---|---|---|
| 1 | Datei | Aktuelle Quellcodedatei als Kontext vorbereiten |
| 1 | Auswahl | Markierten Quellcode vorbereiten |
| 1 | Prozedur | Aktuelle Prozedur samt relevanter Signatur vorbereiten |
| 1 | Fehler | Ausgewählte Compiler-/Syntaxfehler samt Meldung vorbereiten |
| 2 | Projekt | Projektübersicht und relevante Modul-/Dateiliste vorbereiten |
| 2 | Git-Diff | Änderungen des Arbeitsverzeichnisses als Kontext vorbereiten |
| 2 | Antwort übernehmen | KI-Antwort nach Prüfung in den Editor übernehmen |

Die beiden Zeilen werden in der Breite des ToolsPanels angeordnet. Bei schmalem Panel darf die Leiste umbrechen; die WebView beginnt erst darunter und nutzt die verbleibende Höhe.

## Bedien- und Sicherheitsregeln

1. Keine automatische Übertragung von Quellcode an einen KI-Anbieter.
2. Jede Kontextaktion zeigt zunächst eine Vorschau bzw. kopiert den vorbereiteten Text in die Zwischenablage. Der Nutzer fügt ihn selbst im KI-Chat ein.
3. Vor dem Übernehmen von KI-Code wird eine Vorschau mit Ziel und Änderungsumfang angezeigt.
4. Bestehende Editorinhalte dürfen nicht stillschweigend überschrieben werden.
5. Die Schaltflächen bleiben deaktiviert, solange ihre jeweilige Funktion noch nicht implementiert ist.
6. Funktionen, die Projekt- oder Git-Daten benötigen, prüfen den verfügbaren Kontext und geben bei fehlenden Daten eine verständliche Meldung aus.

## Umsetzungsreihenfolge

1. Funktionsleiste und responsive Größenanpassung im ChatGPT-ToolsPanel.
2. Auswahl und aktuelle Prozedur vorbereiten.
3. Aktuelle Datei und Compilerfehler vorbereiten.
4. Projektkontext und Git-Diff ergänzen.
5. Übernahme mit Vorschau und expliziter Bestätigung.

Die Browsernavigation bleibt unabhängig von der KI-Funktionsleiste. Die vorhandene WebView wird nicht durch eine zweite Browserinstanz ersetzt.
