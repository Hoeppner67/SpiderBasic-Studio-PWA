; PureBasic 6.50 - GitHub SVG elliptical arc fragment test
; Uses the exact elliptical arc fragments from pbSVG-Icons-Test.pb.
; This isolates SVG 'a' parameter interpretation and current-point sequencing.
EnableExplicit

#Window = 0
#Canvas = 0
#CanvasW = 680
#CanvasH = 300

Procedure.d MaxD(A.d, B.d)
  If A > B : ProcedureReturn A : EndIf
  ProcedureReturn B
EndProcedure

Procedure DrawSvgArc(X1.d, Y1.d, RadiusX.d, RadiusY.d, RotationDeg.d, LargeArc.i, Sweep.i, X2.d, Y2.d)
  Protected Phi.d, CosPhi.d, SinPhi.d, Dx.d, Dy.d, X1p.d, Y1p.d, Lambda.d
  Protected Rx2.d, Ry2.d, Numerator.d, Denominator.d, Factor.d
  Protected Cxp.d, Cyp.d, Cx.d, Cy.d, Ux.d, Uy.d, Vx.d, Vy.d
  Protected StartAngle.d, DeltaAngle.d, Segments.i, Index.i
  Protected StepAngle.d, K.d, T0.d, T1.d
  Protected P0X.d, P0Y.d, P1X.d, P1Y.d, P2X.d, P2Y.d, P3X.d, P3Y.d
  Protected D0X.d, D0Y.d, D1X.d, D1Y.d, TempX.d, TempY.d

  RadiusX = Abs(RadiusX) : RadiusY = Abs(RadiusY)
  If RadiusX = 0 Or RadiusY = 0
    AddPathLine(X2, Y2) : ProcedureReturn
  EndIf
  If X1 = X2 And Y1 = Y2 : ProcedureReturn : EndIf

  Phi = RotationDeg * #PI / 180.0
  CosPhi = Cos(Phi) : SinPhi = Sin(Phi)
  Dx = (X1 - X2) / 2.0 : Dy = (Y1 - Y2) / 2.0
  X1p = CosPhi * Dx + SinPhi * Dy
  Y1p = -SinPhi * Dx + CosPhi * Dy
  Rx2 = RadiusX * RadiusX : Ry2 = RadiusY * RadiusY
  Lambda = X1p * X1p / Rx2 + Y1p * Y1p / Ry2
  If Lambda > 1.0
    RadiusX = RadiusX * Sqr(Lambda) : RadiusY = RadiusY * Sqr(Lambda)
    Rx2 = RadiusX * RadiusX : Ry2 = RadiusY * RadiusY
  EndIf
  Numerator = Rx2 * Ry2 - Rx2 * Y1p * Y1p - Ry2 * X1p * X1p
  Denominator = Rx2 * Y1p * Y1p + Ry2 * X1p * X1p
  If Denominator = 0 : AddPathLine(X2, Y2) : ProcedureReturn : EndIf
  Factor = Numerator / Denominator
  If Factor < 0 : Factor = 0 : EndIf
  Factor = Sqr(Factor)
  If LargeArc = Sweep : Factor = -Factor : EndIf
  Cxp = Factor * (RadiusX * Y1p / RadiusY)
  Cyp = Factor * (-RadiusY * X1p / RadiusX)
  Cx = CosPhi * Cxp - SinPhi * Cyp + (X1 + X2) / 2.0
  Cy = SinPhi * Cxp + CosPhi * Cyp + (Y1 + Y2) / 2.0
  Ux = (X1p - Cxp) / RadiusX : Uy = (Y1p - Cyp) / RadiusY
  Vx = (-X1p - Cxp) / RadiusX : Vy = (-Y1p - Cyp) / RadiusY
  StartAngle = ATan2(Ux, Uy)
  DeltaAngle = ATan2(Ux * Vx + Uy * Vy, Ux * Vy - Uy * Vx)
  If Sweep = 0 And DeltaAngle > 0 : DeltaAngle = DeltaAngle - 2 * #PI : EndIf
  If Sweep <> 0 And DeltaAngle < 0 : DeltaAngle = DeltaAngle + 2 * #PI : EndIf
  Segments = Int(Abs(DeltaAngle) / (#PI / 2))
  If Segments * (#PI / 2) < Abs(DeltaAngle) : Segments = Segments + 1 : EndIf
  If Segments < 1 : Segments = 1 : EndIf
  StepAngle = DeltaAngle / Segments

  For Index = 0 To Segments - 1
    T0 = StartAngle + Index * StepAngle : T1 = T0 + StepAngle
    K = 4.0 / 3.0 * Tan((T1 - T0) / 4.0)
    TempX = RadiusX * Cos(T0) : TempY = RadiusY * Sin(T0)
    P0X = Cx + CosPhi * TempX - SinPhi * TempY
    P0Y = Cy + SinPhi * TempX + CosPhi * TempY
    TempX = RadiusX * Cos(T1) : TempY = RadiusY * Sin(T1)
    P3X = Cx + CosPhi * TempX - SinPhi * TempY
    P3Y = Cy + SinPhi * TempX + CosPhi * TempY
    TempX = -RadiusX * Sin(T0) : TempY = RadiusY * Cos(T0)
    D0X = CosPhi * TempX - SinPhi * TempY : D0Y = SinPhi * TempX + CosPhi * TempY
    TempX = -RadiusX * Sin(T1) : TempY = RadiusY * Cos(T1)
    D1X = CosPhi * TempX - SinPhi * TempY : D1Y = SinPhi * TempX + CosPhi * TempY
    P1X = P0X + K * D0X : P1Y = P0Y + K * D0Y
    P2X = P3X - K * D1X : P2Y = P3Y - K * D1Y
    AddPathCurve(P1X, P1Y, P2X, P2Y, P3X, P3Y)
  Next
EndProcedure

Procedure DrawTest()
  Protected Blue.i = RGBA(40, 126, 225, 255)
  If StartVectorDrawing(CanvasVectorOutput(#Canvas))
    VectorSourceColor(RGBA(248, 248, 248, 255)) : FillVectorOutput()
    VectorSourceColor(Blue)

    ; GitHub path fragment: M 3 16 a 4.6 4.6 0 0 1 1.3 -3.2
    ResetPath()
    MovePathCursor(55, 75)
    DrawSvgArc(55, 75, 4.6 * 9, 4.6 * 9, 0, 0, 1, 55 + 1.3 * 9, 75 - 3.2 * 9)
    StrokePath(8, #PB_Path_RoundCorner | #PB_Path_RoundEnd)

    ; Second fragment from the same GitHub path: a 4.2 4.2 0 0 0 -.1 -3.2
    ResetPath()
    MovePathCursor(270, 75)
    DrawSvgArc(270, 75, 4.2 * 9, 4.2 * 9, 0, 0, 0, 270 - 0.1 * 9, 75 - 3.2 * 9)
    StrokePath(8, #PB_Path_RoundCorner | #PB_Path_RoundEnd)

    ; Third fragment, negative relative x/y endpoint values.
    ResetPath()
    MovePathCursor(485, 75)
    DrawSvgArc(485, 75, 4.2 * 9, 4.2 * 9, 0, 0, 0, 485 - 0.1 * 9, 75 + 3.2 * 9)
    StrokePath(8, #PB_Path_RoundCorner | #PB_Path_RoundEnd)

    StopVectorDrawing()
  EndIf
EndProcedure

Define.i Event
If OpenWindow(#Window, 0, 0, #CanvasW, #CanvasH, "GitHub SVG arc fragments - PureBasic 6.50", #PB_Window_SystemMenu | #PB_Window_ScreenCentered)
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
