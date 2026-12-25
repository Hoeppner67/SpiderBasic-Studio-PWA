# KI-Assistent – Integrationsvorbereitung

## Ziel

Ein zusätzlicher ToolsPanel-Tab stellt einen eingebetteten Browser für KI-Dienste bereit, die bei SpiderBasic-Entwicklung, Fehlersuche und Softwareentwicklung helfen. ChatGPT ist der Standardanbieter. Weitere vorbereitete Anbieter sind Claude, Google Gemini, DeepSeek und Qwen.

Die aktuelle Implementierung liegt in `Source/PureBasicIDE/ChatGPTIntegration.pb`. Sie ist bewusst noch nicht in `PureBasicIncludes.pb` eingebunden und wird daher nicht Bestandteil des normalen IDE-Builds.

## Bereits vorbereitete Funktionen

- Eigenständiger `WebViewGadget`, getrennt von der bestehenden WebView/PWA-Diagnose und deren `spiderDebug`-Callback.
- Auswahl der fünf Anbieter über eine ComboBox.
- Zurück, Vorwärts, Neu laden und Startseite.
- Öffnen der aktuellen Anbieter-URL im externen Standardbrowser.
- ToolsPanel-Create-, Destroy-, Resize- und Event-Handler.
- Provider-unabhängige Prompt-Aufbereitung in `Source/PureBasicIDE/ChatGPTPromptSupport.pb` (Erklärung, Fehlersuche, Review, Refactoring und Kompatibilität).
- Browser-Fallback bei späterer WebView-Erstellung; die bestehende IDE-WebView bleibt davon unabhängig.

## Integrationsschritte (noch nicht ausführen)

1. `ChatGPTIntegration.pb` in `PureBasicIncludes.pb` ausschließlich innerhalb von `CompilerIf #SpiderBasic` aufnehmen. Die Datei muss nach `ToolsPanel.pb`-Strukturen/Typdeklarationen und vor dem Programmstartcode eingebunden sein. Die vorhandenen ToolsPanel-Plugins werden derzeit vor `ToolsPanel.pb` inkludiert; deshalb ist die konkrete Include-Reihenfolge beim Aktivieren nochmals anhand der Compiler-Abhängigkeiten zu prüfen.
2. Die Registrierung als `AvailablePanelTools()` muss genau einmal erfolgen. Keine zweite Registrierung an anderer Stelle ergänzen.
3. Den Tab über die vorhandene ToolsPanel-Auswahl verfügbar machen; keine separate Hauptfenster- oder Menü-Infrastruktur parallel aufbauen.
4. Provider-Auswahl dauerhaft in den IDE-Einstellungen speichern. Dafür die bestehenden Preference-Lese-/Schreibstellen verwenden, nicht beim Öffnen des Tabs eine eigene Preferences-Datei erzeugen.
5. Die vorhandene WebView-Instanz bei Tab-Wechseln sauber zerstören und beim erneuten Öffnen mit dem zuletzt gewählten Anbieter wiederherstellen.
6. Die Prompt-Aufbereitung aus `ChatGPTPromptSupport.pb` bei der späteren UI-Anbindung verwenden; die Funktionen sind absichtlich noch nicht in den IDE-Build eingebunden.

## Geplante Quelltext- und Prompt-Übergabe

Die Übergabe soll ausdrücklich durch den Benutzer ausgelöst werden. Es darf keine automatische Übertragung bei Compile, Speichern, Fehlern oder Tab-Wechsel erfolgen.

Vorgesehene Bausteine:
- **Auswahl übernehmen:** nur den markierten Code bereitstellen.
- **Aktuelle Datei übernehmen:** Inhalt der aktiven Datei bereitstellen.
- **Fehlerkontext übernehmen:** vom Benutzer ausgewählte Compiler-/Diagnosemeldung plus optionaler Quelltextausschnitt.
- **Prompt-Vorlagen:** Erklärung, Fehlersuche, Refactoring, Code-Review und SpiderBasic/PureBasic-Kompatibilität.
- **Zwischenablage:** zunächst explizite Kopierfunktion. Kein automatisches Einfügen in eine fremde Webseite und keine Annahme, dass Anbieter-Webseiten eine stabile DOM-/JavaScript-Schnittstelle anbieten.

