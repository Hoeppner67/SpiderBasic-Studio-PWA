# KI-Assistent – Integrationsvorbereitung

## Ziel

Ein zusätzlicher ToolsPanel-Tab stellt einen eingebetteten Browser für KI-Dienste bereit, die bei SpiderBasic-Entwicklung, Fehlersuche und Softwareentwicklung helfen. ChatGPT ist der Standardanbieter. Weitere vorbereitete Anbieter sind Claude, Google Gemini, DeepSeek und Qwen.

Der Browser in `Source/PureBasicIDE/ChatGPTIntegration.pb` ist in die native SpiderBasic-IDE-Konfiguration eingebunden. Die KI-Schaltfläche in der Werkzeugleiste und **Werkzeuge → KI-Assistent** öffnen ihn. Ohne ausdrückliche Aufnahme in die Seitenleiste öffnet sich der Assistent in einem eigenen IDE-Fenster; vorhandene Seitenleisten-Einstellungen werden nicht verändert. Unter GTK2 steht die WebView-Schaltfläche nicht zur Verfügung.

Mit TablerTheme zeigt die Werkzeugleiste ein KI-Symbol in der eingestellten Icongröße; die Navigation im Assistenten verwendet DPI-skalierte 16-px-Symbole. Themes ohne passende Symbole zeigen weiterhin Textschaltflächen. Die Herkunft und MIT-Lizenz der ergänzten Tabler-Icons liegen dem Theme bei.

Die Prompt-Aufbereitung und ihr IDE-Adapter sind ebenfalls eingebunden. Ein Vorschaufenster zeigt den erzeugten Prompt vor dem Einfügen vollständig an.

Die Beschriftungen, Hilfetexte und Meldungen des KI-Assistenten folgen der IDE-Sprache (Deutsch, Englisch, Französisch und Spanisch; bei fehlenden Katalogeinträgen Englisch). Die provider-neutralen Arbeitsanweisungen im generierten Prompt bleiben Englisch; eingefügter Quelltext und Compiler-Meldungen werden nicht übersetzt. In einer schmalen Seitenleiste werden die Bedienelemente auf mehrere Zeilen verteilt.

## Bereits vorbereitete Funktionen

- Eigenständiger `WebViewGadget`, getrennt von der bestehenden WebView/PWA-Diagnose und deren `spiderDebug`-Callback.
- Auswahl der fünf Anbieter über eine ComboBox.
- Zurück, Vorwärts, Neu laden und Startseite.
- Öffnen der aktuellen Anbieter-URL im externen Standardbrowser.
- ToolsPanel-Create-, Destroy-, Resize- und Event-Handler.
- Provider-unabhängige Prompt-Aufbereitung in `Source/PureBasicIDE/ChatGPTPromptSupport.pb` (Erklärung, Fehlersuche, Review, Refactoring und Kompatibilität).
- Bei einem Fehler beim Erstellen der vorbereiteten WebView zeigt der Entwurf eine Meldung; ein automatischer Browser-Fallback ist noch nicht implementiert.

## Noch offene Integrationsschritte für den Browser

1. Die Provider-Auswahl gegebenenfalls dauerhaft in den vorhandenen IDE-Einstellungen speichern; derzeit gilt sie nur für die laufende Sitzung.
2. Die Kompatibilität der Eingabefelder der einzelnen Anbieter bei Änderungen ihrer Webseiten prüfen.

## Quelltext- und Prompt-Übergabe

Die Übergabe soll ausdrücklich durch den Benutzer ausgelöst werden. Es darf keine automatische Übertragung bei Compile, Speichern, Fehlern oder Tab-Wechsel erfolgen.

Vorhandene Bausteine:
- **Auswahl übernehmen:** nur den markierten Code bereitstellen.
- **Aktuelle Datei übernehmen:** Inhalt der aktiven Datei bereitstellen.
- **Fehlerkontext übernehmen:** vom Benutzer ausgewählte Compiler-/Diagnosemeldung plus optionaler Quelltextausschnitt.
- **Prompt-Vorlagen:** Erklärung, Fehlersuche, Refactoring, Code-Review und SpiderBasic/PureBasic-Kompatibilität.
- **Einfügen:** Nach Prüfung im Vorschaufenster fügt **Einfügen** den Prompt an der Cursorposition im Eingabefeld der eingebetteten Anbieter-Webseite ein. Eine markierte Textstelle wird ersetzt; ohne verfügbare Cursorposition wird am Ende eingefügt. Der Prompt wird nicht abgesendet.

