; PureBasic 6.50 - complete GitHub SVG path parser prototype
; Standalone test only. Does not modify UseSVGImageModule.pbi.
; Supports the commands used by the GitHub mark:
; M/m, L/l, V/v, C/c, S/s, A/a and Z/z.
EnableExplicit

#Window = 0
#Canvas = 0
#CanvasWidth = 480
#CanvasHeight = 480
#GitHubPath$ = "M9 19c-4.3 1.4 -4.3 -2.5 -6 -3m12 5v-3.5c0 -1 .1 -1.4 -.5 -2c2.8 -.3 5.5 -1.4 5.5 -6a4.6 4.6 0 0 1 -1.3 -3.2a4.2 4.2 0 0 0 -.1 -3.2s-1.1 -.3 -3.5 1.3a12.3 12.3 0 0 0 -6.2 0c-2.4 -1.6 -3.5 -1.3 -3.5 -1.3a4.2 4.2 0 0 0 -.1 3.2a4.6 4.6 0 0 0 -1.3 3.2c0 4.6 2.7 5.7 5.5 6c-.6 .6 -.6 1.2 -.5 2v3.5"

Procedure.i IsCommand(C.s)
  ProcedureReturn Bool(Len(C)=1 And FindString("MmZzLlVvCcSsAa", C)>0)
EndProcedure

Procedure.i IsDigit(C.s)
  ProcedureReturn Bool(C>="0" And C<="9")
EndProcedure

Procedure.i Tokenize(Path.s, Array T.s(1))
  Protected P.i=1, S.i, N.i, L.i=Len(Path), C.s
  While P<=L
    C=Mid(Path,P,1)
    If IsCommand(C)
      N=N+1 : ReDim T(N) : T(N)=C : P=P+1
    ElseIf IsDigit(C) Or C="+" Or C="-" Or C="."
      S=P
      If C="+" Or C="-" : P=P+1 : EndIf
      While P<=L And IsDigit(Mid(Path,P,1)) : P=P+1 : Wend
      If P<=L And Mid(Path,P,1)="."
        P=P+1
        While P<=L And IsDigit(Mid(Path,P,1)) : P=P+1 : Wend
      EndIf
      If P<=L And (Mid(Path,P,1)="e" Or Mid(Path,P,1)="E")
        P=P+1
        If P<=L And (Mid(Path,P,1)="+" Or Mid(Path,P,1)="-") : P=P+1 : EndIf
        While P<=L And IsDigit(Mid(Path,P,1)) : P=P+1 : Wend
      EndIf
      N=N+1 : ReDim T(N) : T(N)=Mid(Path,S,P-S)
    Else
      P=P+1
    EndIf
  Wend
  ProcedureReturn N
EndProcedure

Procedure.i Arity(C.s)
  Select LCase(C)
    Case "m","l": ProcedureReturn 2
    Case "v": ProcedureReturn 1
    Case "c": ProcedureReturn 6
    Case "s": ProcedureReturn 4
    Case "a": ProcedureReturn 7
    Case "z": ProcedureReturn 0
  EndSelect
  ProcedureReturn -1
EndProcedure

Procedure.d MaxD(A.d, B.d)
  If A>B : ProcedureReturn A : EndIf
  ProcedureReturn B
EndProcedure

