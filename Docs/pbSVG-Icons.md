# pbSVG-Icons 0.3.0

Eigener SVG-Pfadparser mit stabilisierter Ellipsenbogen-Darstellung für PureBasic VectorDrawing.

Unterstützte Befehle: M/m, L/l, H/h, V/v, C/c, S/s, Q/q, T/t, A/a, Z/z.
Quadratische Kurven werden in kubische Bézierkurven umgesetzt. Elliptische Bögen werden derzeit in kurze Liniensegmente zerlegt, um eine stabile Darstellung sicherzustellen.

Darstellung:
- Icons werden proportional skaliert und innerhalb des Canvas/Bildes zentriert.
- Die gewünschte Icongröße wird durch Size in Ausgabepixeln angegeben.
- Die Strichstärke wird mit dem Iconmaßstab skaliert.

API:
- SVG::DrawCanvasPath(Gadget, Path$, Size, Color, StrokeWidth) – bisherige Kontur-API, kompatibel.
- SVG::DrawImagePath(Image, Path$, Size, Color, StrokeWidth) – bisherige Kontur-API, kompatibel.
- SVG::DrawCanvasPathEx(Gadget, Path$, Size, FillEnabled, FillColor, StrokeEnabled, StrokeColor, StrokeWidth)
- SVG::DrawImagePathEx(Image, Path$, Size, FillEnabled, FillColor, StrokeEnabled, StrokeColor, StrokeWidth)

Die Ex-Funktionen unterstützen Füllung und Kontur unabhängig voneinander. Die übergebenen Farben dienen zugleich als expliziter Ersatz für SVG currentColor. Für reine Konturicons FillEnabled=#False und StrokeEnabled=#True setzen; für gefüllte Icons entsprechend FillEnabled=#True.

Testprogramm: Examples/pbSVG-Icons-Test.pb
Ziel: PureBasic 6.50 x64 unter Windows.

Hinweis: Dieser Stand ist ein Testkandidat und muss lokal kompiliert werden. Noch kein vollständiger SVG/XML-Importer.
