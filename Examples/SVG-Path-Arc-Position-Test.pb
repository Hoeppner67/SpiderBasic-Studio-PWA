; PureBasic 6.50 - SVG arc absolute-position parser test
; Tracks the current point through the exact GitHub mark path and reports
; absolute start/end coordinates for all A/a commands.
EnableExplicit

#GitHubPath$ = "M9 19c-4.3 1.4 -4.3 -2.5 -6 -3m12 5v-3.5c0 -1 .1 -1.4 -.5 -2c2.8 -.3 5.5 -1.4 5.5 -6a4.6 4.6 0 0 1 -1.3 -3.2a4.2 4.2 0 0 0 -.1 -3.2s-1.1 -.3 -3.5 1.3a12.3 12.3 0 0 0 -6.2 0c-2.4 -1.6 -3.5 -1.3 -3.5 -1.3a4.2 4.2 0 0 0 -.1 3.2a4.6 4.6 0 0 0 -1.3 3.2c0 4.6 2.7 5.7 5.5 6c-.6 .6 -.6 1.2 -.5 2v3.5"

Procedure.i IsCommand(C.s)
  ProcedureReturn Bool(Len(C)=1 And FindString("MmZzLlHhVvCcSsQqTtAa",C)>0)
EndProcedure
Procedure.i IsDigit(C.s)
  ProcedureReturn Bool(C>="0" And C<="9")
EndProcedure
Procedure.i Tokenize(Path.s,Array T.s(1))
  Protected P.i=1,S.i,N.i,L.i=Len(Path),C.s
  While P<=L
    C=Mid(Path,P,1)
    If IsCommand(C)
      N+1:ReDim T(N):T(N)=C:P+1
    ElseIf IsDigit(C) Or C="+" Or C="-" Or C="."
      S=P
      If C="+" Or C="-" : P+1 : EndIf
      While P<=L And IsDigit(Mid(Path,P,1)) : P+1 : Wend
      If P<=L And Mid(Path,P,1)="."
        P+1
        While P<=L And IsDigit(Mid(Path,P,1)) : P+1 : Wend
      EndIf
      If P<=L And (Mid(Path,P,1)="e" Or Mid(Path,P,1)="E")
        P+1
        If P<=L And (Mid(Path,P,1)="+" Or Mid(Path,P,1)="-") : P+1 : EndIf
        While P<=L And IsDigit(Mid(Path,P,1)) : P+1 : Wend
      EndIf
      N+1:ReDim T(N):T(N)=Mid(Path,S,P-S)
    Else
      P+1
    EndIf
  Wend
  ProcedureReturn N
EndProcedure
Procedure.i Arity(C.s)
  Select LCase(C)
    Case "m","l","t":ProcedureReturn 2
    Case "h","v":ProcedureReturn 1
    Case "c":ProcedureReturn 6
    Case "s","q":ProcedureReturn 4
    Case "a":ProcedureReturn 7
    Case "z":ProcedureReturn 0
  EndSelect
  ProcedureReturn -1
EndProcedure

Procedure TestPositions()
  Protected X.d,Y.d,StartX.d,StartY.d,OldX.d,OldY.d
  Protected DX.d,DY.d,Command.s,Prev.s,Effective.s
  Protected I.i=1,N.i,Count.i,J.i,A.i,Rel.i,Groups.i,Arc.i,Group.i
  Protected V.d,FlagLarge.i,FlagSweep.i
  Dim T.s(0)
  Count=Tokenize(#GitHubPath$,T())
  While I<=Count
    If IsCommand(T(I))
      Command=T(I):I+1
      If LCase(Command)="z"
        X=StartX:Y=StartY:Prev=Command
        Continue
      EndIf
      A=Arity(Command)
      If A<0 : Debug "FAIL unknown command "+Command : ProcedureReturn : EndIf
      Group=0
      While I<=Count And IsCommand(T(I))=#False
        If I+A-1>Count : Debug "FAIL incomplete "+Command : ProcedureReturn : EndIf
        For J=0 To A-1
          If IsCommand(T(I+J)) : Debug "FAIL incomplete "+Command : ProcedureReturn : EndIf
        Next
        Rel=Bool(LCase(Command)=Command)
        OldX=X:OldY=Y
        Select LCase(Command)
          Case "m","l","t"
            DX=ValD(T(I)):DY=ValD(T(I+1))
            If Rel : X+DX:Y+DY : Else : X=DX:Y=DY : EndIf
            If LCase(Command)="m" And Group=0 : StartX=X:StartY=Y : EndIf
          Case "h"
            DX=ValD(T(I)):If Rel:X+DX:Else:X=DX:EndIf
          Case "v"
            DY=ValD(T(I)):If Rel:Y+DY:Else:Y=DY:EndIf
          Case "c"
            DX=ValD(T(I+4)):DY=ValD(T(I+5))
            If Rel:X+DX:Y+DY:Else:X=DX:Y=DY:EndIf
          Case "s","q"
            DX=ValD(T(I+2)):DY=ValD(T(I+3))
            If Rel:X+DX:Y+DY:Else:X=DX:Y=DY:EndIf
          Case "a"
            DX=ValD(T(I+5)):DY=ValD(T(I+6))
            If Rel:X+DX:Y+DY:Else:X=DX:Y=DY:EndIf
            FlagLarge=ValD(T(I+3)):FlagSweep=ValD(T(I+4))
            Arc+1
            Debug "ARC "+Str(Arc)+": start=("+StrD(OldX,3)+","+StrD(OldY,3)+") end=("+StrD(X,3)+","+StrD(Y,3)+") rx="+T(I)+" ry="+T(I+1)+" rot="+T(I+2)+" large="+Str(FlagLarge)+" sweep="+Str(FlagSweep)
        EndSelect
        Group+1:I+A
        If LCase(Command)="m"
          If Command="M":Command="L":Else:Command="l":EndIf
          A=2
        EndIf
        Prev=Command
      Wend
      If Group=0 And A>0 : Debug "FAIL no parameters for "+Command : ProcedureReturn : EndIf
    Else
      Debug "FAIL token outside command: "+T(I):ProcedureReturn
    EndIf
  Wend
  Debug "Arc commands tracked: "+Str(Arc)+" (expected 5)"
  If Arc=5 : Debug "PASS: all arc endpoints resolved to absolute coordinates." : Else : Debug "FAIL: unexpected arc count." : EndIf
EndProcedure

TestPositions()
