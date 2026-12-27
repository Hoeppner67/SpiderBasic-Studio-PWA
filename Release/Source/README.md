# sbStudioPWA – Releasepakete 1.0

Es werden zwei getrennte Pakete erzeugt:

1. **Anwenderpaket** unter `Release/Setup/`: Studio-EXE, alle Sprachkataloge, deutsche Offline-Hilfe, TablerTheme und Installer. Es enthält ausdrücklich kein `Portable`-Verzeichnis.
2. **Source-Paket** unter `Release/Source/`: IDE-Quellbaum, eigene Module, Beispiele, Dokumentation und Build-Skripte. Es enthält keine Compiler-/Runtime-Binaries und kein `Portable`-Verzeichnis.

## Lokal erzeugen

Aus dem Repository-Stammverzeichnis in PowerShell:

```powershell
.\Release\Setup\Prepare-Setup.ps1
.\Release\Source\Prepare-SourcePackage.ps1
```

## GitHub Actions

Der Workflow `.github/workflows/build-release-packages.yml` kann manuell gestartet werden oder läuft bei einem Tag `v*`. Er erzeugt zwei getrennte Actions-Artefakte und prüft vor dem Upload, dass das verbotene `Portable`-Verzeichnis nicht enthalten ist.

Die erzeugten ZIPs sind Build-Artefakte; sie sind noch kein öffentliches GitHub Release. Vor Veröffentlichung müssen beide Archive lokal installiert/entpackt und getestet sowie die Lizenzvoraussetzungen der Original-IDE-Quellen geprüft werden.
