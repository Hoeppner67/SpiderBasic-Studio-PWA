; PureBasic 6.50 - SVG path parameter grouping test
; Validates command arity and repeated parameter groups for the GitHub mark path.
EnableExplicit

#GitHubPath$ = "M9 19c-4.3 1.4 -4.3 -2.5 -6 -3m12 5v-3.5c0 -1 .1 -1.4 -.5 -2c2.8 -.3 5.5 -1.4 5.5 -6a4.6 4.6 0 0 0 -1.3 -3.2a4.2 4.2 0 0 0 -.1 -3.2s-1.1 -.3 -3.5 1.3a12.3 12.3 0 0 0 -6.2 0c-2.4 -1.6 -3.5 -1.3 -3.5 -1.3a4.2 4.2 0 0 0 -.1 3.2a4.6 4.6 0 0 0 -1.3 3.2c0 4.6 2.7 5.7 5.5 6c-.6 .6 -.6 1.2 -.5 2v3.5"

Procedure.i IsCommand(Char.s)
  If Len(Char) <> 1 : ProcedureReturn #False : EndIf
  ProcedureReturn Bool(FindString("MmZzLlHhVvCcSsQqTtAa", Char) > 0)
EndProcedure

Procedure.i IsDigit(Char.s)
  ProcedureReturn Bool(Char >= "0" And Char <= "9")
EndProcedure

Procedure Tokenize(Path.s, Array Tokens.s(1))
  Protected Pos.i=1, Start.i, N.i, L.i=Len(Path), C.s
  While Pos <= L
    C=Mid(Path,Pos,1)
    If IsCommand(C)
      N+1 : ReDim Tokens(N) : Tokens(N)=C : Pos+1
    ElseIf IsDigit(C) Or C="+" Or C="-" Or C="."
      Start=Pos
      If C="+" Or C="-" : Pos+1 : EndIf
      While Pos<=L And IsDigit(Mid(Path,Pos,1)) : Pos+1 : Wend
      If Pos<=L And Mid(Path,Pos,1)="."
        Pos+1
        While Pos<=L And IsDigit(Mid(Path,Pos,1)) : Pos+1 : Wend
      EndIf
      If Pos<=L And (Mid(Path,Pos,1)="e" Or Mid(Path,Pos,1)="E")
        Pos+1
        If Pos<=L And (Mid(Path,Pos,1)="+" Or Mid(Path,Pos,1)="-") : Pos+1 : EndIf
        While Pos<=L And IsDigit(Mid(Path,Pos,1)) : Pos+1 : Wend
      EndIf
      N+1 : ReDim Tokens(N) : Tokens(N)=Mid(Path,Start,Pos-Start)
    Else
      Pos+1
    EndIf
  Wend
  ProcedureReturn N
EndProcedure

Procedure.i ParameterCount(Command.s)
  Select LCase(Command)
    Case "m","l","t" : ProcedureReturn 2
    Case "h","v" : ProcedureReturn 1
    Case "c" : ProcedureReturn 6
    Case "s","q" : ProcedureReturn 4
    Case "a" : ProcedureReturn 7
    Case "z" : ProcedureReturn 0
  EndSelect
  ProcedureReturn -1
EndProcedure

Procedure TestGroups()
  Protected Count.i, I.i, J.i, Arity.i, Group.i, ArcGroups.i, ErrorCount.i
  Protected Command.s, EffectiveCommand.s
  Dim Tokens.s(0)
  Count=Tokenize(#GitHubPath$,Tokens())
  I=0
  While I<=Count
    If IsCommand(Tokens(I))
      Command=Tokens(I)
      Arity=ParameterCount(Command)
      I+1
      If Arity=0 : Continue : EndIf
      If Arity<0
        Debug "FAIL unknown command: "+Command : ErrorCount+1 : Break
      EndIf
      Group=0
      While I<=Count And IsCommand(Tokens(I))=#False
        If I+Arity-1>Count
          Debug "FAIL incomplete parameter group for "+Command : ErrorCount+1 : Break
        EndIf
        For J=0 To Arity-1
          If IsCommand(Tokens(I+J))
            Debug "FAIL command interrupted parameter group for "+Command
            ErrorCount+1 : Break
          EndIf
        Next
        If ErrorCount : Break : EndIf
        Group+1
        If LCase(Command)="a"
          ArcGroups+1
          If ValD(Tokens(I+3))<>0 And ValD(Tokens(I+3))<>1 : ErrorCount+1 : EndIf
          If ValD(Tokens(I+4))<>0 And ValD(Tokens(I+4))<>1 : ErrorCount+1 : EndIf
          Debug "ARC "+Str(ArcGroups)+": rx="+Tokens(I)+" ry="+Tokens(I+1)+" rotation="+Tokens(I+2)+" large="+Tokens(I+3)+" sweep="+Tokens(I+4)+" dx="+Tokens(I+5)+" dy="+Tokens(I+6)
        EndIf
        I+Arity
        ; Subsequent coordinate pairs after M/m are implicit L/l.
        If LCase(Command)="m"
          If Command="M" : Command="L" : Else : Command="l" : EndIf
          Arity=2
        EndIf
      Wend
      If Group=0 And Arity>0
        Debug "FAIL command without parameters: "+Command : ErrorCount+1
      EndIf
      If ErrorCount : Break : EndIf
    Else
      Debug "FAIL unexpected number outside command: "+Tokens(I)
      ErrorCount+1 : Break
    EndIf
  Wend
  Debug "Arc groups: "+Str(ArcGroups)+" (expected 5)"
  If ErrorCount=0 And ArcGroups=5
    Debug "PASS: all parameter groups are complete; arc flags are valid."
  Else
    Debug "FAIL: parameter grouping errors="+Str(ErrorCount)
  EndIf
EndProcedure

TestGroups()
