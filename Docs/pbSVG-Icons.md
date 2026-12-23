# pbSVG-Icons 0.2.0

Erster eigener SVG-Pfadparser für PureBasic VectorDrawing.

Unterstützte Befehle: M/m, L/l, H/h, V/v, C/c, S/s, Q/q, T/t, A/a, Z/z.
Quadratische Kurven und elliptische Bögen werden in kubische Bézierkurven umgesetzt.

API:
- SVG::DrawCanvasPath(Gadget, Path$, Size, Color, StrokeWidth)
- SVG::DrawImagePath(Image, Path$, Size, Color, StrokeWidth)

Testprogramm: Examples/pbSVG-Icons-Test.pb
Ziel: PureBasic 6.50 x64 unter Windows.

Hinweis: Dieser Stand ist ein Testkandidat und muss lokal kompiliert werden. Noch kein vollständiger SVG/XML-Importer.
