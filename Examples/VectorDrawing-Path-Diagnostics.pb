; PureBasic 6.50 final - VectorDrawing path diagnostics
; The basic AddPathSegments drawing follows the user's verified working example.
; This test compares SVG path syntax and direct VectorDrawing commands.

EnableExplicit

#Window = 0
#CanvasSegmentsFill = 0
#CanvasManualFill = 1
#CanvasManualStroke = 2
#CanvasCurveSegments = 3
#CanvasCurveManual = 4
#CanvasRelativeSegments = 5
#CanvasArcAbsolute = 6
#CanvasArcRelative = 7
#CanvasArcManual = 8

#PanelW = 230
#PanelH = 205

; VectorSourceColor() receives RGBA() directly in each drawing case.

; Uppercase absolute commands, matching the syntax in the known-working test.
#PlayPathAbsolute$ = "M 90 62 L 90 142 L 155 102 Z"

; Same triangle expressed with lowercase relative commands.
#PlayPathRelative$ = "M 90 62 l 0 80 l 65 -40 l -65 -40 z"

; Cubic curve in absolute and relative SVG syntax.
#CurvePathAbsolute$ = "M 70 102 C 85 52 145 52 160 102"
#CurvePathRelative$ = "M 70 102 c 15 -50 75 -50 90 0"

; Elliptical arc in absolute and relative SVG syntax.
#ArcPathAbsolute$ = "M 50 120 A 50 50 0 0 1 150 120"
#ArcPathRelative$ = "M 50 120 a 50 50 0 0 1 100 0"

Procedure DrawPanel(Canvas.i, Mode.i)
  Protected DrawColor.i
  Protected BackgroundColor.i

  If StartVectorDrawing(CanvasVectorOutput(Canvas))
    DrawColor = RGBA(40, 126, 225, 255)
    BackgroundColor = RGBA(245, 245, 245, 255)
    VectorSourceColor(BackgroundColor)
    FillVectorOutput()

    Select Mode
      Case 0 ; Known-working uppercase path, filled
        AddPathSegments(#PlayPathAbsolute$)
        VectorSourceColor(DrawColor)
        FillPath()

      Case 1 ; Same uppercase geometry, manual path commands
        MovePathCursor(90, 62)
        AddPathLine(90, 142)
        AddPathLine(155, 102)
        ClosePath()
        VectorSourceColor(DrawColor)
        FillPath()

      Case 2 ; Same path, outlined
        AddPathSegments(#PlayPathAbsolute$)
        VectorSourceColor(DrawColor)
        StrokePath(7, #PB_Path_RoundCorner)

      Case 3 ; Absolute cubic curve through AddPathSegments
        AddPathSegments(#CurvePathAbsolute$)
        VectorSourceColor(DrawColor)
        StrokePath(9, #PB_Path_RoundCorner)

      Case 4 ; Same absolute cubic curve through AddPathCurve
        MovePathCursor(70, 102)
        AddPathCurve(85, 52, 145, 52, 160, 102)
        VectorSourceColor(DrawColor)
        StrokePath(9, #PB_Path_RoundCorner)

      Case 5 ; Relative cubic curve through AddPathSegments
        AddPathSegments(#CurvePathRelative$)
        VectorSourceColor(DrawColor)
        StrokePath(9, #PB_Path_RoundCorner)

      Case 6 ; Absolute elliptical arc through AddPathSegments
        AddPathSegments(#ArcPathAbsolute$)
        VectorSourceColor(DrawColor)
        StrokePath(9, #PB_Path_RoundCorner)

      Case 7 ; Relative elliptical arc through AddPathSegments
        AddPathSegments(#ArcPathRelative$)
        VectorSourceColor(DrawColor)
        StrokePath(9, #PB_Path_RoundCorner)

      Case 8 ; Approximation of the same arc using a cubic Bezier curve
        MovePathCursor(50, 120)
        AddPathCurve(50, 187, 150, 187, 150, 120)
        VectorSourceColor(DrawColor)
        StrokePath(9, #PB_Path_RoundCorner)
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

If OpenWindow(#Window, 0, 0, 710, 755,
              "PureBasic 6.50 - VectorDrawing path diagnostics",
              #PB_Window_SystemMenu | #PB_Window_ScreenCentered)
  AddTestPanel(#CanvasSegmentsFill, 10, 8, "1. AddPathSegments - Fill", 0)
  AddTestPanel(#CanvasManualFill, 240, 8, "2. Manual path - Fill", 1)
  AddTestPanel(#CanvasManualStroke, 470, 8, "3. AddPathSegments - Stroke", 2)
  AddTestPanel(#CanvasCurveSegments, 10, 255, "4. Absolute SVG curve", 3)
  AddTestPanel(#CanvasCurveManual, 240, 255, "5. Manual Bezier curve", 4)
  AddTestPanel(#CanvasRelativeSegments, 470, 255, "6. Relative SVG curve", 5)
  AddTestPanel(#CanvasArcAbsolute, 10, 502, "7. Absolute SVG arc (A)", 6)
  AddTestPanel(#CanvasArcRelative, 240, 502, "8. Relative SVG arc (a)", 7)
  AddTestPanel(#CanvasArcManual, 470, 502, "9. Manual Bezier reference", 8)

  Debug "VectorDrawing diagnostics started."
  Debug "Compare 1/2 (path/fill), 4/5 (curve), 4/6 (absolute/relative), and 7/8/9 (arc)."

  Repeat
    Define.i Event = WaitWindowEvent()
  Until Event = #PB_Event_CloseWindow
  CloseWindow(#Window)
EndIf

; IDE Options = PureBasic 6.50 (Windows - x64)
; EnableXP
; DPIAware
