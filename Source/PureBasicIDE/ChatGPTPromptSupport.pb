; --------------------------------------------------------------------------------------------
; ChatGPTPromptSupport.pb
; Provider-independent prompt preparation for the integrated AI assistant.
;
; This file deliberately has no dependency on editor globals, WebViewGadget,
; clipboard state or provider-specific web page behavior. The caller supplies
; the text explicitly and decides when/where it is copied.
; --------------------------------------------------------------------------------------------

Enumeration
  #CHATGPT_Prompt_Explain
  #CHATGPT_Prompt_Debug
  #CHATGPT_Prompt_Review
  #CHATGPT_Prompt_Refactor
  #CHATGPT_Prompt_Compatibility
EndEnumeration

; Returns a localized-independent prompt title/key for UI selection.
Procedure.s ChatGPT_PromptModeName(Mode.i)
  Select Mode
    Case #CHATGPT_Prompt_Explain       : ProcedureReturn "Explain"
    Case #CHATGPT_Prompt_Debug         : ProcedureReturn "Debug"
    Case #CHATGPT_Prompt_Review        : ProcedureReturn "Review"
    Case #CHATGPT_Prompt_Refactor      : ProcedureReturn "Refactor"
    Case #CHATGPT_Prompt_Compatibility : ProcedureReturn "Compatibility"
  EndSelect
  ProcedureReturn "Explain"
EndProcedure

; Builds a complete prompt from explicitly supplied data.
; Empty source/error/question fields are allowed. No file is read automatically.
Procedure.s ChatGPT_BuildPrompt(Mode.i, SourceText$, ErrorText$, UserQuestion$)
  Protected Prompt$, Task$

  Select Mode
    Case #CHATGPT_Prompt_Debug
      Task$ = "Analyze the reported problem. Identify the likely cause, explain why it occurs, and propose the smallest safe correction. Do not invent APIs or assume unprovided project context."
    Case #CHATGPT_Prompt_Review
      Task$ = "Review the supplied code for correctness, maintainability, compatibility and likely edge cases. Prioritize concrete findings and distinguish confirmed defects from suggestions."
    Case #CHATGPT_Prompt_Refactor
      Task$ = "Suggest a conservative refactoring that preserves existing behavior and public interfaces. Explain the benefit and identify any compatibility risks."
    Case #CHATGPT_Prompt_Compatibility
      Task$ = "Check the supplied code for SpiderBasic/PureBasic compatibility. Clearly distinguish supported syntax and libraries from assumptions, and suggest compatible alternatives."
    Default
      Task$ = "Explain the supplied code clearly, including its purpose, control flow, important assumptions and any notable risks."
  EndSelect

  Prompt$ = "You are assisting with development of SpiderBasic programs and PureBasic-based IDE tooling." + #CRLF$ + #CRLF$
  Prompt$ + "Task: " + Task$ + #CRLF$ + #CRLF$

  If UserQuestion$ <> ""
    Prompt$ + "Developer's question or additional context:" + #CRLF$ + UserQuestion$ + #CRLF$ + #CRLF$
  EndIf

  If ErrorText$ <> ""
    Prompt$ + "Compiler or diagnostic message:" + #CRLF$ + "'''text" + #CRLF$ + ErrorText$ + #CRLF$ + "'''" + #CRLF$ + #CRLF$
  EndIf

  If SourceText$ <> ""
    Prompt$ + "Source code:" + #CRLF$ + "'''purebasic" + #CRLF$ + SourceText$ + #CRLF$ + "'''" + #CRLF$ + #CRLF$
  EndIf

  If SourceText$ = "" And ErrorText$ = ""
    Prompt$ + "No source code or diagnostic text has been supplied. Ask for the missing information instead of guessing." + #CRLF$ + #CRLF$
  EndIf

  Prompt$ + "Please keep the answer practical. When proposing code changes, show the smallest relevant replacement and mention any assumptions."
  ProcedureReturn Prompt$
EndProcedure

; Produces a short, explicit preview header before a prompt is copied.
Procedure.s ChatGPT_PromptPreview(Mode.i, SourceLength.i, ErrorLength.i)
  Protected Result$
  Result$ = "Prompt type: " + ChatGPT_PromptModeName(Mode) + #CRLF$
  Result$ + "Source characters: " + Str(SourceLength) + #CRLF$
  Result$ + "Diagnostic characters: " + Str(ErrorLength)
  ProcedureReturn Result$
EndProcedure
