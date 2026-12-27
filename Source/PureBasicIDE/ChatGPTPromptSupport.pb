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
  #CHATGPT_Prompt_Documentation
  #CHATGPT_Prompt_Optimize
  #CHATGPT_Prompt_Generate
  #CHATGPT_Prompt_FixGitHub
EndEnumeration

; Returns a localized-independent prompt title/key for UI selection.
Procedure.s ChatGPT_PromptModeName(Mode.i)
  Select Mode
    Case #CHATGPT_Prompt_FixGitHub     : ProcedureReturn "FixGitHub"
    Case #CHATGPT_Prompt_Explain       : ProcedureReturn "Explain"
    Case #CHATGPT_Prompt_Debug         : ProcedureReturn "Debug"
    Case #CHATGPT_Prompt_Review        : ProcedureReturn "Review"
    Case #CHATGPT_Prompt_Refactor      : ProcedureReturn "Refactor"
    Case #CHATGPT_Prompt_Compatibility : ProcedureReturn "Compatibility"
    Case #CHATGPT_Prompt_Documentation  : ProcedureReturn "Documentation"
    Case #CHATGPT_Prompt_Optimize       : ProcedureReturn "Optimize"
    Case #CHATGPT_Prompt_Generate       : ProcedureReturn "Generate"
  EndSelect
  ProcedureReturn "Explain"
EndProcedure

; Builds a complete prompt from explicitly supplied data.
; Empty source/error/question fields are allowed. No file is read automatically.
Procedure.s ChatGPT_BuildPrompt(Mode.i, SourceText$, ErrorText$, UserQuestion$)
  Protected Prompt$, Task$

  Select Mode
    Case #CHATGPT_Prompt_FixGitHub
      Task$ = "Investigate the reported error and fix its root cause directly if you have access to the relevant files; otherwise provide the smallest actionable correction. Preserve existing behavior and unrelated changes, and verify the fix with appropriate tests. If the error or necessary context is missing, ask for it rather than guessing. If you have the required repository access and authorization, update the appropriate GitHub branch with the verified fix; do not assume the repository or branch, fabricate a successful update, or request credentials in this chat. If an update is not possible, explain what remains to be done."
    Case #CHATGPT_Prompt_Debug
      Task$ = "Analyze the reported problem. Identify the likely cause, explain why it occurs, and propose the smallest safe correction. Do not invent APIs or assume unprovided project context."
    Case #CHATGPT_Prompt_Review
      Task$ = "Review the supplied code for correctness, maintainability, compatibility and likely edge cases. Prioritize concrete findings and distinguish confirmed defects from suggestions."
    Case #CHATGPT_Prompt_Refactor
      Task$ = "Suggest a conservative refactoring that preserves existing behavior and public interfaces. Explain the benefit and identify any compatibility risks."
    Case #CHATGPT_Prompt_Compatibility
      Task$ = "Check the supplied code for SpiderBasic/PureBasic compatibility. Clearly distinguish supported syntax and libraries from assumptions, and suggest compatible alternatives."
    Case #CHATGPT_Prompt_Documentation
      Task$ = "Create concise, technically accurate documentation for the supplied code. Explain purpose, parameters, return values, side effects and usage examples. Do not invent undocumented behavior."
    Case #CHATGPT_Prompt_Optimize
      Task$ = "Identify meaningful performance or maintainability improvements. Preserve behavior and public interfaces; avoid cosmetic rewrites and explain the expected benefit and trade-offs."
    Case #CHATGPT_Prompt_Generate
      Task$ = "Generate a focused SpiderBasic/PureBasic implementation for the requested requirement. Respect the supplied project conventions and APIs; list assumptions and dependencies, and do not invent unavailable library functions."
    Default
      Task$ = "Explain the supplied code clearly, including its purpose, control flow, important assumptions and any notable risks."
  EndSelect

  Prompt$ = "You are assisting with development of SpiderBasic programs and PureBasic-based IDE tooling." + #CRLF$ + #CRLF$
  Prompt$ + "Task: " + Task$ + #CRLF$ + #CRLF$

  If UserQuestion$ <> ""
    Prompt$ + "Developer's question or additional context:" + #CRLF$ + UserQuestion$ + #CRLF$ + #CRLF$
  EndIf

  If ErrorText$ <> ""
    Prompt$ + ErrorText$ + #CRLF$ + #CRLF$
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


; Central defaults for later UI/preferences integration.
#CHATGPT_PromptDefaultMaxChars = 24000
#CHATGPT_PromptMinimumMaxChars = 2000
#CHATGPT_PromptMaximumMaxChars = 100000

