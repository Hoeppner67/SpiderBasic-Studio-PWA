; pbSVG-Icons 0.5.2 - direct path-coordinate mapping
; PureBasic 6.50 x64 / Windows
; Supported: M/m L/l H/h V/v C/c S/s Q/q T/t A/a Z/z
; Icon-oriented path data only. No XML/CSS/filter/transform support.

DeclareModule SVG
  #Version$ = "0.5.2"
  Declare.i DrawCanvasPath(Gadget.i, Path.s, Size.d, Color.i, StrokeWidth.d = 2.0)
  Declare.i DrawImagePath(Image.i, Path.s, Size.d, Color.i, StrokeWidth.d = 2.0)
  ; Extended API: independently enable fill and stroke. Color arguments are used as currentColor.
  Declare.i DrawCanvasPathEx(Gadget.i, Path.s, Size.d, FillEnabled.i, FillColor.i, StrokeEnabled.i, StrokeColor.i, StrokeWidth.d = 2.0)
  Declare.i DrawImagePathEx(Image.i, Path.s, Size.d, FillEnabled.i, FillColor.i, StrokeEnabled.i, StrokeColor.i, StrokeWidth.d = 2.0)
  ; Canvas-based icon button. Use EventGadget() in the normal PB event loop to identify clicks.
  Declare.i IconButton(X.i, Y.i, Width.i, Height.i, Path.s, IconSize.d, IconColor.i, BackColor.i, HoverBackColor.i, PressedBackColor.i, DisabledIconColor.i, Tooltip.s = "")
  Declare.i SetIconButtonEnabled(Gadget.i, Enabled.i)
EndDeclareModule

