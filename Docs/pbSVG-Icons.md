# pbSVG-Icons 0.5.0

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


## IconButton (neu in 0.5.0)

`SVG::IconButton(...)` erzeugt ein natives CanvasGadget als Icon-Button. Das Gadget verwaltet Normal-, Hover-, gedrückten und Disabled-Zustand selbst. Der Tooltip wird über `GadgetToolTip()` gesetzt.

Beispiel:

```purebasic
Button = SVG::IconButton(20, 20, 36, 36, IconPath$, 22, IconColor, BackColor, HoverColor, PressedColor, DisabledColor, "GitHub")
SVG::SetIconButtonEnabled(Button, #False)
```

Parameter von IconButton:
- Position und Größe: X, Y, Width, Height
- Icon: Path$, IconSize, IconColor. IconSize=0 aktiviert automatische Anpassung (100 % der kleineren Buttonseite).
- Hintergrund: BackColor, HoverBackColor, PressedBackColor
- DisabledIconColor und optional Tooltip$

Der Rückgabewert ist die Gadget-ID oder -1 bei einem Fehler. Klicks werden wie bei einem normalen Gadget über `#PB_Event_Gadget` und `#PB_EventType_LeftClick` im Anwendungs-Eventloop verarbeitet. `SetIconButtonEnabled()` schaltet den Disabled-Zustand um.

Hinweis: Der IconButton ist derzeit ein erster Canvas-basierter Prototyp. Tastaturbedienung, Fokusdarstellung, individuelle Rahmen und dynamische Farbänderungen sind noch nicht enthalten.


## Automatische Pfadanpassung (0.5.0)

Die Zeichenroutine ermittelt vor dem Rendern in einem Messdurchlauf die Grenzen des SVG-Pfads. Anschließend wird die Geometrie proportional in die verfügbare Fläche skaliert und zentriert. Damit werden ViewBox-Leerflächen bei der Größenanpassung nicht mehr pauschal mitgerechnet. Bézier-Kontrollpunkte werden konservativ in die Begrenzung einbezogen; dadurch kann bei stark gekrümmten Pfaden etwas zusätzlicher Innenabstand entstehen.
