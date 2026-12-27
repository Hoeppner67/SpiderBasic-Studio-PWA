sbStudioPWA – Anwenderpaket

Dieses Paket ergänzt eine vorhandene SpiderBasic-Installation.

Enthalten:
- Files/sbStudioPWA.exe – fertige Studio-IDE
- Files/Catalogs/ – sämtliche Sprachkataloge
- Files/Catalogs/Deutsch/Hilfe/ – vollständige deutsche Offline-HTML-Hilfe (56 HTML-Dateien)
- Files/Catalogs/Deutsch/Hilfe/ – vollständige deutsche Offline-HTML-Hilfe (56 HTML-Dateien)
- Files/Themes/TablerTheme.zip
- Install.cmd / Install.ps1
- InstallManifest.json

Installation:
1. Install.cmd starten.
2. Das Verzeichnis der vorhandenen SpiderBasic-Installation angeben.
3. Die Zusammenfassung prüfen und bestätigen.

Die Originaldatei SpiderBasic.exe bleibt unverändert. Die Studio-IDE wird zusätzlich als sbStudioPWA.exe installiert.

Alle Kataloge werden einzeln nach Portable/Catalogs kopiert. Die deutsche Hilfe wird nach Portable/Catalogs/Deutsch/Hilfe kopiert. Die deutsche Hilfe wird nach Portable/Catalogs/Deutsch/Hilfe kopiert. Das TablerTheme wird einzeln nach Portable/Themes/TablerTheme.zip kopiert.

Das Paket enthält kein Portable-Verzeichnis und keine Compiler-, SDK-, Residents- oder Library-Bestandteile. Die vorhandene SpiderBasic-Installation wird vorausgesetzt.

Download-Paket erzeugen:
Im Repository-Stammverzeichnis PowerShell öffnen und ausführen:
  .\Release\Setup\Prepare-Setup.ps1

Das Skript verwendet bevorzugt Build\x64\sbStudioPWA.exe bzw. Build\x64\SpiderBasic.exe, erstellt das vollständige Staging und erzeugt anschließend Release\Setup\sbStudioPWA-Setup-0.1.0.zip. Die deutsche Hilfe wird als 56 einzelne HTML-Dateien unter Files\Catalogs\Deutsch\Hilfe aufgenommen.
