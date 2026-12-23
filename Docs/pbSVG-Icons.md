# pbSVG-Icons 0.2.2

Eigener SVG-Pfadparser mit stabilisierter Ellipsenbogen-Darstellung für PureBasic VectorDrawing.

Unterstützte Befehle: M/m, L/l, H/h, V/v, C/c, S/s, Q/q, T/t, A/a, Z/z.
Quadratische Kurven werden in kubische Bézierkurven umgesetzt. Elliptische Bögen werden derzeit in kurze Liniensegmente zerlegt, um eine stabile Darstellung sicherzustellen.

API:
- SVG::DrawCanvasPath(Gadget, Path$, Size, Color, StrokeWidth)
- SVG::DrawImagePath(Image, Path$, Size, Color, StrokeWidth)

Testprogramm: Examples/pbSVG-Icons-Test.pb
Ziel: PureBasic 6.50 x64 unter Windows.

Hinweis: Dieser Stand ist ein Testkandidat und muss lokal kompiliert werden. Noch kein vollständiger SVG/XML-Importer.
