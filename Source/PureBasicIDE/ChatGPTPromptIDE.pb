; IDE adapter for explicitly requested prompt context.

Enumeration
  #CHATGPT_IDE_Ok
  #CHATGPT_IDE_NoSource
  #CHATGPT_IDE_NoEditor
  #CHATGPT_IDE_FormDesign
  #CHATGPT_IDE_NoSelection
  #CHATGPT_IDE_OutOfMemory
  #CHATGPT_IDE_InvalidOutput
EndEnumeration

; Read the live editor buffer or selection, not the last saved file.
Procedure.i ChatGPT_IDE_ReadSource(*Source.SourceFile, SelectionOnly.i, *Output.String)
  Protected *Form.FormWindow, Length.i, *Buffer

  If *Output = 0
    ProcedureReturn #CHATGPT_IDE_InvalidOutput
  EndIf
  *Output\s = ""

  If *Source = 0 Or *Source = *ProjectInfo
    ProcedureReturn #CHATGPT_IDE_NoSource
  EndIf
  If *Source\IsForm
    *Form = *Source\IsForm
    If *Form\current_view = 0
      ProcedureReturn #CHATGPT_IDE_FormDesign
    EndIf
  EndIf
  If IsGadget(*Source\EditorGadget) = 0
    ProcedureReturn #CHATGPT_IDE_NoEditor
  EndIf

  If SelectionOnly
    If ScintillaSendMessage(*Source\EditorGadget, #SCI_GETSELECTIONSTART) = ScintillaSendMessage(*Source\EditorGadget, #SCI_GETSELECTIONEND)
      ProcedureReturn #CHATGPT_IDE_NoSelection
    EndIf
    Length = ScintillaSendMessage(*Source\EditorGadget, #SCI_GETSELTEXT, 0, 0)
  Else
    Length = ScintillaSendMessage(*Source\EditorGadget, #SCI_GETLENGTH)
  EndIf

  *Buffer = AllocateMemory(Length + 1)
  If *Buffer = 0
    ProcedureReturn #CHATGPT_IDE_OutOfMemory
  EndIf
  If SelectionOnly
    ScintillaSendMessage(*Source\EditorGadget, #SCI_GETSELTEXT, 0, *Buffer)
  Else
    ScintillaSendMessage(*Source\EditorGadget, #SCI_GETTEXT, Length + 1, *Buffer)
  EndIf

  If *Source\Parser\Encoding = 1
    *Output\s = PeekS(*Buffer, -1, #PB_UTF8)
  Else
    *Output\s = PeekS(*Buffer, -1, #PB_Ascii)
  EndIf
  FreeMemory(*Buffer)
  ProcedureReturn #CHATGPT_IDE_Ok
EndProcedure

Procedure.s ChatGPT_IDE_BuildPrompt(Mode.i, SourceText$, ErrorText$, UserQuestion$, MaxChars.i = #CHATGPT_PromptDefaultMaxChars)
  ProcedureReturn ChatGPT_BuildPrompt(Mode, ChatGPT_LimitPromptText(SourceText$, MaxChars), ErrorText$, UserQuestion$)
EndProcedure
