; PureBasic 6.50 - SVG elliptical arc to cubic Bezier test
; Standalone proof of concept. Does not modify UseSVGImageModule.pbi.
EnableExplicit

#Window = 0
#Canvas = 0
#CanvasW = 720
#CanvasH = 420

Structure PointD
  X.d
  Y.d
EndStructure

Procedure.d MaxD(A.d, B.d)
  If A > B : ProcedureReturn A : EndIf
  ProcedureReturn B
EndProcedure

Procedure DrawSvgArc(X1.d, Y1.d, RadiusX.d, RadiusY.d, RotationDeg.d, LargeArc.i, Sweep.i, X2.d, Y2.d)
  Protected Phi.d, CosPhi.d, SinPhi.d
  Protected Dx.d, Dy.d, X1p.d, Y1p.d, Lambda.d
  Protected Rx2.d, Ry2.d, Numerator.d, Denominator.d, Factor.d
  Protected Cxp.d, Cyp.d, Cx.d, Cy.d
  Protected Ux.d, Uy.d, Vx.d, Vy.d
  Protected StartAngle.d, DeltaAngle.d, EndAngle.d
  Protected Segments.i, Index.i
  Protected StepAngle.d, K.d, T0.d, T1.d
  Protected P0.PointD, P1.PointD, P2.PointD, P3.PointD
  Protected D0.PointD, D1.PointD
  Protected TempX.d, TempY.d

  RadiusX = Abs(RadiusX)
  RadiusY = Abs(RadiusY)
  If RadiusX = 0 Or RadiusY = 0 Or (X1 = X2 And Y1 = Y2)
    ProcedureReturn
  EndIf

  Phi = RotationDeg * #PI / 180.0
  CosPhi = Cos(Phi)
  SinPhi = Sin(Phi)
  Dx = (X1 - X2) / 2.0
  Dy = (Y1 - Y2) / 2.0
  X1p = CosPhi * Dx + SinPhi * Dy
  Y1p = -SinPhi * Dx + CosPhi * Dy

  Rx2 = RadiusX * RadiusX
  Ry2 = RadiusY * RadiusY
  Lambda = (X1p * X1p) / Rx2 + (Y1p * Y1p) / Ry2
  If Lambda > 1.0
    RadiusX = RadiusX * Sqr(Lambda)
    RadiusY = RadiusY * Sqr(Lambda)
    Rx2 = RadiusX * RadiusX
    Ry2 = RadiusY * RadiusY
  EndIf

  Numerator = Rx2 * Ry2 - Rx2 * Y1p * Y1p - Ry2 * X1p * X1p
  Denominator = Rx2 * Y1p * Y1p + Ry2 * X1p * X1p
  If Denominator = 0
    ProcedureReturn
  EndIf

  Factor = Sqr(MaxD(0, Numerator / Denominator))
  If LargeArc = Sweep : Factor = Factor * -1.0 : EndIf
  Cxp = Factor * (RadiusX * Y1p / RadiusY)
  Cyp = Factor * (-RadiusY * X1p / RadiusX)

  Cx = CosPhi * Cxp - SinPhi * Cyp + (X1 + X2) / 2.0
  Cy = SinPhi * Cxp + CosPhi * Cyp + (Y1 + Y2) / 2.0

  Ux = (X1p - Cxp) / RadiusX
  Uy = (Y1p - Cyp) / RadiusY
  Vx = (-X1p - Cxp) / RadiusX
  Vy = (-Y1p - Cyp) / RadiusY

  ; PureBasic ATan2() uses the parameter order ATan2(X, Y),
  ; unlike the common C/Python atan2(Y, X) convention.
  StartAngle = ATan2(Ux, Uy)
  DeltaAngle = ATan2(Ux * Vx + Uy * Vy, Ux * Vy - Uy * Vx)
  If Sweep = 0 And DeltaAngle > 0 : DeltaAngle = DeltaAngle - 2.0 * #PI : EndIf
  If Sweep <> 0 And DeltaAngle < 0 : DeltaAngle = DeltaAngle + 2.0 * #PI : EndIf

  Segments = Int(Abs(DeltaAngle) / (#PI / 2.0))
  If Segments * (#PI / 2.0) < Abs(DeltaAngle) : Segments = Segments + 1 : EndIf
  If Segments < 1 : Segments = 1 : EndIf
  StepAngle = DeltaAngle / Segments

  For Index = 0 To Segments - 1
    T0 = StartAngle + Index * StepAngle
    T1 = T0 + StepAngle
    K = 4.0 / 3.0 * Tan((T1 - T0) / 4.0)

    ; Ellipse point at T0
    TempX = RadiusX * Cos(T0)
    TempY = RadiusY * Sin(T0)
    P0\X = Cx + CosPhi * TempX - SinPhi * TempY
    P0\Y = Cy + SinPhi * TempX + CosPhi * TempY

    ; Ellipse point at T1
    TempX = RadiusX * Cos(T1)
    TempY = RadiusY * Sin(T1)
    P3\X = Cx + CosPhi * TempX - SinPhi * TempY
    P3\Y = Cy + SinPhi * TempX + CosPhi * TempY

    ; Derivative at T0
    TempX = -RadiusX * Sin(T0)
    TempY = RadiusY * Cos(T0)
    D0\X = CosPhi * TempX - SinPhi * TempY
    D0\Y = SinPhi * TempX + CosPhi * TempY

    ; Derivative at T1
    TempX = -RadiusX * Sin(T1)
    TempY = RadiusY * Cos(T1)
    D1\X = CosPhi * TempX - SinPhi * TempY
    D1\Y = SinPhi * TempX + CosPhi * TempY

    P1\X = P0\X + K * D0\X
    P1\Y = P0\Y + K * D0\Y
    P2\X = P3\X - K * D1\X
    P2\Y = P3\Y - K * D1\Y

    If Index = 0
      MovePathCursor(X1, Y1)
    EndIf
    AddPathCurve(P1\X, P1\Y, P2\X, P2\Y, P3\X, P3\Y)
  Next
EndProcedure

Procedure DrawTest()
  Protected Blue.i = RGBA(40, 126, 225, 255)
  Protected Dark.i = RGBA(70, 70, 70, 255)

  If StartVectorDrawing(CanvasVectorOutput(#Canvas))
    VectorSourceColor(RGBA(248, 248, 248, 255))
    FillVectorOutput()

    ; Absolute SVG A: M 90 120 A 50 50 0 0 1 190 120
    ResetPath()
    VectorSourceColor(Blue)
    DrawSvgArc(90, 120, 50, 50, 0, 0, 1, 190, 120)
    StrokePath(9, #PB_Path_RoundCorner | #PB_Path_RoundEnd)

    ; Relative SVG a: same geometry, translated to the right.
    ResetPath()
    DrawSvgArc(330, 120, 50, 50, 0, 0, 1, 430, 120)
    StrokePath(9, #PB_Path_RoundCorner | #PB_Path_RoundEnd)

    ; Rotated elliptical arc to exercise radii and rotation.
    ResetPath()
    DrawSvgArc(520, 160, 85, 42, 28, 0, 1, 660, 160)
    StrokePath(9, #PB_Path_RoundCorner | #PB_Path_RoundEnd)

    ; Opposite sweep direction.
    ResetPath()
    DrawSvgArc(90, 300, 50, 50, 0, 0, 0, 190, 300)
    StrokePath(9, #PB_Path_RoundCorner | #PB_Path_RoundEnd)

    ResetPath()
    VectorSourceColor(Dark)
    MovePathCursor(90, 205) : AddPathLine(190, 205)
    StrokePath(1)
    ResetPath()
    MovePathCursor(330, 205) : AddPathLine(430, 205)
    StrokePath(1)
    ResetPath()

    StopVectorDrawing()
  EndIf
EndProcedure

Define.i Event

If OpenWindow(#Window, 0, 0, #CanvasW, #CanvasH, "SVG elliptical arc to Bezier - PureBasic 6.50", #PB_Window_SystemMenu | #PB_Window_ScreenCentered)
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