Module SVG
  EnableExplicit

  Structure IconButtonData
    Path.s
    IconSize.d
    IconColor.i
    DisabledIconColor.i
    BackColor.i
    HoverBackColor.i
    PressedBackColor.i
    Enabled.i
    Hover.i
    Pressed.i
  EndStructure

  Global NewMap IconButtons.IconButtonData()
  Global S.s, P.i, N.i, X.d, Y.d, SX.d, SY.d, CX.d, CY.d, Prev.s
  Global MeasureOnly.i, BoundsValid.i, MinX.d, MinY.d, MaxX.d, MaxY.d
  Global PathScale.d, OutputCenterX.d, OutputCenterY.d

  Procedure.d MapX(px.d)
    ProcedureReturn (px-(MinX+MaxX)/2.0)*PathScale+OutputCenterX
  EndProcedure
  Procedure.d MapY(py.d)
    ProcedureReturn (py-(MinY+MaxY)/2.0)*PathScale+OutputCenterY
  EndProcedure

  Procedure TrackPoint(px.d,py.d)
    If MeasureOnly=#False : ProcedureReturn : EndIf
    If BoundsValid=#False
      MinX=px : MaxX=px : MinY=py : MaxY=py : BoundsValid=#True
    Else
      If px<MinX : MinX=px : EndIf
      If px>MaxX : MaxX=px : EndIf
      If py<MinY : MinY=py : EndIf
      If py>MaxY : MaxY=py : EndIf
    EndIf
  EndProcedure

  Procedure PathMove(px.d,py.d)
    TrackPoint(px,py)
    If MeasureOnly=#False : MovePathCursor(MapX(px),MapY(py)) : EndIf
  EndProcedure
  Procedure PathLine(px.d,py.d)
    TrackPoint(px,py)
    If MeasureOnly=#False : AddPathLine(MapX(px),MapY(py)) : EndIf
  EndProcedure
  Procedure PathCurve(x1.d,y1.d,x2.d,y2.d,px.d,py.d)
    TrackPoint(x1,y1) : TrackPoint(x2,y2) : TrackPoint(px,py)
    If MeasureOnly=#False : AddPathCurve(MapX(x1),MapY(y1),MapX(x2),MapY(y2),MapX(px),MapY(py)) : EndIf
  EndProcedure
  Procedure PathClose()
    If MeasureOnly=#False : ClosePath() : EndIf
  EndProcedure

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

  Procedure.d Angle2(y.d,x.d)
    If x>0
      ProcedureReturn ATan(y/x)
    ElseIf x<0 And y>=0
      ProcedureReturn ATan(y/x)+#PI
    ElseIf x<0 And y<0
      ProcedureReturn ATan(y/x)-#PI
    ElseIf y>0
      ProcedureReturn #PI/2
    ElseIf y<0
      ProcedureReturn -#PI/2
    EndIf
    ProcedureReturn 0
  EndProcedure

  Procedure.i Arc(x1.d,y1.d,rx0.d,ry0.d,rot.d,large.i,sweep.i,x2.d,y2.d)
    ; SVG endpoint arc conversion. Sample the ellipse into short native line segments.
    ; This avoids backend-dependent cubic-curve behavior for very small/rotated arcs.
    Protected rx.d=Abs(rx0),ry.d=Abs(ry0),phi.d,cp.d,sp.d,dx.d,dy.d,xp.d,yp.d
    Protected lam.d,numr.d,den.d,k.d,cxp.d,cyp.d,ox.d,oy.d
    Protected ux.d,uy.d,vx.d,vy.d,a0.d,da.d,ArcStep.d,ang.d
    Protected px.d,py.d,i.i,count.i
    If x1=x2 And y1=y2 : ProcedureReturn #True : EndIf
    If rx=0 Or ry=0 : PathLine(x2,y2) : ProcedureReturn #True : EndIf

    phi=rot*#PI/180 : cp=Cos(phi) : sp=Sin(phi)
    dx=(x1-x2)/2 : dy=(y1-y2)/2
    xp=cp*dx+sp*dy : yp=-sp*dx+cp*dy

    lam=xp*xp/(rx*rx)+yp*yp/(ry*ry)
    If lam>1
      rx=rx*Sqr(lam)
      ry=ry*Sqr(lam)
    EndIf

    numr=rx*rx*ry*ry-rx*rx*yp*yp-ry*ry*xp*xp
    den=rx*rx*yp*yp+ry*ry*xp*xp
    If den=0 : PathLine(x2,y2) : ProcedureReturn #True : EndIf

    k=Sqr(Abs(numr/den))
    If large=sweep : k=-k : EndIf
    cxp=k*rx*yp/ry
    cyp=-k*ry*xp/rx
    ox=cp*cxp-sp*cyp+(x1+x2)/2
    oy=sp*cxp+cp*cyp+(y1+y2)/2

    ux=(xp-cxp)/rx : uy=(yp-cyp)/ry
    vx=(-xp-cxp)/rx : vy=(-yp-cyp)/ry
    a0=Angle2(uy,ux)
    da=Angle2(ux*vy-uy*vx,ux*vx+uy*vy)

    If sweep=0 And da>0
      da-2*#PI
    ElseIf sweep<>0 And da<0
      da+2*#PI
    EndIf

    ; Maximum angular increment of 10 degrees keeps the outline smooth at icon size.
    count=Round(Abs(da)/(#PI/18),#PB_Round_Up)
    If count<1 : count=1 : EndIf
    ArcStep=da/count

    For i=1 To count
      ang=a0+i*ArcStep
      px=ox+cp*rx*Cos(ang)-sp*ry*Sin(ang)
      py=oy+sp*rx*Cos(ang)+cp*ry*Sin(ang)
      If i=count : px=x2 : py=y2 : EndIf
      PathLine(px,py)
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
          PathClose() : X=SX : Y=SY : Prev="Z" : cmd=""
        Case "M","L"
          a=Num(@ok) : If Not ok : ProcedureReturn #False : EndIf
          b=Num(@ok) : If Not ok : ProcedureReturn #False : EndIf
          If rel : a+X : b+Y : EndIf
          If u="M" : PathMove(a,b) : SX=a : SY=b : cmd="l" : Else : PathLine(a,b) : EndIf
          X=a : Y=b : Prev=u
        Case "H"
          a=Num(@ok) : If Not ok : ProcedureReturn #False : EndIf
          If rel : a+X : EndIf : PathLine(a,Y) : X=a : Prev=u
        Case "V"
          a=Num(@ok) : If Not ok : ProcedureReturn #False : EndIf
          If rel : a+Y : EndIf : PathLine(X,a) : Y=a : Prev=u
        Case "C"
          a=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          b=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          c=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          d=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          e=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          f=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          If rel : a+X:b+Y:c+X:d+Y:e+X:f+Y : EndIf
          PathCurve(a,b,c,d,e,f) : CX=c : CY=d : X=e : Y=f : Prev=u
        Case "S"
          a=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          b=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          c=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          d=Num(@ok):If Not ok:ProcedureReturn #False:EndIf
          If rel : a+X:b+Y:c+X:d+Y : EndIf
          If Prev="C" Or Prev="S" : x1=2*X-CX:y1=2*Y-CY : Else : x1=X:y1=Y : EndIf
          PathCurve(x1,y1,a,b,c,d) : CX=a : CY=b : X=c : Y=d : Prev=u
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
          PathCurve(X+2.0/3.0*(a-X),Y+2.0/3.0*(b-Y),c+2.0/3.0*(a-c),d+2.0/3.0*(b-d),c,d)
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

  Procedure.i Render(out.i,canvas.i,path.s,size.d,fillEnabled.i,fillColor.i,strokeEnabled.i,strokeColor.i,width.d)
    Protected ok.i,outW.d,outH.d,scale.d,offsetX.d,offsetY.d,boundsW.d,boundsH.d,available.d
    Protected fillSourceColor.i,strokeSourceColor.i
    If size<=0 Or path="" : ProcedureReturn #False : EndIf
    If Not fillEnabled And Not strokeEnabled : ProcedureReturn #False : EndIf
    If strokeEnabled And width<=0 : ProcedureReturn #False : EndIf

    If canvas
      If Not IsGadget(out) : ProcedureReturn #False : EndIf
      outW=GadgetWidth(out) : outH=GadgetHeight(out)
      If Not StartVectorDrawing(CanvasVectorOutput(out)) : ProcedureReturn #False : EndIf
    Else
      If Not IsImage(out) : ProcedureReturn #False : EndIf
      outW=ImageWidth(out) : outH=ImageHeight(out)
      If Not StartVectorDrawing(ImageVectorOutput(out)) : ProcedureReturn #False : EndIf
    EndIf

    ; First pass measures actual path extents (including Bezier control points).
    BoundsValid=#False : MeasureOnly=#True
    ok=Parse(path)
    MeasureOnly=#False
    If Not ok Or Not BoundsValid
      StopVectorDrawing()
      ProcedureReturn #False
    EndIf

    boundsW=MaxX-MinX : boundsH=MaxY-MinY
    If boundsW<=0 : boundsW=1 : EndIf
    If boundsH<=0 : boundsH=1 : EndIf

    ; Size is the maximum visible path dimension in output pixels.
    available=size
    If available>outW*0.90 : available=outW*0.90 : EndIf
    If available>outH*0.90 : available=outH*0.90 : EndIf
    If available<=0
      StopVectorDrawing()
      ProcedureReturn #False
    EndIf
    If boundsW>boundsH
      scale=available/boundsW
    Else
      scale=available/boundsH
    EndIf

    ; Map every path coordinate directly into output pixels. This avoids
    ; dependence on VectorDrawing transform-order semantics.
    PathScale=scale
    OutputCenterX=outW/2.0
    OutputCenterY=outH/2.0

    ; Second pass builds the native vector path using the measured mapping.
    BoundsValid=#False : MeasureOnly=#False
    ok=Parse(path)
    If ok
      ; PureBasic VectorDrawing expects an alpha channel. Normalize the
      ; public RGB color arguments to fully opaque RGBA values first.
      If fillEnabled
        fillSourceColor = RGBA(Red(fillColor), Green(fillColor), Blue(fillColor), 255)
        VectorSourceColor(fillSourceColor)
        FillPath()
      EndIf
      If strokeEnabled
        strokeSourceColor = RGBA(Red(strokeColor), Green(strokeColor), Blue(strokeColor), 255)
        VectorSourceColor(strokeSourceColor)
        StrokePath(width*scale,#PB_Path_RoundCorner|#PB_Path_RoundEnd)
      EndIf
    EndIf
    StopVectorDrawing()
    ProcedureReturn ok
  EndProcedure
  Procedure DrawIconButton(Gadget.i)
    Protected key.s,back.i,icon.i,drawSize.d
    key=Str(Gadget)
    
    If FindMapElement(IconButtons(),key)=0 : ProcedureReturn : EndIf

    If IconButtons(key)\Enabled=#False
      back=IconButtons(key)\BackColor
      icon=IconButtons(key)\DisabledIconColor
    ElseIf IconButtons(key)\Pressed
      back=IconButtons(key)\PressedBackColor
      icon=IconButtons(key)\IconColor
    ElseIf IconButtons(key)\Hover
      back=IconButtons(key)\HoverBackColor
      icon=IconButtons(key)\IconColor
    Else
      back=IconButtons(key)\BackColor
      icon=IconButtons(key)\IconColor
    EndIf

    If StartDrawing(CanvasOutput(Gadget))
      Box(0,0,OutputWidth(),OutputHeight(),back)
      StopDrawing()
    EndIf
    drawSize=IconButtons(key)\IconSize
    If drawSize<=0
      drawSize=GadgetWidth(Gadget)
      If GadgetHeight(Gadget)<drawSize : drawSize=GadgetHeight(Gadget) : EndIf
    EndIf
    DrawCanvasPath(Gadget, IconButtons(key)\Path, drawSize, icon, 2.2)
  EndProcedure

  Procedure IconButtonEvent()
    Protected gadget.i,etype.i,key.s
    
    gadget=EventGadget()
    etype=EventType()
    key=Str(gadget)
    
    If FindMapElement(IconButtons(),key)=0 : ProcedureReturn : EndIf

    Select etype
      Case #PB_EventType_MouseEnter
        IconButtons(key)\Hover=#True
      Case #PB_EventType_MouseLeave
        IconButtons(key)\Hover=#False
        IconButtons(key)\Pressed=#False
      Case #PB_EventType_LeftButtonDown
        If IconButtons(key)\Enabled : IconButtons(key)\Pressed=#True : EndIf
      Case #PB_EventType_LeftButtonUp
        IconButtons(key)\Pressed=#False
      Case #PB_EventType_Resize
        ; Redraw after the gadget receives its new dimensions.
    EndSelect
    DrawIconButton(gadget)
  EndProcedure

  Procedure.i IconButton(X.i,Y.i,Width.i,Height.i,Path.s,IconSize.d,IconColor.i,BackColor.i,HoverBackColor.i,PressedBackColor.i,DisabledIconColor.i,Tooltip.s="")
    Protected gadget.i,key.s
    
    If Width<=0 Or Height<=0 Or IconSize<0 Or Path="" : ProcedureReturn -1 : EndIf
    
    gadget=CanvasGadget(#PB_Any,X,Y,Width,Height)
    
    If gadget<0 : ProcedureReturn -1 : EndIf
    ; IconSize=0 is resolved to the smaller gadget dimension.
    key=Str(gadget)
    AddMapElement(IconButtons(),key)
    IconButtons(key)\Path=Path
    IconButtons(key)\IconSize=IconSize
    IconButtons(key)\IconColor=IconColor
    IconButtons(key)\DisabledIconColor=DisabledIconColor
    IconButtons(key)\BackColor=BackColor
    IconButtons(key)\HoverBackColor=HoverBackColor
    IconButtons(key)\PressedBackColor=PressedBackColor
    IconButtons(key)\Enabled=#True
    IconButtons(key)\Hover=#False
    IconButtons(key)\Pressed=#False
    If Tooltip<>"" : GadgetToolTip(gadget,Tooltip) : EndIf
    BindGadgetEvent(gadget,@IconButtonEvent())
    DrawIconButton(gadget)
    ProcedureReturn gadget
  EndProcedure

  Procedure.i SetIconButtonEnabled(Gadget.i,Enabled.i)
    Protected key.s
    key=Str(Gadget)
    If FindMapElement(IconButtons(),key)=0 : ProcedureReturn #False : EndIf
    IconButtons(key)\Enabled=Bool(Enabled)
    If Enabled=#False : IconButtons(key)\Pressed=#False : EndIf
    DrawIconButton(Gadget)
    ProcedureReturn #True
  EndProcedure

  Procedure.i DrawCanvasPath(Gadget.i,Path.s,Size.d,Color.i,StrokeWidth.d = 2.0)
    ProcedureReturn Render(Gadget,#True,Path,Size,#False,0,#True,Color,StrokeWidth)
  EndProcedure
  Procedure.i DrawImagePath(Image.i,Path.s,Size.d,Color.i,StrokeWidth.d = 2.0)
    ProcedureReturn Render(Image,#False,Path,Size,#False,0,#True,Color,StrokeWidth)
  EndProcedure
  Procedure.i DrawCanvasPathEx(Gadget.i,Path.s,Size.d,FillEnabled.i,FillColor.i,StrokeEnabled.i,StrokeColor.i,StrokeWidth.d = 2.0)
    ProcedureReturn Render(Gadget,#True,Path,Size,FillEnabled,FillColor,StrokeEnabled,StrokeColor,StrokeWidth)
  EndProcedure
  Procedure.i DrawImagePathEx(Image.i,Path.s,Size.d,FillEnabled.i,FillColor.i,StrokeEnabled.i,StrokeColor.i,StrokeWidth.d = 2.0)
    ProcedureReturn Render(Image,#False,Path,Size,FillEnabled,FillColor,StrokeEnabled,StrokeColor,StrokeWidth)
  EndProcedure
EndModule

; IDE Options = PureBasic 6.50 (Windows - x64)
; CursorPosition = 374
; FirstLine = 363
; Folding = ----
; EnableXP
; DPIAware