Die Prompt-Aufbereitung nimmt ausschließlich explizit übergebene Strings entgegen. Das Einfügen verwendet die Eingabefelder der Webseite, deren Aufbau sich ändern kann; bei fehlendem Feld oder ausbleibender Bestätigung bleibt die Vorschau geöffnet und zeigt eine Meldung. Vor einem erneuten Versuch das Eingabefeld prüfen. Es werden keine API-Schlüssel benötigt.

Die Prompt-Auswahl beginnt standardmäßig mit **Fehler beheben + GitHub**. Der Prompt bittet das KI-Werkzeug um eine direkte Fehlerbehebung und Prüfung sowie, sofern Zugriff und Berechtigung vorliegen, um Aktualisierung des passenden GitHub-Branches. Der KI-Assistent stellt selbst keinen Repository-Zugriff her und führt keine Git-Aktion aus. Ohne geeigneten Zugriff soll das KI-Werkzeug die verbleibenden Schritte benennen. Bei **Auswahl**, **Aktuelle Datei** und **Prozedur** wird in diesem Modus auch der Text im Diagnosefeld übernommen; fehlt eine Fehlerbeschreibung, fordert der Prompt sie an.

Ist der KI-Assistent geöffnet, wird bei einem Compilerfehler automatisch ein Prompt mit der unveränderten Fehlermeldung ohne zusätzliche Diagnose-Markierungen sowie gegebenenfalls dem zugehörigen aktiven Quelltext vorbereitet. **Fehler analysieren** wird rot und öffnet dessen Vorschau: Im Modus **Fehler beheben + GitHub** fordert der Prompt eine Korrektur an, andernfalls wie bisher eine Analyse. Erst **Einfügen** überträgt ihn in das Eingabefeld; nach erfolgreichem Einfügen oder **Abbrechen** wird die Markierung zurückgesetzt. Ein neuer Compilerfehler ersetzt den zuvor vorbereiteten Prompt.

Auch **Error** wird bei einem erfassten Compilerfehler rot. Ein Klick stellt seine ursprüngliche Farbe wieder her und versucht, die Fehlermeldung in den Chat einzufügen; die Markierung von **Fehler analysieren** bleibt dabei erhalten.

## Datenschutz und Sicherheit

- Keine Zugangsdaten oder API-Schlüssel in der IDE speichern.
- Keine Hintergrundübertragung von Quelltext.
- Vor dem Einfügen den vollständigen Prompt anzeigen.
- Projektdateien, lokale Pfade und vertrauliche Daten nicht automatisch ergänzen.
- Externe Anbieter werden ausschließlich über deren offizielle HTTPS-Webseiten geöffnet.
- Die IDE soll nicht versuchen, Login, Cookies oder Anbieter-Sitzungen auszulesen oder zu verwalten.

## Eingebundene Prompt-Bausteine

`ChatGPTPromptSupport.pb` stellt bereit:

- `ChatGPT_BuildPrompt(Mode, SourceText$, ErrorText$, UserQuestion$)` – erzeugt einen vollständigen, provider-neutralen Prompt.
- `ChatGPT_PromptModeName(Mode)` – liefert einen stabilen Modusschlüssel für die UI.
- `ChatGPT_PromptPreview(Mode, SourceLength, ErrorLength)` – erzeugt eine kompakte Vorschau mit Zeichenumfang.
- `ChatGPT_LimitPromptText(Text$, MaxChars)` – begrenzt Textlängen mit einem sichtbaren Kürzungshinweis.
- `ChatGPT_ClampPromptLimit(MaxChars)` – begrenzt den konfigurierbaren Umfang auf einen sicheren Wertebereich.
- `ChatGPT_ProviderName(Provider)` – zentrale Anzeigenamen der vorbereiteten Anbieter.
- `ChatGPT_ProviderPreferenceKey()` und `ChatGPT_PromptLimitPreferenceKey()` – stabile Schlüssel für die spätere Speicherung in den vorhandenen IDE-Einstellungen.

Der IDE-Adapter begrenzt beim Erstellen eines Prompts den ausdrücklich übergebenen Quelltext standardmäßig auf 24.000 UTF-16-Codeeinheiten; der übergebene Grenzwert wird auf 2.000 bis 100.000 begrenzt. Diagnose und Frage sowie der Gesamtprompt werden dadurch nicht begrenzt. Kürzungen werden im Prompt sichtbar markiert; ein Unicode-Surrogatpaar wird dabei nicht geteilt. Das ursprüngliche Modul enthält keine Editor-Abhängigkeiten und führt keine Datei-, Netzwerk- oder Clipboard-Aktionen aus.

