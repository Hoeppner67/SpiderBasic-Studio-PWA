; UseSVGImageModule - SVG rendering regression test
; Checks:
;   - proportional scaling at 36x30, 64x64 and 96x96
;   - centering and viewBox handling
;   - straight path segments and cubic curves
;   - repeated rendering of one parsed SVG at different sizes
EnableExplicit

XIncludeFile "../Modules/UseSVGImageModule.pbi"

#Window = 0
#CanvasPlay36 = 0
#CanvasPlay64 = 1
#CanvasPlay96 = 2
#CanvasCurve36 = 3
#CanvasCurve64 = 4
#CanvasCurve96 = 5

#PreviewSize = 120
#CanvasBackground = $FFF5F5F5
#IconColor        = $00E17E28

; Play: straight line segments, deliberately asymmetric viewBox origin
; to check that viewBox offsets are handled correctly.
#PlaySVG$ = "<svg xmlns='http://www.w3.org/2000/svg' wid th='24' height='24' viewBox='2 2 20 20'>" +
            "<path d='M7 4v16l13 -8z' fill='#287EE1'/>" +
            "</svg>"

; GitHub mark: cubic Bézier curves and multiple sub-paths.
#CurveSVG$ = "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'>" +
             "<path d='M9 19c-4.3 1.4 -4.3 -2.5 -6 -3m12 5v-3.5c0 -1 .1 -1.4 -.5 -2c2.8 -.3 5.5 -1.4 5.5 -6a4.6 4.6 0 0 0 -1.3 -3.2a4.2 4.2 0 0 0 -.1 -3.2s-1.1 -.3 -3.5 1.3a12.3 12.3 0 0 0 -6.2 0c-2.4 -1.6 -3.5 -1.3 -3.5 -1.3a4.2 4.2 0 0 0 -.1 3.2a4.6 4.6 0 0 0 -1.3 3.2c0 4.6 2.7 5.7 5.5 6c-.6 .6 -.6 1.2 -.5 2v3.5' fill='none' stroke='#287EE1' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'/>" +
             "</svg>"

Procedure DrawPreview(Canvas.i, SVGImage.i, Width.d, Height.d)
  If StartVectorDrawing(CanvasVectorOutput(Canvas))
    VectorSourceColor(#CanvasBackground)
    FillVectorOutput()

    ; Center the requested SVG viewport in the preview canvas.
    TranslateCoordinates((#PreviewSize - Width) / 2, (#PreviewSize - Height) / 2)
    SVG::DrawVector(SVGImage, Width, Height, SVG::#Proportional | SVG::#CenterImage)

    StopVectorDrawing()
  Else
    Debug "FAIL: StartVectorDrawing() für Canvas " + Str(Canvas)
  EndIf
EndProcedure

Procedure AddPreview(Canvas.i, X.i, Y.i, Caption.s, SVGImage.i, Width.d, Height.d)
  TextGadget(#PB_Any, X, Y, #PreviewSize, 20, Caption, #PB_Text_Center)
  CanvasGadget(Canvas, X, Y + 22, #PreviewSize, #PreviewSize, #PB_Canvas_Border)
  DrawPreview(Canvas, SVGImage, Width, Height)
EndProcedure

Define.i PlayImage, CurveImage

; #CreateNoImage is intentional: the SVG stays parsed in the module and is
; rendered directly into each CanvasVectorOutput at the requested dimensions.
PlayImage  = SVG::CatchString(#PB_Any, #PlaySVG$,  SVG::#CreateNoImage)
CurveImage = SVG::CatchString(#PB_Any, #CurveSVG$, SVG::#CreateNoImage)

If PlayImage = 0 Or CurveImage = 0
  Debug "FAIL: SVG::CatchString()"
  End
EndIf



If OpenWindow(#Window, 0, 0, 430, 330, "SVG rendering regression test", #PB_Window_SystemMenu | #PB_Window_ScreenCentered)
  AddPreview(#CanvasPlay36, 10, 10, "Play 36 x 30", PlayImage, 36, 30)
  AddPreview(#CanvasPlay64, 150, 10, "Play 64 x 64", PlayImage, 64, 64)
  AddPreview(#CanvasPlay96, 290, 10, "Play 96 x 96", PlayImage, 96, 96)

  AddPreview(#CanvasCurve36, 10, 165, "Curves 36 x 30", CurveImage, 36, 30)
  AddPreview(#CanvasCurve64, 150, 165, "Curves 64 x 64", CurveImage, 64, 64)
  AddPreview(#CanvasCurve96, 290, 165, "Curves 96 x 96", CurveImage, 96, 96)

  Debug "SVG regression test: previews rendered. Check scaling, centering, viewBox offset and curves."

  Repeat
    Define.i Event = WaitWindowEvent()
  Until Event = #PB_Event_CloseWindow

  CloseWindow(#Window)
EndIf

; IDE Options = PureBasic 6.50 (Windows - x64)
; CursorPosition = 61
; FirstLine = 3
; Folding = -
; EnableXP
; DPIAware