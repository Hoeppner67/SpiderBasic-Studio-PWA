; PureBasic 6.50 - UseSVGImageModule elliptical arc regression test
; Exercises SVG A/a commands through the integrated module parser:
; absolute arc, relative arc, rotated ellipse, reverse sweep, unequal radii.
EnableExplicit

XIncludeFile "../Modules/UseSVGImageModule.pbi"

#Window = 0
#Canvas1 = 0
#Canvas2 = 1
#Canvas3 = 2
#Canvas4 = 3
#Canvas5 = 4
#PreviewWidth = 220
#PreviewHeight = 180
#CanvasBackground = $FFF5F5F5

; Each path is deliberately kept in its own SVG document so the module
; parses and renders each case independently, just like a real SVG image.
#SVGAbsolute$ = "<svg xmlns='http://www.w3.org/2000/svg' width='100' height='100' viewBox='0 0 100 100'>" +
                "<path d='M 15 50 A 35 35 0 0 1 85 50' fill='none' stroke='#287EE1' stroke-width='3' stroke-linecap='round' stroke-linejoin='round'/>" +
                "</svg>"

#SVGRelative$ = "<svg xmlns='http://www.w3.org/2000/svg' width='100' height='100' viewBox='0 0 100 100'>" +
                "<path d='M 15 50 a 35 35 0 0 1 70 0' fill='none' stroke='#287EE1' stroke-width='3' stroke-linecap='round' stroke-linejoin='round'/>" +
                "</svg>"

#SVGRotated$ = "<svg xmlns='http://www.w3.org/2000/svg' width='100' height='100' viewBox='0 0 100 100'>" +
               "<path d='M 15 50 A 42 20 35 0 1 85 50' fill='none' stroke='#287EE1' stroke-width='3' stroke-linecap='round' stroke-linejoin='round'/>" +
               "</svg>"

#SVGReverse$ = "<svg xmlns='http://www.w3.org/2000/svg' width='100' height='100' viewBox='0 0 100 100'>" +
               "<path d='M 15 50 A 35 35 0 0 0 85 50' fill='none' stroke='#287EE1' stroke-width='3' stroke-linecap='round' stroke-linejoin='round'/>" +
               "</svg>"

#SVGRadii$ = "<svg xmlns='http://www.w3.org/2000/svg' width='100' height='100' viewBox='0 0 100 100'>" +
             "<path d='M 15 50 A 42 16 0 0 1 85 50' fill='none' stroke='#287EE1' stroke-width='3' stroke-linecap='round' stroke-linejoin='round'/>" +
             "</svg>"

Procedure DrawPreview(Canvas.i, Image.i)
  If StartVectorDrawing(CanvasVectorOutput(Canvas))
    VectorSourceColor(#CanvasBackground)
    FillVectorOutput()
    SVG::DrawVector(Image, #PreviewWidth, #PreviewHeight, SVG::#Proportional | SVG::#CenterImage)
    StopVectorDrawing()
  Else
    Debug "FAIL: StartVectorDrawing() für Canvas " + Str(Canvas)
  EndIf
EndProcedure

Procedure AddPreview(Canvas.i, X.i, Y.i, Caption.s, Image.i)
  TextGadget(#PB_Any, X, Y, #PreviewWidth, 22, Caption, #PB_Text_Center)
  CanvasGadget(Canvas, X, Y + 24, #PreviewWidth, #PreviewHeight, #PB_Canvas_Border)
  DrawPreview(Canvas, Image)
EndProcedure

Define.i ImageAbsolute, ImageRelative, ImageRotated, ImageReverse, ImageRadii
Define.i Event

ImageAbsolute = SVG::CatchString(#PB_Any, #SVGAbsolute$, SVG::#CreateNoImage)
ImageRelative = SVG::CatchString(#PB_Any, #SVGRelative$, SVG::#CreateNoImage)
ImageRotated  = SVG::CatchString(#PB_Any, #SVGRotated$, SVG::#CreateNoImage)
ImageReverse  = SVG::CatchString(#PB_Any, #SVGReverse$, SVG::#CreateNoImage)
ImageRadii     = SVG::CatchString(#PB_Any, #SVGRadii$, SVG::#CreateNoImage)

If ImageAbsolute = 0 Or ImageRelative = 0 Or ImageRotated = 0 Or ImageReverse = 0 Or ImageRadii = 0
  Debug "FAIL: one or more SVG::CatchString() calls failed."
  End
EndIf

If OpenWindow(#Window, 0, 0, 700, 470, "SVG module - elliptical arc regression test", #PB_Window_SystemMenu | #PB_Window_ScreenCentered)
  AddPreview(#Canvas1, 10, 10, "Absolute A command", ImageAbsolute)
  AddPreview(#Canvas2, 240, 10, "Relative a command", ImageRelative)
  AddPreview(#Canvas3, 470, 10, "Rotated ellipse", ImageRotated)
  AddPreview(#Canvas4, 125, 245, "Reverse sweep", ImageReverse)
  AddPreview(#Canvas5, 355, 245, "Unequal radii", ImageRadii)

  Debug "SVG arc regression test: all five SVG documents loaded and rendered."
  Debug "Check that each arc is continuous, correctly curved and correctly oriented."

  Repeat
    Event = WaitWindowEvent()
  Until Event = #PB_Event_CloseWindow

  CloseWindow(#Window)
EndIf

; IDE Options = PureBasic 6.50 (Windows - x64)
; EnableXP
; DPIAware