`ChatGPT_IDE_ReadSource(*Source, SelectionOnly, *Output)` liest auf ausdrücklichen Aufruf den aktuellen Scintilla-Inhalt oder die Auswahl. Der Rückgabewert unterscheidet Erfolg, fehlende Quelle, fehlenden Editor, Form-Entwurfsansicht, fehlende Auswahl, Speicherfehler und ungültigen Ausgabepuffer. In der Form-Codeansicht ist Lesen möglich; in der Entwurfsansicht wird kein möglicherweise veralteter Editorinhalt zurückgegeben. `ChatGPT_IDE_BuildPrompt()` verarbeitet nur explizit übergebene Strings. Es gibt keine automatische Übertragung oder Zwischenablage-Aktion und keine dauerhaft zu initialisierenden oder freizugebenden Ressourcen.

## Noch offene technische Punkte

- Prüfen, ob die jeweilige Plattform-WebView die Anbieter-Webseiten mit deren Login-/Cookie-Anforderungen unterstützt. Ein externer Browser bleibt als Ausweichmöglichkeit erhalten.
- Prüfen, ob WebViewGadget auf allen unterstützten SpiderBasic-IDE-Plattformen verfügbar ist; die bestehende GTK2-Bedingung für WebView beachten.
- Provider-Präferenz in die bestehende Einstellungslogik aufnehmen.
- Login- und Sitzungsverhalten der einzelnen Anbieter auf den unterstützten Plattformen prüfen.
- Das Einfügen hängt vom DOM der jeweiligen Anbieter-Webseite ab und kann nach deren Änderungen eine Anpassung benötigen.

## Manueller Funktionstest

Nach dem IDE-Build:
1. IDE kompilieren und starten; `Source/PureBasicIDE/ChatGPTPromptSupport.pb` in der IDE öffnen.
2. Die KI-Schaltfläche in der Werkzeugleiste oder **Werkzeuge → KI-Assistent** wählen; ChatGPT wird angezeigt.
3. Anbieter wechseln und Startseite erneut aufrufen.
4. Zurück/Vorwärts/Neu laden und externes Öffnen kurz prüfen.
5. Fenster schließen und erneut öffnen. Die Anbieterauswahl bleibt während derselben IDE-Sitzung erhalten, wird aber noch nicht dauerhaft gespeichert.

Der isolierte Adaptertest liegt in `Source/PureBasicIDE/UnitTests/ChatGPTPromptIDE.pb`. Für PureUnit muss der mitgelieferte Resident bereits in der verwendeten PureBasic-Umgebung eingerichtet sein.


## Erweiterung der Prompt-Funktionen (26.12.2026)

Die Prompt-Auswahl wurde um drei provider-neutrale Modi erweitert:

- **Documentation** – technische Dokumentation aus bereitgestelltem Quellcode erstellen.
- **Optimize** – gezielte Performance- und Wartbarkeitsverbesserungen vorschlagen, ohne Verhalten oder öffentliche Schnittstellen unnötig zu verändern.
- **Generate** – eine angeforderte SpiderBasic-/PureBasic-Implementierung unter Berücksichtigung des gelieferten Kontexts erstellen.

Die Bestätigungsdialoge verwenden nun eine ausführlichere Kontextvorschau mit Zeichenumfang und Hinweis, ob Quelltext bzw. Diagnose enthalten sind.

ChatGPT_AppendContext() kann ausdrücklich übergebene Projektinformationen (Projektname, Zielversion, Includes/Module, Repository und Branch) in einen Prompt aufnehmen. Die Funktion greift absichtlich nicht selbst auf Projektdateien oder GitHub zu. Der aufrufende Code muss die Angaben bereitstellen.

ChatGPT_PromptPreviewDetails() ergänzt die bisherige kompakte Vorschau um den Umfang des ausdrücklich bereitgestellten Kontexts.

### Bewusst noch nicht automatisiert

- Das Diagnosefeld bleibt zusätzlich manuell befüllbar; Compilerfehler werden bei geöffnetem KI-Assistenten automatisch vorbereitet.
- Diff-Kontext benötigt eine verlässliche Quelle für den vorherigen Quelltextstand; ein Git-Diff wird nicht simuliert.
- Projekt- und GitHub-Metadaten werden nicht ungefragt eingelesen. Die neue Kontextfunktion nimmt sie nur entgegen.
- Eigene Prompt-Vorlagen und KI-Einstellungen benötigen eine separate, mit dem vorhandenen Preferences-System abgestimmte Oberfläche.

Es wurden keine zusätzlichen automatischen Tests ausgeführt. Der abschließende Build und Funktionstest bleibt dem Anwender überlassen.