; Tested SVG endpoint-arc conversion. Adds cubic Bézier segments to
; the currently open VectorDrawing path.
Procedure DrawSvgArc(X1.d, Y1.d, RadiusX.d, RadiusY.d, RotationDeg.d, LargeArc.i, Sweep.i, X2.d, Y2.d)
  Protected Phi.d, CosPhi.d, SinPhi.d, Dx.d, Dy.d, X1p.d, Y1p.d, Lambda.d
  Protected Rx2.d, Ry2.d, Numerator.d, Denominator.d, Factor.d
  Protected Cxp.d, Cyp.d, Cx.d, Cy.d, Ux.d, Uy.d, Vx.d, Vy.d
  Protected StartAngle.d, DeltaAngle.d, Segments.i, Index.i
  Protected StepAngle.d, K.d, T0.d, T1.d, TempX.d, TempY.d
  Protected P0X.d, P0Y.d.d, P3X.d, P3Y.d, D0X.d, D0Y.d, D1X.d, D1Y.d

  RadiusX=Abs(RadiusX) : RadiusY=Abs(RadiusY)
  If RadiusX=0 Or RadiusY=0 Or (X1=X2 And Y1=Y2)
    If X1<>X2 Or Y1<>Y2 : AddPathLine(X2,Y2) : EndIf
    ProcedureReturn
  EndIf

  Phi=RotationDeg*#PI/180.0 : CosPhi=Cos(Phi) : SinPhi=Sin(Phi)
  Dx=(X1-X2)/2.0 : Dy=(Y1-Y2)/2.0
  X1p=CosPhi*Dx+SinPhi*Dy : Y1p=-SinPhi*Dx+CosPhi*Dy
  Rx2=RadiusX*RadiusX : Ry2=RadiusY*RadiusY
  Lambda=(X1p*X1p)/Rx2+(Y1p*Y1p)/Ry2
  If Lambda>1.0
    RadiusX=RadiusX*Sqr(Lambda) : RadiusY=RadiusY*Sqr(Lambda)
    Rx2=RadiusX*RadiusX : Ry2=RadiusY*RadiusY
  EndIf
  Numerator=Rx2*Ry2-Rx2*Y1p*Y1p-Ry2*X1p*X1p
  Denominator=Rx2*Y1p*Y1p+Ry2*X1p*X1p
  If Denominator=0 : AddPathLine(X2,Y2) : ProcedureReturn : EndIf
  Factor=Sqr(MaxD(0,Numerator/Denominator))
  If LargeArc=Sweep : Factor=Factor*-1.0 : EndIf
  Cxp=Factor*(RadiusX*Y1p/RadiusY) : Cyp=Factor*(-RadiusY*X1p/RadiusX)
  Cx=CosPhi*Cxp-SinPhi*Cyp+(X1+X2)/2.0
  Cy=SinPhi*Cxp+CosPhi*Cyp+(Y1+Y2)/2.0
  Ux=(X1p-Cxp)/RadiusX : Uy=(Y1p-Cyp)/RadiusY
  Vx=(-X1p-Cxp)/RadiusX : Vy=(-Y1p-Cyp)/RadiusY

  ; PureBasic ATan2() parameter order is ATan2(X,Y).
  StartAngle=ATan2(Ux,Uy)
  DeltaAngle=ATan2(Ux*Vx+Uy*Vy,Ux*Vy-Uy*Vx)
  If Sweep=0 And DeltaAngle>0 : DeltaAngle=DeltaAngle-2.0*#PI : EndIf
  If Sweep<>0 And DeltaAngle<0 : DeltaAngle=DeltaAngle+2.0*#PI : EndIf
  Segments=Int(Abs(DeltaAngle)/(#PI/2.0))
  If Segments*(#PI/2.0)<Abs(DeltaAngle) : Segments=Segments+1 : EndIf
  If Segments<1 : Segments=1 : EndIf
  StepAngle=DeltaAngle/Segments

  For Index=0 To Segments-1
    T0=StartAngle+Index*StepAngle : T1=T0+StepAngle
    K=4.0/3.0*Tan((T1-T0)/4.0)
    TempX=RadiusX*Cos(T0) : TempY=RadiusY*Sin(T0)
    P0X=Cx+CosPhi*TempX-SinPhi*TempY : P0Y=Cy+SinPhi*TempX+CosPhi*TempY
    TempX=RadiusX*Cos(T1) : TempY=RadiusY*Sin(T1)
    P3X=Cx+CosPhi*TempX-SinPhi*TempY : P3Y=Cy+SinPhi*TempX+CosPhi*TempY
    TempX=-RadiusX*Sin(T0) : TempY=RadiusY*Cos(T0)
    D0X=CosPhi*TempX-SinPhi*TempY : D0Y=SinPhi*TempX+CosPhi*TempY
    TempX=-RadiusX*Sin(T1) : TempY=RadiusY*Cos(T1)
    D1X=CosPhi*TempX-SinPhi*TempY : D1Y=SinPhi*TempX+CosPhi*TempY
    AddPathCurve(P0X+K*D0X,P0Y+K*D0Y,P3X-K*D1X,P3Y-K*D1Y,P3X,P3Y)
  Next
EndProcedure

Procedure.i DrawGitHubPath(Path.s)
  Protected X.d,Y.d,StartX.d,StartY.d
  Protected C1X.d,C1Y.d,C2X.d,C2Y.d,NewX.d,NewY.d
  Protected DX.d,DY.d,RX.d,RY.d,Rotation.d
  Protected Command.s,LowerCommand.s,PreviousCommand.s
  Protected I.i=1,Count.i,Group.i,Params.i,J.i,Relative.i,LargeArc.i,Sweep.i
  Protected PreviousCubicX.d,PreviousCubicY.d,HasPreviousCubic.i
  Dim Tokens.s(0)
  Count=Tokenize(Path,Tokens())
  If Count=0 : Debug "FAIL: no path tokens." : ProcedureReturn #False : EndIf

  While I<=Count
    If IsCommand(Tokens(I))=#False
      Debug "FAIL: unexpected token "+Tokens(I) : ProcedureReturn #False
    EndIf
    Command=Tokens(I) : LowerCommand=LCase(Command) : I=I+1
    Params=Arity(Command)
    If Params<0 : Debug "FAIL: unsupported command "+Command : ProcedureReturn #False : EndIf

    If LowerCommand="z"
      ClosePath()
      X=StartX : Y=StartY : PreviousCommand=Command : HasPreviousCubic=#False
      Continue
    EndIf

    Group=0
    While I<=Count And IsCommand(Tokens(I))=#False
      If I+Params-1>Count : Debug "FAIL: incomplete parameter group for "+Command : ProcedureReturn #False : EndIf
      For J=0 To Params-1
        If IsCommand(Tokens(I+J)) : Debug "FAIL: interrupted parameter group for "+Command : ProcedureReturn #False : EndIf
      Next
      Relative=Bool(Command=LowerCommand)

      Select LowerCommand
        Case "m","l"
          DX=ValD(Tokens(I)) : DY=ValD(Tokens(I+1))
          If Relative : NewX=X+DX : NewY=Y+DY : Else : NewX=DX : NewY=DY : EndIf
          If LowerCommand="m" And Group=0
            MovePathCursor(NewX,NewY) : StartX=NewX : StartY=NewY
          Else
            AddPathLine(NewX,NewY)
          EndIf
          X=NewX : Y=NewY
        Case "v"
          DY=ValD(Tokens(I))
          If Relative : NewY=Y+DY : Else : NewY=DY : EndIf
          AddPathLine(X,NewY) : Y=NewY
        Case "c"
          C1X=ValD(Tokens(I)) : C1Y=ValD(Tokens(I+1))
          C2X=ValD(Tokens(I+2)) : C2Y=ValD(Tokens(I+3))
          NewX=ValD(Tokens(I+4)) : NewY=ValD(Tokens(I+5))
          If Relative
            C1X=C1X+X : C1Y=C1Y+Y : C2X=C2X+X : C2Y=C2Y+Y
            NewX=NewX+X : NewY=NewY+Y
          EndIf
          AddPathCurve(C1X,C1Y,C2X,C2Y,NewX,NewY)
          PreviousCubicX=C2X : PreviousCubicY=C2Y : HasPreviousCubic=#True
          X=NewX : Y=NewY
        Case "s"
          If HasPreviousCubic And (LCase(PreviousCommand)="c" Or LCase(PreviousCommand)="s")
            C1X=2.0*X-PreviousCubicX : C1Y=2.0*Y-PreviousCubicY
          Else
            C1X=X : C1Y=Y
          EndIf
          C2X=ValD(Tokens(I)) : C2Y=ValD(Tokens(I+1))
          NewX=ValD(Tokens(I+2)) : NewY=ValD(Tokens(I+3))
          If Relative
            C2X=C2X+X : C2Y=C2Y+Y : NewX=NewX+X : NewY=NewY+Y
          EndIf
          AddPathCurve(C1X,C1Y,C2X,C2Y,NewX,NewY)
          PreviousCubicX=C2X : PreviousCubicY=C2Y : HasPreviousCubic=#True
          X=NewX : Y=NewY
        Case "a"
          RX=ValD(Tokens(I)) : RY=ValD(Tokens(I+1)) : Rotation=ValD(Tokens(I+2))
          LargeArc=ValD(Tokens(I+3)) : Sweep=ValD(Tokens(I+4))
          NewX=ValD(Tokens(I+5)) : NewY=ValD(Tokens(I+6))
          If Relative : NewX=NewX+X : NewY=NewY+Y : EndIf
          DrawSvgArc(X,Y,RX,RY,Rotation,LargeArc,Sweep,NewX,NewY)
          X=NewX : Y=NewY
      EndSelect

      If LowerCommand<>"c" And LowerCommand<>"s" : HasPreviousCubic=#False : EndIf
      PreviousCommand=Command
      Group=Group+1 : I=I+Params
      If LowerCommand="m"
        If Command="M" : Command="L" : Else : Command="l" : EndIf
        LowerCommand="l" : Params=2
      EndIf
    Wend
    If Group=0 : Debug "FAIL: missing parameters for "+Command : ProcedureReturn #False : EndIf
  Wend
  ProcedureReturn #True
EndProcedure

Procedure DrawTest()
  Protected SourceColor.i=RGBA(40,126,225,255)
  If StartVectorDrawing(CanvasVectorOutput(#Canvas))
    VectorSourceColor(RGBA(248,248,248,255)) : FillVectorOutput()
    TranslateCoordinates(48,48)
    ScaleCoordinates(16,16)
    ResetPath()
    If DrawGitHubPath(#GitHubPath$)
      VectorSourceColor(SourceColor)
      StrokePath(1.8,#PB_Path_RoundCorner|#PB_Path_RoundEnd)
      Debug "PASS: complete GitHub path parsed and drawn."
    Else
      Debug "FAIL: GitHub path parser stopped."
    EndIf
    StopVectorDrawing()
  Else
    Debug "FAIL: StartVectorDrawing()"
  EndIf
EndProcedure

If OpenWindow(#Window,0,0,#CanvasWidth,#CanvasHeight,"Complete GitHub SVG path parser test",#PB_Window_SystemMenu|#PB_Window_ScreenCentered)
  CanvasGadget(#Canvas,0,0,#CanvasWidth,#CanvasHeight,#PB_Canvas_Border)
  DrawTest()
  Repeat
  Until WaitWindowEvent()=#PB_Event_CloseWindow
  CloseWindow(#Window)
EndIf

; IDE Options = PureBasic 6.50 (Windows - x64)
; EnableXP
; DPIAware
