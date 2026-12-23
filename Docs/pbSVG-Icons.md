# pbSVG-Icons

Eigenständiges PureBasic-Modul zur nativen Darstellung von SVG-Icons mit VectorDrawing.

## Prototyp 0.1.0

Der erste Machbarkeitstest verwendet die Pfaddaten (SVG-Attribut `d`) direkt. Die Pfade werden mit `AddPathSegments()` an PureBasic VectorDrawing übergeben. Damit wird bewusst noch kein vollständiger SVG/XML-Parser implementiert.

### Dateien

- `Modules/pbSVG-Icons.pbi` – Modul mit Namespace `SVG::`
- `Examples/pbSVG-Icons-Test.pb` – Testfenster mit drei Tabler-Icons

### Öffentliche API

```purebasic
SVG::DrawCanvasPath(Gadget, Path$, Size, Color, StrokeWidth)
SVG::DrawImagePath(Image, Path$, Size, Color, StrokeWidth)
```

Die Icons verwenden ein 24×24-Koordinatensystem. `Size` skaliert die Pfadgeometrie proportional. Die Strichstärke wird ebenfalls im 24×24-Koordinatensystem angegeben.

### Testicons

- player-play
- folder-open
- brand-github

Die Pfaddaten stammen aus dem Tabler-Icons-Projekt (MIT-Lizenz): https://github.com/tabler/tabler-icons

### Voraussetzungen und Grenzen

- Zielplattform des Prototyps: PureBasic 6.50 x64 unter Windows.
- VectorDrawing und `AddPathSegments()` müssen verfügbar sein.
- Der Prototyp prüft die direkte Darstellung von SVG-Pfaddaten. Er lädt noch keine vollständigen SVG-Dateien.
- Noch nicht enthalten: XML-Parsing, automatische Erkennung von SVG-Attributen, mehrfarbige Pfade und Icon-Button-Zustände.
- `AddPathSegments()` dokumentiert SVG-Tiny-Pfadsyntax; nicht unterstützte Pfadbefehle müssen im Praxistest identifiziert werden.

## Testablauf

1. Repository aktualisieren.
2. `Examples/pbSVG-Icons-Test.pb` in PureBasic 6.50 x64 öffnen.
3. Kompilieren und starten.
4. Prüfen, ob alle drei Icons korrekt, vollständig und mit runden Linienenden dargestellt werden.
5. Compiler-Ausgabe und Screenshot zurückmelden.

Die drei Icons prüfen bewusst unterschiedliche Pfadkomplexität, insbesondere die elliptischen Bogenbefehle im Ordner-Icon.
