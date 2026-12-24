; PureBasic 6.50 - SVG smooth cubic command diagnostics
; The GitHub mark test path uses lowercase "s" smooth cubic commands.
; Compare AddPathSegments() with the equivalent explicit AddPathCurve() path.
EnableExplicit

#Window = 0
#Canvas = 0
#CanvasW = 720
#CanvasH = 300

; SVG path fragment based on the GitHub mark regression test:
; M 15 80 c 30 -10 30 -10 40 -25 s 25 -15 35 -5
#SmoothPath$ = "M 70 100 c 30 -10 30 -10 40 -25 s 25 -15 35 -5"

Procedure DrawTest()
  Protected Blue.i = RGBA(40, 126, 225, 255)
  Protected Background.i = RGBA(248, 248, 248, 255)

  If StartVectorDrawing(CanvasVectorOutput(#Canvas))
    VectorSourceColor(Background)
    FillVectorOutput()

    ; Test A: SVG path including relative smooth cubic "s".
    ResetPath()
    AddPathSegments(#SmoothPath$)
    VectorSourceColor(Blue)
    StrokePath(8, #PB_Path_RoundCorner | #PB_Path_RoundEnd)

    ; Test B: same path expanded to explicit cubic control points.
    ; First c: current (70,100), controls (100,90),(100,90), endpoint (110,75).
    ; Following s: reflected first control = (120,60), second=(135,60), end=(145,70).
    ResetPath()
    MovePathCursor(70, 220)
    AddPathCurve(100, 210, 100, 210, 110, 195)
    AddPathCurve(120, 180, 135, 180, 145, 190)
    VectorSourceColor(Blue)
    StrokePath(8, #PB_Path_RoundCorner | #PB_Path_RoundEnd)

    StopVectorDrawing()
  Else
    Debug "FAIL: StartVectorDrawing()"
  EndIf
EndProcedure

Define.i Event
If OpenWindow(#Window, 0, 0, #CanvasW, #CanvasH, "PureBasic 6.50 - SVG smooth cubic diagnostics", #PB_Window_SystemMenu | #PB_Window_ScreenCentered)
  CanvasGadget(#Canvas, 0, 0, #CanvasW, #CanvasH, #PB_Canvas_Border)
  DrawTest()
  Repeat
    Event = WaitWindowEvent()
  Until Event = #PB_Event_CloseWindow
  CloseWindow(#Window)
EndIf

; IDE Options = PureBasic 6.50 (Windows - x64)
; EnableXP
; DPIAware
