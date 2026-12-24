; PureBasic 6.50 final - VectorDrawing path diagnostics
; Compare AddPathSegments() with equivalent direct VectorDrawing commands.
; Run this file independently of the SVG module.

EnableExplicit

#Window = 0
#CanvasSegmentsFill = 0
#CanvasManualFill = 1
#CanvasManualStroke = 2
#CanvasCurveSegments = 3
#CanvasCurveManual = 4
#CanvasRelativeSegments = 5

#PanelW = 230
#PanelH = 205
#CanvasBG = $FFF5F5F5
;#Blue = $00E17E28 interne Konstante

; Closed triangle: absolute M followed by relative lines and close.
#PlayPath$ = "M 7 4 l 0 16 l 13 -8 l -13 -8 z"

; One cubic Bezier curve, absolute and relative variants.
#CurvePath$ = "M 3 12 C 6 2 18 2 21 12"
#RelativeCurvePath$ = "M 3 12 c 3 -10 15 -10 18 0"

Procedure DrawPanel(Canvas.i, Mode.i)
  If StartVectorDrawing(CanvasVectorOutput(Canvas))
    VectorSourceColor(#CanvasBG)
    FillVectorOutput()
    TranslateCoordinates(55, 42)
    ScaleCoordinates(5, 5)

    Select Mode
      Case 0
        AddPathSegments(#PlayPath$)
        VectorSourceColor(#Blue)
        FillPath()
      Case 1
        MovePathCursor(7, 4)
        AddPathLine(0, 16, #PB_Path_Relative)
        AddPathLine(13, -8, #PB_Path_Relative)
        AddPathLine(-13, -8, #PB_Path_Relative)
        ClosePath()
        VectorSourceColor(#Blue)
        FillPath()
      Case 2
        MovePathCursor(7, 4)
        AddPathLine(0, 16, #PB_Path_Relative)
        AddPathLine(13, -8, #PB_Path_Relative)
        AddPathLine(-13, -8, #PB_Path_Relative)
        ClosePath()
        VectorSourceColor(#Blue)
        StrokePath(1.5)
      Case 3
        AddPathSegments(#CurvePath$)
        VectorSourceColor(#Blue)
        StrokePath(1.8)
      Case 4
        MovePathCursor(3, 12)
        AddPathCurve(6, 2, 18, 2, 21, 12)
        VectorSourceColor(#Blue)
        StrokePath(1.8)
      Case 5
        AddPathSegments(#RelativeCurvePath$)
        VectorSourceColor(#Blue)
        StrokePath(1.8)
    EndSelect
    StopVectorDrawing()
  Else
    Debug "FAIL: StartVectorDrawing() Canvas=" + Str(Canvas)
  EndIf
EndProcedure

Procedure AddTestPanel(Canvas.i, X.i, Y.i, Caption.s, Mode.i)
  TextGadget(#PB_Any, X, Y, #PanelW, 24, Caption, #PB_Text_Center)
  CanvasGadget(Canvas, X, Y + 25, #PanelW, #PanelH, #PB_Canvas_Border)
  DrawPanel(Canvas, Mode)
EndProcedure

If OpenWindow(#Window, 0, 0, 710, 510,
              "PureBasic 6.50 - VectorDrawing path diagnostics",
              #PB_Window_SystemMenu | #PB_Window_ScreenCentered)
  AddTestPanel(#CanvasSegmentsFill, 10, 8, "1. AddPathSegments - Fill", 0)
  AddTestPanel(#CanvasManualFill, 240, 8, "2. Manual path - Fill", 1)
  AddTestPanel(#CanvasManualStroke, 470, 8, "3. Manual path - Stroke", 2)
  AddTestPanel(#CanvasCurveSegments, 10, 255, "4. AddPathSegments - Curve", 3)
  AddTestPanel(#CanvasCurveManual, 240, 255, "5. AddPathCurve - Curve", 4)
  AddTestPanel(#CanvasRelativeSegments, 470, 255, "6. Relative SVG curve", 5)

  Debug "VectorDrawing diagnostics started."
  Debug "Compare 1/2 (fill), 4/5 (curve), and 4/6 (absolute/relative curve)."
  Repeat
    Define.i Event = WaitWindowEvent()
  Until Event = #PB_Event_CloseWindow
  CloseWindow(#Window)
EndIf

; IDE Options = PureBasic 6.50 (Windows - x64)
; CursorPosition = 17
; Folding = -
; EnableXP
; DPIAware