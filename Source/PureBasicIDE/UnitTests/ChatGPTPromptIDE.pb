; Tests for the IDE prompt adapter and its integration with the prompt module.

IncludePath "../"
XIncludeFile "CompilerFlags.pb"
XIncludeFile "Common.pb"
XIncludeFile "FormDesigner/declare.pb"
XIncludeFile "ChatGPTPromptSupport.pb"
XIncludeFile "ChatGPTPromptIDE.pb"

ProcedureUnit PromptAdapterBuildsAllModes()
  Protected Mode, Prompt$, Expected$

  For Mode = #CHATGPT_Prompt_Explain To #CHATGPT_Prompt_Compatibility
    Select Mode
      Case #CHATGPT_Prompt_Explain       : Expected$ = "Explain the supplied code"
      Case #CHATGPT_Prompt_Debug         : Expected$ = "Analyze the reported problem"
      Case #CHATGPT_Prompt_Review        : Expected$ = "Review the supplied code"
      Case #CHATGPT_Prompt_Refactor      : Expected$ = "Suggest a conservative refactoring"
      Case #CHATGPT_Prompt_Compatibility : Expected$ = "Check the supplied code for SpiderBasic/PureBasic compatibility"
    EndSelect
    Prompt$ = ChatGPT_IDE_BuildPrompt(Mode, "source-xyz", "diagnostic-xyz", "question-xyz")
    Assert(FindString(Prompt$, Expected$) > 0)
    Assert(FindString(Prompt$, "source-xyz") > 0)
    Assert(FindString(Prompt$, "diagnostic-xyz") > 0)
    Assert(FindString(Prompt$, "Compiler or diagnostic message:") = 0)
    Assert(FindString(Prompt$, "'''text") = 0)
    Assert(FindString(Prompt$, "diagnostic-xyz" + #CRLF$ + #CRLF$ + "Source code:") > 0)
    Assert(FindString(Prompt$, "question-xyz") > 0)
  Next
  Assert(FindString(ChatGPT_IDE_BuildPrompt(#CHATGPT_Prompt_Explain, "", "", ""), "No source code or diagnostic text") > 0)
EndProcedureUnit

ProcedureUnit PromptAdapterLimitsOnlySource()
  Protected Source$ = RSet("", 2001, "x"), Error$ = RSet("", 2001, "e")
  Protected Prompt$ = ChatGPT_IDE_BuildPrompt(#CHATGPT_Prompt_Debug, Source$, Error$, "", 2000)

  Assert(FindString(Prompt$, "[... source text truncated by the IDE ...]") > 0)
  Assert(FindString(Prompt$, Source$) = 0)
  Assert(FindString(Prompt$, Error$) > 0)
  Assert(FindString(ChatGPT_IDE_BuildPrompt(#CHATGPT_Prompt_Debug, Left(Source$, 2000), "", "", 2000), "[... source text truncated by the IDE ...]") = 0)
  Assert(Len(ChatGPT_LimitPromptText(Source$, 1)) = 2000)
  Assert(Len(ChatGPT_LimitPromptText(RSet("", 100001, "x"), 200000)) = 100000)
EndProcedureUnit

ProcedureUnit PromptAdapterDoesNotSplitSupplementaryCharacters()
  Protected Marker$ = #CRLF$ + "[... source text truncated by the IDE ...]"
  Protected Prefix$ = RSet("", 2000 - Len(Marker$) - 1, "x")
  Protected Emoji$ = PeekS(?PromptTestEmoji, -1, #PB_UTF8)
  Protected Source$ = Prefix$ + Emoji$ + RSet("", 100, "y")

  AssertString(ChatGPT_LimitPromptText(Source$, 2000), Prefix$ + Marker$)
  Assert(FindString(ChatGPT_IDE_BuildPrompt(#CHATGPT_Prompt_Explain, Source$, "", "", 2000), Prefix$ + Marker$) > 0)
  Source$ = Left(Prefix$, Len(Prefix$) - 1) + Emoji$ + RSet("", 100, "y")
  AssertString(ChatGPT_LimitPromptText(Source$, 2000), Left(Prefix$, Len(Prefix$) - 1) + Emoji$ + Marker$)
EndProcedureUnit

ProcedureUnit PromptAdapterReadsExplicitEditorContext()
  Protected Window, Gadget, *Bytes, Source.SourceFile, Form.FormWindow, Output.String, Text$, Emoji$
  Window = OpenWindow(#PB_Any, 0, 0, 300, 100, "", #PB_Window_Invisible)
  Assert(Window <> 0, "Could not create a test window")
  Gadget = ScintillaGadget(#PB_Any, 0, 0, 300, 100, 0)
  Assert(IsGadget(Gadget), "Could not create a Scintilla editor")

  Source\EditorGadget = Gadget
  Source\Parser\Encoding = 1
  Emoji$ = PeekS(?PromptTestEmoji, -1, #PB_UTF8)
  Text$ = "abc" + Chr($00E4) + Chr($6F22) + Emoji$ + #LF$ + "end"
  *Bytes = UTF8(Text$)
  Assert(*Bytes <> 0, "Could not allocate editor text")
  ScintillaSendMessage(Gadget, #SCI_SETCODEPAGE, #SC_CP_UTF8)
  ScintillaSendMessage(Gadget, #SCI_SETTEXT, 0, *Bytes)
  FreeMemory(*Bytes)

  Assert(ChatGPT_IDE_ReadSource(@Source, #False, @Output) = #CHATGPT_IDE_Ok)
  AssertString(Output\s, Text$)
  ScintillaSendMessage(Gadget, #SCI_SETSEL, 3, 3 + StringByteLength(Chr($00E4) + Chr($6F22), #PB_UTF8))
  Assert(ChatGPT_IDE_ReadSource(@Source, #True, @Output) = #CHATGPT_IDE_Ok)
  AssertString(Output\s, Chr($00E4) + Chr($6F22))
  ScintillaSendMessage(Gadget, #SCI_SETSEL, 8, 8 + StringByteLength(Emoji$, #PB_UTF8))
  Assert(ChatGPT_IDE_ReadSource(@Source, #True, @Output) = #CHATGPT_IDE_Ok)
  AssertString(Output\s, Emoji$)
  ScintillaSendMessage(Gadget, #SCI_SETSEL, 0, 0)
  Assert(ChatGPT_IDE_ReadSource(@Source, #True, @Output) = #CHATGPT_IDE_NoSelection)
  AssertString(Output\s, "")

  Source\IsForm = @Form
  Form\current_view = 0
  Assert(ChatGPT_IDE_ReadSource(@Source, #False, @Output) = #CHATGPT_IDE_FormDesign)
  Form\current_view = 1
  Assert(ChatGPT_IDE_ReadSource(@Source, #False, @Output) = #CHATGPT_IDE_Ok)
  AssertString(Output\s, Text$)
  Source\IsForm = 0
  ScintillaSendMessage(Gadget, #SCI_CLEARALL)
  Assert(ChatGPT_IDE_ReadSource(@Source, #False, @Output) = #CHATGPT_IDE_Ok)
  AssertString(Output\s, "")
  Source\Parser\Encoding = 0
  *Bytes = Ascii("plain text")
  Assert(*Bytes <> 0, "Could not allocate editor text")
  ScintillaSendMessage(Gadget, #SCI_SETCODEPAGE, 0)
  ScintillaSendMessage(Gadget, #SCI_SETTEXT, 0, *Bytes)
  FreeMemory(*Bytes)
  Assert(ChatGPT_IDE_ReadSource(@Source, #False, @Output) = #CHATGPT_IDE_Ok)
  AssertString(Output\s, "plain text")
  CloseWindow(Window)
  Assert(ChatGPT_IDE_ReadSource(@Source, #False, @Output) = #CHATGPT_IDE_NoEditor)
  Assert(ChatGPT_IDE_ReadSource(0, #False, @Output) = #CHATGPT_IDE_NoSource)
  Assert(ChatGPT_IDE_ReadSource(@Source, #False, 0) = #CHATGPT_IDE_InvalidOutput)
EndProcedureUnit

DataSection
  PromptTestEmoji:
  Data.b $F0, $9F, $98, $80, 0
EndDataSection