Procedure.i ChatGPT_ClampPromptLimit(MaxChars.i)
  If MaxChars < #CHATGPT_PromptMinimumMaxChars
    ProcedureReturn #CHATGPT_PromptMinimumMaxChars
  ElseIf MaxChars > #CHATGPT_PromptMaximumMaxChars
    ProcedureReturn #CHATGPT_PromptMaximumMaxChars
  EndIf
  ProcedureReturn MaxChars
EndProcedure

; Truncates only at a character boundary and makes the omission explicit.
; The caller should show the preview before copying the resulting prompt.
Procedure.s ChatGPT_LimitPromptText(SourceText$, MaxChars.i)
  Protected Marker$, Available.i, LastCharacter.i, NextCharacter.i
  MaxChars = ChatGPT_ClampPromptLimit(MaxChars)
  If Len(SourceText$) <= MaxChars
    ProcedureReturn SourceText$
  EndIf

  Marker$ = #CRLF$ + "[... source text truncated by the IDE ...]"
  Available = MaxChars - Len(Marker$)
  If Available < 0 : Available = 0 : EndIf
  If Available > 0
    LastCharacter = Asc(Mid(SourceText$, Available, 1))
    NextCharacter = Asc(Mid(SourceText$, Available + 1, 1))
    If LastCharacter >= $D800 And LastCharacter <= $DBFF And NextCharacter >= $DC00 And NextCharacter <= $DFFF
      Available - 1
    EndIf
  EndIf
  ProcedureReturn Left(SourceText$, Available) + Marker$
EndProcedure

; Stable provider metadata, shared by settings UI and browser integration.
; Provider IDs match the enumeration in ChatGPTIntegration.pb.
Procedure.s ChatGPT_ProviderName(Provider.i)
  Select Provider
    Case 0 : ProcedureReturn "ChatGPT"
    Case 1 : ProcedureReturn "Claude"
    Case 2 : ProcedureReturn "Google Gemini"
    Case 3 : ProcedureReturn "DeepSeek"
    Case 4 : ProcedureReturn "Qwen"
  EndSelect
  ProcedureReturn "ChatGPT"
EndProcedure

Procedure.s ChatGPT_ProviderPreferenceKey()
  ProcedureReturn "AIProvider"
EndProcedure

Procedure.s ChatGPT_PromptLimitPreferenceKey()
  ProcedureReturn "AIPromptMaxChars"
EndProcedure


; Appends explicitly supplied project metadata. Empty fields are omitted; this
; routine never reads project files, paths, repositories or IDE globals itself.
Procedure.s ChatGPT_AppendContext(Prompt$, ProjectName$, LanguageVersion$, Includes$, Repository$, Branch$)
  Protected Context$
  If ProjectName$ <> "" : Context$ + "Project: " + ProjectName$ + #CRLF$ : EndIf
  If LanguageVersion$ <> "" : Context$ + "Target language/version: " + LanguageVersion$ + #CRLF$ : EndIf
  If Includes$ <> "" : Context$ + "Relevant includes/modules:" + #CRLF$ + Includes$ + #CRLF$ : EndIf
  If Repository$ <> "" : Context$ + "Git repository: " + Repository$ + #CRLF$ : EndIf
  If Branch$ <> "" : Context$ + "Git branch: " + Branch$ + #CRLF$ : EndIf
  If Context$ <> ""
    Prompt$ + #CRLF$ + "Additional project context:" + #CRLF$ + Context$
  EndIf
  ProcedureReturn Prompt$
EndProcedure

; A concise preview suitable for the confirmation dialog before clipboard copy.
Procedure.s ChatGPT_PromptPreviewDetails(Mode.i, SourceText$, ErrorText$, ContextText$)
  Protected Result$
  Result$ = ChatGPT_PromptPreview(Mode, Len(SourceText$), Len(ErrorText$))
  Result$ + #CRLF$ + "Context characters: " + Str(Len(ContextText$))
  Result$ + #CRLF$ + "Total prepared prompt: " + Str(Len(SourceText$) + Len(ErrorText$) + Len(ContextText$))
  If SourceText$ = "" : Result$ + #CRLF$ + "Source: none" : Else : Result$ + #CRLF$ + "Source: included" : EndIf
  If ErrorText$ = "" : Result$ + #CRLF$ + "Diagnostic: none" : Else : Result$ + #CRLF$ + "Diagnostic: included" : EndIf
  ProcedureReturn Result$
EndProcedure
