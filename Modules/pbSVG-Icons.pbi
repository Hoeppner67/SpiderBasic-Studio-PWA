; pbSVG-Icons 0.2.1 - SVG icon path parser
; PureBasic 6.50 x64 / Windows
; Supported: M/m L/l H/h V/v C/c S/s Q/q T/t A/a Z/z
; Icon-oriented path data only. No XML/CSS/filter/transform support.

DeclareModule SVG
  #Version$ = "0.2.1"
  Declare.i DrawCanvasPath(Gadget.i, Path.s, Size.d, Color.i, StrokeWidth.d = 2.0)
  Declare.i DrawImagePath(Image.i, Path.s, Size.d, Color.i, StrokeWidth.d = 2.0)
EndDeclareModule

Module SVG
  EnableExplicit
  Global S.s, P.i, N.i, X.d, Y.d, SX.d, SY.d, CX.d, CY.d, Prev.s

  Procedure Skip()
    Protected c.i
    While P <= N
      c = Asc(Mid(S,P,1))
      If c=32 Or c=9 Or c=10 Or c=13 Or c=44 : P+1 : Else : Break : EndIf
    Wend
  EndProcedure

  Procedure.i IsCmd()
    Protected c.i
    If P>N : ProcedureReturn #False : EndIf
    c=Asc(Mid(S,P,1))
    ProcedureReturn Bool((c>=65 And c<=90) Or (c>=97 And c<=122))
  EndProcedure

  Procedure.d Num(*ok.Integer)
    Protected st.i,c.i,t.s
    Skip() : st=P
    If P<=N
      c=Asc(Mid(S,P,1))
      If c=43 Or c=45 : P+1 : EndIf
    EndIf
    While P<=N
      c=Asc(Mid(S,P,1))
      If (c>=48 And c<=57) Or c=46 : P+1 : Else : Break : EndIf
    Wend
    If P<=N And (Mid(S,P,1)="e" Or Mid(S,P,1)="E")
      P+1
      If P<=N And (Mid(S,P,1)="+" Or Mid(S,P,1)="-") : P+1 : EndIf
      While P<=N And FindString("0123456789",Mid(S,P,1)) : P+1 : Wend
    EndIf
    t=Mid(S,st,P-st)
    If t="" Or t="+" Or t="-" Or t="." : *ok=#False : ProcedureReturn 0 : EndIf
    *ok=#True : ProcedureReturn ValD(t)
  EndProcedure

  Procedure.i Arc(x1.d,y1.d,rx0.d,ry0.d,rot.d,large.i,sweep.i,x2.d,y2.d)
    Protected rx.d=Abs(rx0),ry.d=Abs(ry0),phi.d,cp.d,sp.d,dx.d,dy.d,xp.d,yp.d
    Protected lam.d,numr.d,den.d,k.d,cxp.d,cyp.d,ox.d,oy.d
    Protected ux.d,uy.d,vx.d,vy.d,a0.d,da.d,ArcStep.d,alpha.d,t.d
    Protected qx.d,qy.d,q2x.d,q2y.d,b1x.d,b1y.d,b2x.d,b2y.d,i.i,count.i
    If x1=x2 And y1=y2 : ProcedureReturn #True : EndIf
    If rx=0 Or ry=0 : AddPathLine(x2,y2) : ProcedureReturn #True : EndIf
    phi=rot*#PI/180 : cp=Cos(phi) : sp=Sin(phi)
    dx=(x1-x2)/2 : dy=(y1-y2)/2
    xp=cp*dx+sp*dy : yp=-sp*dx+cp*dy
    lam=xp*xp/(rx*rx)+yp*yp/(ry*ry)
    If lam>1 : rx*Sqr(lam) : ry*Sqr(lam) : EndIf
    numr=rx*rx*ry*ry-rx*rx*yp*yp-ry*ry*xp*xp
    den=rx*rx*yp*yp+ry*ry*xp*xp
    If den=0 : AddPathLine(x2,y2) : ProcedureReturn #True : EndIf
    k=Sqr(Abs(numr/den))
    If large=sweep : k=-k : EndIf
    cxp=k*rx*yp/ry : cyp=-k*ry*xp/rx
    ox=cp*cxp-sp*cyp+(x1+x2)/2 : oy=sp*cxp+cp*cyp+(y1+y2)/2
    ux=(xp-cxp)/rx : uy=(yp-cyp)/ry
    vx=(-xp-cxp)/rx : vy=(-yp-cyp)/ry
    a0=ATan2(uy,ux) : da=ATan2(ux*vy-uy*vx,ux*vx+uy*vy)
    If sweep=0 And da>0 : da-2*#PI : ElseIf sweep And da<0 : da+2*#PI : EndIf
    count=Round(Abs(da)/(#PI/2),#PB_Round_Up) : If count<1 : count=1 : EndIf
    ArcStep=da/count
    For i=0 To count-1
      t=a0+i*ArcStep : alpha=4.0/3.0*Tan(ArcStep/4.0)
      qx=rx*Cos(t) : qy=ry*Sin(t)
      q2x=rx*Cos(t+ArcStep) : q2y=ry*Sin(t+ArcStep)
      b1x=qx-alpha*rx*Sin(t) : b1y=qy+alpha*ry*Cos(t)
      b2x=q2x+alpha*rx*Sin(t+ArcStep) : b2y=q2y-alpha*ry*Cos(t+ArcStep)
      AddPathCurve(ox+cp*b1x-sp*b1y,oy+sp*b1x+cp*b1y,ox+cp*b2x-sp*b2y,oy+sp*b2x+cp*b2y,ox+cp*q2x-sp*q2y,oy+sp*q2x+cp*q2y)
    Next
    ProcedureReturn #True
  EndProcedure

  Procedure.i Parse(Path.s)
    Protected cmd.s,u.s,rel.i,ok.Integer,a.d,b.d,c.d,d.d,e.d,f.d,g.d,h.d
    Protected x1.d,y1.d,x2.d,y2.d,rx.d,ry.d,rot.d,la.i,sw.i
    S=Path : N=Len(S) : P=1 : X=0 : Y=0 : SX=0 : SY=0 : CX=0 : CY=0 : Prev="" : cmd=""
    While P<=N
      Skip() : If P>N : Break : EndIf
      If IsCmd() : cmd=Mid(S,P,1) : P+1 : ElseIf cmd="" : ProcedureReturn #False : EndIf
      u=UCase(cmd) : rel=Bool(cmd<>u)
      Select u
        Case "Z"
          ClosePath() : X=SX : Y=SY : Prev="Z" : cmd=""
        Case "M","L"
          a=Num(@ok) : If Not ok : ProcedureReturn #False : EndIf
          b=Num(@ok) : If Not ok : ProcedureReturn #False : EndIf
          If rel : a+X : b+Y : EndIf
          If u="M" : MovePathCursor(a,b) : SX=a : SY=b : cmd="l" : Else : AddPathLine(a,b) : EndIf
          X=a : Y=b : Prev=u
        Case "H"
          a=Num(@ok) : If Not ok : ProcedureReturn #False : EndIf
          If rel : a+X : EndIf : AddPathLine(a,Y) : X=a : Prev=u
        Case "V"
          a=Num(@ok) : If Not ok : ProcedureReturn #False : EndIf
          If rel : a+Y : EndIf : AddPathLine(X,a) : Y=a : Prev=u
        Case "C"
          a=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          b=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          c=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          d=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          e=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          f=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          If rel : a+X:b+Y:c+X:d+Y:e+X:f+Y : EndIf
          AddPathCurve(a,b,c,d,e,f) : CX=c : CY=d : X=e : Y=f : Prev=u
        Case "S"
          a=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          b=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          c=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          d=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          If rel : a+X:b+Y:c+X:d+Y : EndIf
          If Prev="C" Or Prev="S" : x1=2*X-CX:y1=2*Y-CY : Else : x1=X:y1=Y : EndIf
          AddPathCurve(x1,y1,a,b,c,d) : CX=a : CY=b : X=c : Y=d : Prev=u
        Case "Q","T"
          If u="Q"
            a=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
            b=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
            c=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
            d=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
            If rel : a+X:b+Y:c+X:d+Y : EndIf
          Else
            If Prev="Q" Or Prev="T" : a=2*X-CX:b=2*Y-CY : Else : a=X:b=Y : EndIf
            c=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
            d=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
            If rel : c+X:d+Y : EndIf
          EndIf
          AddPathCurve(X+2.0/3.0*(a-X),Y+2.0/3.0*(b-Y),c+2.0/3.0*(a-c),d+2.0/3.0*(b-d),c,d)
          CX=a : CY=b : X=c : Y=d : Prev=u
        Case "A"
          rx=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          ry=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          rot=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          a=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          b=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          c=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          d=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          la=Bool(a<>0) : sw=Bool(b<>0)
          If rel : c+X : d+Y : EndIf
          Arc(X,Y,rx,ry,rot,la,sw,c,d) : X=c : Y=d : Prev=u
        Default
          ProcedureReturn #False
      EndSelect
    Wend
    ProcedureReturn #True
  EndProcedure

  Procedure.i Render(out.i,canvas.i,path.s,size.d,color.i,width.d)
    Protected ok.i
    If size<=0 Or width<=0 Or path="" : ProcedureReturn #False : EndIf
    If canvas
      If Not IsGadget(out) : ProcedureReturn #False : EndIf
      If Not StartVectorDrawing(CanvasVectorOutput(out)) : ProcedureReturn #False : EndIf
    Else
      If Not IsImage(out) : ProcedureReturn #False : EndIf
      If Not StartVectorDrawing(ImageVectorOutput(out)) : ProcedureReturn #False : EndIf
    EndIf
    ScaleCoordinates(size/24.0,size/24.0)
    ok=Parse(path)
    If ok : VectorSourceColor(color) : StrokePath(width,#PB_Path_RoundCorner|#PB_Path_RoundEnd) : EndIf
    StopVectorDrawing()
    ProcedureReturn ok
  EndProcedure

  Procedure.i DrawCanvasPath(Gadget.i,Path.s,Size.d,Color.i,StrokeWidth.d = 2.0)
    ProcedureReturn Render(Gadget,#True,Path,Size,Color,StrokeWidth)
  EndProcedure
  Procedure.i DrawImagePath(Image.i,Path.s,Size.d,Color.i,StrokeWidth.d = 2.0)
    ProcedureReturn Render(Image,#False,Path,Size,Color,StrokeWidth)
  EndProcedure
EndModule

; IDE Options = PureBasic 6.50 (Windows - x86)
; CursorPosition = 180
; FirstLine = 144
; Folding = --
; EnableXP
; DPIAware