Die Prompt-Aufbereitung nimmt ausschließlich explizit übergebene Strings entgegen und greift nicht selbst auf Editor, Dateien oder Zwischenablage zu. Die Übergabe an einen KI-Dienst erfolgt im ersten Ausbauschritt über die Zwischenablage. Dadurch bleibt sie unabhängig von Änderungen an den Webseiten und erfordert keine API-Schlüssel.

## Datenschutz und Sicherheit

- Keine Zugangsdaten oder API-Schlüssel in der IDE speichern.
- Keine Hintergrundübertragung von Quelltext.
- Vor jeder Übernahme in die Zwischenablage klar anzeigen, was kopiert wird.
- Projektdateien, lokale Pfade und vertrauliche Daten nicht automatisch ergänzen.
- Externe Anbieter werden ausschließlich über deren offizielle HTTPS-Webseiten geöffnet.
- Die IDE soll nicht versuchen, Login, Cookies oder Anbieter-Sitzungen auszulesen oder zu verwalten.

## Vorbereitete, noch nicht integrierte Prompt-Bausteine

`ChatGPTPromptSupport.pb` stellt bereit:

- `ChatGPT_BuildPrompt(Mode, SourceText$, ErrorText$, UserQuestion$)` – erzeugt einen vollständigen, provider-neutralen Prompt.
- `ChatGPT_PromptModeName(Mode)` – liefert einen stabilen Modusschlüssel für die UI.
- `ChatGPT_PromptPreview(Mode, SourceLength, ErrorLength)` – erzeugt eine kompakte Vorschau mit Zeichenumfang.
- `ChatGPT_LimitPromptText(Text$, MaxChars)` – begrenzt Textlängen mit einem sichtbaren Kürzungshinweis.
- `ChatGPT_ClampPromptLimit(MaxChars)` – begrenzt den konfigurierbaren Umfang auf einen sicheren Wertebereich.
- `ChatGPT_ProviderName(Provider)` – zentrale Anzeigenamen der vorbereiteten Anbieter.
- `ChatGPT_ProviderPreferenceKey()` und `ChatGPT_PromptLimitPreferenceKey()` – stabile Schlüssel für die spätere Speicherung in den vorhandenen IDE-Einstellungen.

Der Standardumfang für übernommene Textdaten beträgt 24.000 Zeichen; der spätere Einstellungsbereich ist auf 2.000 bis 100.000 Zeichen begrenzt. Kürzungen werden im Prompt sichtbar markiert. Die Datei enthält keine Editor-Abhängigkeiten und führt keine Datei-, Netzwerk- oder Clipboard-Aktionen aus. Sie kann daher später kontrolliert in die Integration aufgenommen werden. Der Aufrufer muss den Inhalt bewusst bereitstellen.

## Noch offene technische Punkte vor der Aktivierung

- Prüfen, ob die jeweilige Plattform-WebView die Anbieter-Webseiten mit deren Login-/Cookie-Anforderungen unterstützt. Ein externer Browser bleibt als Ausweichmöglichkeit erhalten.
- Prüfen, ob WebViewGadget auf allen unterstützten SpiderBasic-IDE-Plattformen verfügbar ist; die bestehende GTK2-Bedingung für WebView beachten.
- Provider-Präferenz in die bestehende Einstellungslogik aufnehmen.
- Navigationsschaltflächen bei sehr schmalem ToolsPanel auf Überlappung prüfen und ggf. kompakter anordnen.
- Lokalisierung der Tab-Beschriftung, Anbieter und Tooltips ergänzen.
- Keine Provider-spezifischen DOM-Skripte oder automatischen Chat-Eingaben verwenden.

## Abschlusstest (manuell durch den Benutzer)

Ein einziger gezielter Abschlusstest genügt:
1. IDE kompilieren und starten.
2. KI-Assistent-Tab öffnen; ChatGPT wird angezeigt.
3. Anbieter wechseln und Startseite erneut aufrufen.
4. Zurück/Vorwärts/Neu laden und externes Öffnen kurz prüfen.
5. Tab schließen/erneut öffnen und nach Aktivierung die gespeicherte Anbieterauswahl prüfen.

Keine zusätzlichen automatischen Testläufe oder Test-Harnesses vorsehen.
