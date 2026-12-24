; PureBasic 6.50 - SVG path tokenizer test
; Tokenizes the exact path data used by the GitHub mark regression test.
; No changes to the production SVG renderer in this diagnostic step.
EnableExplicit

#Window = 0
#Canvas = 0

#GitHubPath$ = "M9 19c-4.3 1.4 -4.3 -2.5 -6 -3m12 5v-3.5c0 -1 .1 -1.4 -.5 -2c2.8 -.3 5.5 -1.4 5.5 -6a4.6 4.6 0 0 0 -1.3 -3.2a4.2 4.2 0 0 0 -.1 -3.2s-1.1 -.3 -3.5 1.3a12.3 12.3 0 0 0 -6.2 0c-2.4 -1.6 -3.5 -1.3 -3.5 -1.3a4.2 4.2 0 0 0 -.1 3.2a4.6 4.6 0 0 0 -1.3 3.2c0 4.6 2.7 5.7 5.5 6c-.6 .6 -.6 1.2 -.5 2v3.5"

Procedure.i IsCommand(Char.s)
  If Len(Char) <> 1 : ProcedureReturn #False : EndIf
  If FindString("MmZzLlHhVvCcSsQqTtAa", Char) : ProcedureReturn #True : EndIf
  ProcedureReturn #False
EndProcedure

Procedure.i IsNumberStart(Char.s)
  If Char >= "0" And Char <= "9" : ProcedureReturn #True : EndIf
  If Char = "+" Or Char = "-" Or Char = "." : ProcedureReturn #True : EndIf
  ProcedureReturn #False
EndProcedure

Procedure TokenizePath(Path.s)
  Protected Pos.i = 1
  Protected Length.i = Len(Path)
  Protected Char.s, Start.i, Token.s
  Protected NumberCount.i, CommandCount.i, ArcCount.i

  Debug "--- SVG path tokenizer ---"
  Debug Path

  While Pos <= Length
    Char = Mid(Path, Pos, 1)
    If IsCommand(Char)
      CommandCount + 1
      If LCase(Char) = "a" : ArcCount + 1 : EndIf
      Debug "COMMAND [" + Char + "] at " + Str(Pos)
      Pos + 1
    ElseIf IsNumberStart(Char)
      Start = Pos
      If Char = "+" Or Char = "-" : Pos + 1 : EndIf
      While Pos <= Length
        Char = Mid(Path, Pos, 1)
        If Char >= "0" And Char <= "9"
          Pos + 1
        Else
          Break
        EndIf
      Wend
      If Pos <= Length And Mid(Path, Pos, 1) = "."
        Pos + 1
        While Pos <= Length
          Char = Mid(Path, Pos, 1)
          If Char >= "0" And Char <= "9" : Pos + 1 : Else : Break : EndIf
        Wend
      EndIf
      If Pos <= Length And (Mid(Path, Pos, 1) = "e" Or Mid(Path, Pos, 1) = "E")
        Pos + 1
        If Pos <= Length And (Mid(Path, Pos, 1) = "+" Or Mid(Path, Pos, 1) = "-") : Pos + 1 : EndIf
        While Pos <= Length
          Char = Mid(Path, Pos, 1)
          If Char >= "0" And Char <= "9" : Pos + 1 : Else : Break : EndIf
        Wend
      EndIf
      Token = Mid(Path, Start, Pos - Start)
      NumberCount + 1
      Debug "NUMBER  [" + Token + "] = " + StrD(ValD(Token), 4)
    Else
      ; Separators are commas and whitespace. Any other character is invalid.
      If Char <> "," And Asc(Char) > 32
        Debug "ERROR: unexpected character '" + Char + "' at " + Str(Pos)
        ProcedureReturn #False
      EndIf
      Pos + 1
    EndIf
  Wend

  Debug "Commands: " + Str(CommandCount)
  Debug "Numbers: " + Str(NumberCount)
  Debug "Arc commands: " + Str(ArcCount)
  ProcedureReturn #True
EndProcedure

If TokenizePath(#GitHubPath$)
  Debug "PASS: GitHub path tokenized without invalid characters."
Else
  Debug "FAIL: tokenizer rejected path."
EndIf

If OpenWindow(#Window, 0, 0, 420, 120, "SVG path tokenizer test", #PB_Window_SystemMenu | #PB_Window_ScreenCentered)
  TextGadget(#PB_Any, 12, 12, 396, 80, "Tokenizer diagnostics are written to the PureBasic Debugger." + #CRLF$ + "Expected: commands, numeric values and arc-command count.")
  Repeat
    Define.i Event = WaitWindowEvent()
  Until Event = #PB_Event_CloseWindow
  CloseWindow(#Window)
EndIf

; IDE Options = PureBasic 6.50 (Windows - x64)
; EnableXP
; DPIAware
