; --------------------------------------------------------------------------------------------
; ChatGPTIntegration.pb
; Integrated AI coding assistant tab for SpiderBasic Studio PWA.
;
; The provider is opened directly in the embedded WebView. No local web server,
; credentials handling, source-code upload or provider API integration is used.
; --------------------------------------------------------------------------------------------

Enumeration
  #CHATGPT_Provider
  #CHATGPT_OpenBrowser
  #CHATGPT_WebViewGadget
EndEnumeration

Enumeration
  #CHATGPT_ChatGPT
  #CHATGPT_Claude
  #CHATGPT_Gemini
  #CHATGPT_DeepSeek
  #CHATGPT_Qwen
EndEnumeration

Global ChatGPT_WebView = -1
Global ChatGPT_ProviderGadget = -1
Global ChatGPT_OpenBrowserGadget = -1
Global ChatGPT_BackGadget = -1
Global ChatGPT_ForwardGadget = -1
Global ChatGPT_ReloadGadget = -1
Global ChatGPT_HomeGadget = -1
Global ChatGPT_SelectionGadget = -1
Global ChatGPT_FileGadget = -1
Global ChatGPT_ProcedureGadget = -1
Global ChatGPT_PromptModeGadget = -1
Global ChatGPT_DiagnosticGadget = -1
Global ChatGPT_DiagnosticButton = -1
Global ChatGPT_DiagnosticAlertButton = -1
Global ChatGPT_SelectedPromptMode = #CHATGPT_Prompt_Explain
Global ChatGPT_SelectedProvider = #CHATGPT_ChatGPT
Global ChatGPT_CurrentURL$ = "https://chatgpt.com/"
Global ChatGPT_IsOpen = #False
Global ChatGPT_InsertResult = 0
Global ChatGPT_InsertRequest = 0
Global ChatGPT_CompilerPrompt$
Global ChatGPT_CompilerPromptVersion = 0

Procedure ChatGPT_DrawDiagnosticButton()
  Protected IsAlert, Focused, Label$ = "Analyze error", Width, Height
  If ChatGPT_DiagnosticButton > 0 And IsGadget(ChatGPT_DiagnosticButton) And
     ChatGPT_DiagnosticAlertButton > 0 And IsGadget(ChatGPT_DiagnosticAlertButton)
    IsAlert = Bool(ChatGPT_CompilerPrompt$ <> "")
    Focused = GetActiveGadget()
    HideGadget(ChatGPT_DiagnosticButton, IsAlert)
    HideGadget(ChatGPT_DiagnosticAlertButton, Bool(Not IsAlert))
    If IsAlert And Focused = ChatGPT_DiagnosticButton
      SetActiveGadget(ChatGPT_DiagnosticAlertButton)
    ElseIf IsAlert = #False And Focused = ChatGPT_DiagnosticAlertButton
      SetActiveGadget(ChatGPT_DiagnosticButton)
    EndIf
    If StartDrawing(CanvasOutput(ChatGPT_DiagnosticAlertButton))
      Width = OutputWidth()
      Height = OutputHeight()
      Box(0, 0, Width, Height, ToolsPanelBackColor)
      RoundBox(0, 0, Width, Height, DesktopScaledX(3), DesktopScaledY(3), RGB(105, 20, 20))
      RoundBox(1, 1, Width - 2, Height - 3, DesktopScaledX(3), DesktopScaledY(3), RGB(180, 35, 35))
      DrawingMode(#PB_2DDrawing_Transparent)
      DrawingFont(GetGadgetFont(ChatGPT_DiagnosticAlertButton))
      DrawText((Width - TextWidth(Label$)) / 2, (Height - TextHeight(Label$)) / 2, Label$, RGB(255, 255, 255))
      StopDrawing()
    EndIf
  EndIf
EndProcedure

Procedure ChatGPT_RecordCompilerError(ErrorText$, ErrorFile$)
  Protected SourceData.String
  If ChatGPT_IsOpen = #False Or Trim(ErrorText$) = ""
    ProcedureReturn
  EndIf
  If *ActiveSource And ErrorFile$ <> "" And IsEqualFile(*ActiveSource\FileName$, ErrorFile$)
    ChatGPT_IDE_ReadSource(*ActiveSource, #False, @SourceData)
  EndIf
  ChatGPT_CompilerPrompt$ = ChatGPT_IDE_BuildPrompt(#CHATGPT_Prompt_Debug, SourceData\s, ErrorText$, "Analyze this compiler error. If the supplied context is insufficient, state what is missing.")
  ChatGPT_CompilerPromptVersion + 1
  If ChatGPT_DiagnosticGadget > 0 And IsGadget(ChatGPT_DiagnosticGadget)
    SetGadgetText(ChatGPT_DiagnosticGadget, ReplaceString(ReplaceString(ErrorText$, #CR$, " "), #LF$, " "))
  EndIf
  ChatGPT_DrawDiagnosticButton()
EndProcedure

Procedure ChatGPT_FinishCompilerPrompt(Version, DialogResult)
  If DialogResult >= 0 And Version = ChatGPT_CompilerPromptVersion
    ChatGPT_CompilerPrompt$ = ""
    ChatGPT_DrawDiagnosticButton()
  EndIf
EndProcedure

Procedure.s ChatGPT_ProviderURL(Provider.i)
  Select Provider
    Case #CHATGPT_ChatGPT  : ProcedureReturn "https://chatgpt.com/"
    Case #CHATGPT_Claude   : ProcedureReturn "https://claude.ai/"
    Case #CHATGPT_Gemini   : ProcedureReturn "https://gemini.google.com/"
    Case #CHATGPT_DeepSeek : ProcedureReturn "https://chat.deepseek.com/"
    Case #CHATGPT_Qwen     : ProcedureReturn "https://chat.qwen.ai/"
  EndSelect
  ProcedureReturn "https://chatgpt.com/"
EndProcedure


Procedure ChatGPT_SelectProvider(Provider.i)
  If Provider < #CHATGPT_ChatGPT Or Provider > #CHATGPT_Qwen
    Provider = #CHATGPT_ChatGPT
  EndIf

  ChatGPT_SelectedProvider = Provider
  ChatGPT_CurrentURL$ = ChatGPT_ProviderURL(Provider)

  If ChatGPT_WebView > 0 And IsGadget(ChatGPT_WebView)
    SetGadgetText(ChatGPT_WebView, ChatGPT_CurrentURL$)
  EndIf
EndProcedure

Procedure.i ChatGPT_CreateButton(Image.i, Width.i, Fallback$)
  If IsImage(Image)
    ProcedureReturn ButtonImageGadget(#PB_Any, 0, 4, Width, 25, ImageID(Image))
  EndIf
  ProcedureReturn ButtonGadget(#PB_Any, 0, 4, Width, 25, Fallback$)
EndProcedure


Procedure ChatGPT_InsertCallback(Parameters$)
  Protected Json = ParseJSON(#PB_Any, Parameters$), Value
  If Json
    Value = JSONValue(Json)
    If JSONType(Value) = #PB_JSON_Array And JSONArraySize(Value) = 2
      If JSONType(GetJSONElement(Value, 0)) = #PB_JSON_String And JSONType(GetJSONElement(Value, 1)) = #PB_JSON_Number And GetJSONInteger(GetJSONElement(Value, 1)) = ChatGPT_InsertRequest
        If GetJSONString(GetJSONElement(Value, 0)) = "inserted"
          ChatGPT_InsertResult = 1
        Else
          ChatGPT_InsertResult = -1
        EndIf
      EndIf
    EndIf
    FreeJSON(Json)
  EndIf
  ProcedureReturn UTF8("")
EndProcedure

Procedure.s ChatGPT_InsertScript(Prompt$, Request.i)
  Protected Json = CreateJSON(#PB_Any), JSValue$
  If Json = 0 : ProcedureReturn "" : EndIf
  SetJSONString(JSONValue(Json), Prompt$)
  JSValue$ = ComposeJSON(Json)
  FreeJSON(Json)
  ProcedureReturn "(function(p){" +
    "var result='not-found';try{" +
    "var selectors=['#prompt-textarea','[data-testid=composer] [contenteditable=true]'," +
    "'[data-testid=chat-input]','[contenteditable=true][role=textbox]','textarea:not([readonly]):not([disabled])'];" +
    "var e=null,active=document.activeElement;" +
    "function usable(x){return x&&x.getClientRects().length&&!x.disabled&&!x.readOnly&&(x.tagName==='TEXTAREA'||x.isContentEditable);}" +
    "if(usable(active))e=active;" +
    "for(var i=0;i<selectors.length&&!e;i++){var a=document.querySelectorAll(selectors[i]);" +
    "for(var j=a.length-1;j>=0;j--){if(usable(a[j])){e=a[j];break;}}}" +
    "if(e){" +
    "if(e.tagName==='TEXTAREA'){" +
    "p=p.replace(/\r\n?/g,'\n');var start=e.selectionStart,end=e.selectionEnd,next=e.value.slice(0,start)+p+e.value.slice(end);" +
    "e.focus();var d=Object.getOwnPropertyDescriptor(HTMLTextAreaElement.prototype,'value');" +
    "if(d&&d.set)d.set.call(e,next);else e.value=next;" +
    "e.setSelectionRange(start+p.length,start+p.length);" +
    "e.dispatchEvent(new InputEvent('input',{bubbles:true,inputType:'insertText',data:p}));result='inserted';" +
    "}else{" +
    "var sel=window.getSelection(),range=null;" +
    "if(sel&&sel.rangeCount&&e.contains(sel.anchorNode)&&e.contains(sel.focusNode))range=sel.getRangeAt(0).cloneRange();" +
    "e.focus();if(!range){range=document.createRange();range.selectNodeContents(e);range.collapse(false);}" +
    "sel.removeAllRanges();sel.addRange(range);" +
    "if(document.execCommand('insertText',false,p))result='inserted';" +
    "}" +
    "}" +
    "}catch(err){result='error';}window.spiderAIInsertResult(result," + Str(Request) + ");" +
    "})(" + JSValue$ + ");"
EndProcedure

; Shows the complete prompt before insertion. Cancel leaves the provider untouched.
Procedure.i ChatGPT_ShowPromptDialog(Prompt$)
  Protected Dialog, Preview, InsertButton, CancelButton, Event, Result=#False, Pending=#False, Started.q, Script$
  Protected DialogWidth=760, DialogHeight=560
  Dialog = OpenWindow(#PB_Any, 0, 0, DialogWidth, DialogHeight, "Prepared AI prompt", #PB_Window_SystemMenu | #PB_Window_WindowCentered, WindowID(#WINDOW_Main))
  If Dialog = 0
    SetClipboardText(Prompt$)
    MessageRequester("AI Assistant", "The preview dialog could not be opened. The prompt was copied to the clipboard.", #FLAG_Info)
    ProcedureReturn -1
  EndIf

  TextGadget(#PB_Any, 12, 10, DialogWidth-24, 22, "Review the complete prompt. Insert places it in the current AI input field; it does not send the message.")
  Preview = EditorGadget(#PB_Any, 12, 38, DialogWidth-24, DialogHeight-92, #PB_Editor_WordWrap | #PB_Editor_ReadOnly)
  SetGadgetText(Preview, Prompt$)
  InsertButton = ButtonGadget(#PB_Any, DialogWidth-190, DialogHeight-42, 82, 28, "Einfügen")
  CancelButton = ButtonGadget(#PB_Any, DialogWidth-98, DialogHeight-42, 86, 28, "Abbrechen")
  SetActiveGadget(Preview)

  Repeat
    Event = WaitWindowEvent(100)
    Select Event
      Case #PB_Event_CloseWindow
        If EventWindow() = Dialog And Pending = #False : Break : EndIf
      Case #PB_Event_Gadget
        If EventGadget() = InsertButton And Pending = #False
          If ChatGPT_WebView < 0 Or IsGadget(ChatGPT_WebView) = 0
            MessageRequester("AI Assistant", "The AI WebView is not available. No prompt was inserted.", #FLAG_Warning)
          Else
            ChatGPT_InsertRequest + 1
            Script$ = ChatGPT_InsertScript(Prompt$, ChatGPT_InsertRequest)
            If Script$ = ""
              MessageRequester("AI Assistant", "The prompt could not be prepared for insertion.", #FLAG_Warning)
            Else
              ChatGPT_InsertResult = 0
              Pending = #True
              DisableGadget(InsertButton, #True)
              DisableGadget(CancelButton, #True)
              Started = ElapsedMilliseconds()
              WebViewExecuteScript(ChatGPT_WebView, Script$)
            EndIf
          EndIf
        ElseIf EventGadget() = CancelButton And Pending = #False
          Break
        EndIf
    EndSelect
    If Pending
      If ChatGPT_InsertResult = 1
        Result = #True
        Break
      ElseIf ChatGPT_InsertResult = -1 Or ElapsedMilliseconds() - Started > 10000
        If ChatGPT_InsertResult = -1
          MessageRequester("AI Assistant", "The input field could not be found or does not support insertion. The prompt was not submitted.", #FLAG_Warning)
        Else
          MessageRequester("AI Assistant", "The AI page did not confirm insertion. Check its input field before trying again.", #FLAG_Warning)
        EndIf
        Pending = #False
        DisableGadget(InsertButton, #False)
        DisableGadget(CancelButton, #False)
      EndIf
    EndIf
  ForEver

  CloseWindow(Dialog)
  ProcedureReturn Result
EndProcedure


Procedure.i ChatGPT_CopyIDEContext(SelectionOnly.i)
  Protected SourceData.String, Prompt$, Preview$, Result

  Result = ChatGPT_IDE_ReadSource(*ActiveSource, SelectionOnly, @SourceData)
  If Result <> #CHATGPT_IDE_Ok
    Select Result
      Case #CHATGPT_IDE_NoSource : Preview$ = "There is no active source file."
      Case #CHATGPT_IDE_NoEditor : Preview$ = "The active source has no editor."
      Case #CHATGPT_IDE_FormDesign : Preview$ = "Switch the form to code view before preparing an AI prompt."
      Case #CHATGPT_IDE_NoSelection : Preview$ = "Select a section of source code first."
      Case #CHATGPT_IDE_OutOfMemory : Preview$ = "Not enough memory to prepare the source context."
      Default : Preview$ = "The source context could not be read."
    EndSelect
    MessageRequester("AI Assistant", Preview$, #FLAG_Info)
    ProcedureReturn #False
  EndIf

  Prompt$ = ChatGPT_IDE_BuildPrompt(ChatGPT_SelectedPromptMode, SourceData\s, "", "")
  ProcedureReturn ChatGPT_ShowPromptDialog(Prompt$)
EndProcedure

Procedure.i ChatGPT_CopyProcedureContext()
  Protected SourceData.String, Prompt$, Question$, CursorPos, CursorLine, Result
  Result = ChatGPT_IDE_ReadSource(*ActiveSource, #False, @SourceData)
  If Result <> #CHATGPT_IDE_Ok
    MessageRequester("AI Assistant", "The active source file is not available in code view.", #FLAG_Info)
    ProcedureReturn #False
  EndIf
  CursorPos = ScintillaSendMessage(*ActiveSource\EditorGadget, #SCI_GETCURRENTPOS)
  CursorLine = ScintillaSendMessage(*ActiveSource\EditorGadget, #SCI_LINEFROMPOSITION, CursorPos) + 1
  Question$ = "Focus on the procedure containing the editor cursor. The cursor is on source line " + Str(CursorLine) + ". Use the complete source only to identify that procedure and its dependencies; do not propose unrelated changes."
  Prompt$ = ChatGPT_IDE_BuildPrompt(ChatGPT_SelectedPromptMode, SourceData\s, "", Question$)
  ProcedureReturn ChatGPT_ShowPromptDialog(Prompt$)
EndProcedure

Procedure.i ChatGPT_CopyDiagnosticContext()
  Protected SourceData.String, Prompt$, ErrorText$, Result, Version
  If ChatGPT_CompilerPrompt$ <> ""
    Prompt$ = ChatGPT_CompilerPrompt$
    Version = ChatGPT_CompilerPromptVersion
    Result = ChatGPT_ShowPromptDialog(Prompt$)
    ChatGPT_FinishCompilerPrompt(Version, Result)
    ProcedureReturn Result
  EndIf
  ErrorText$ = GetGadgetText(ChatGPT_DiagnosticGadget)
  If Trim(ErrorText$) = ""
    ErrorText$ = Trim(CompilerWindow_GetRecentOutput())
    If ErrorText$ <> ""
      SetGadgetText(ChatGPT_DiagnosticGadget, ErrorText$)
    Else
      MessageRequester("AI Assistant", "No compiler output is available yet. Run a compile or paste an error message into the field.", #FLAG_Info)
      ProcedureReturn #False
    EndIf
  EndIf
  Result = ChatGPT_IDE_ReadSource(*ActiveSource, #False, @SourceData)
  If Result <> #CHATGPT_IDE_Ok
    SourceData\s = ""
  EndIf
  Prompt$ = ChatGPT_IDE_BuildPrompt(#CHATGPT_Prompt_Debug, SourceData\s, ErrorText$, "Analyze this diagnostic in the context of the supplied active source. If the source is insufficient, state what is missing.")
  ProcedureReturn ChatGPT_ShowPromptDialog(Prompt$)
EndProcedure

Procedure ChatGPT_CreateFunction(*Entry.ToolsPanelEntry)

  ChatGPT_HomeGadget = ChatGPT_CreateButton(#IMAGE_ChatGPT_Home, 27, "H")
  ChatGPT_BackGadget = ChatGPT_CreateButton(#IMAGE_ChatGPT_Back, 27, "<")
  ChatGPT_ForwardGadget = ChatGPT_CreateButton(#IMAGE_ChatGPT_Forward, 27, ">")
  ChatGPT_ReloadGadget = ChatGPT_CreateButton(#IMAGE_ChatGPT_Reload, 27, "R")

  ChatGPT_ProviderGadget = ComboBoxGadget(#PB_Any, 4, 4, 210, 25)
  If ChatGPT_ProviderGadget
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "ChatGPT")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "Claude")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "Google Gemini")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "DeepSeek")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "Qwen")
    SetGadgetState(ChatGPT_ProviderGadget, ChatGPT_SelectedProvider)
  EndIf

  ; The four navigation buttons are positioned before the provider selector.
  ChatGPT_OpenBrowserGadget = ChatGPT_CreateButton(#IMAGE_WebView_OpenBrowser, 25, "...")

  ; Explicit source-context actions; no automatic upload to the provider.
  ChatGPT_SelectionGadget = ButtonGadget(#PB_Any, 4, 33, 94, 25, "Selection")
  ChatGPT_FileGadget = ButtonGadget(#PB_Any, 102, 33, 94, 25, "Current file")
  ChatGPT_ProcedureGadget = ButtonGadget(#PB_Any, 200, 33, 94, 25, "Procedure")
  ChatGPT_PromptModeGadget = ComboBoxGadget(#PB_Any, 4, 0, 180, 25)
  If ChatGPT_PromptModeGadget
    AddGadgetItem(ChatGPT_PromptModeGadget, -1, "Explain")
    AddGadgetItem(ChatGPT_PromptModeGadget, -1, "Debug")
    AddGadgetItem(ChatGPT_PromptModeGadget, -1, "Review")
    AddGadgetItem(ChatGPT_PromptModeGadget, -1, "Refactor")
    AddGadgetItem(ChatGPT_PromptModeGadget, -1, "Compatibility")
    AddGadgetItem(ChatGPT_PromptModeGadget, -1, "Documentation")
    AddGadgetItem(ChatGPT_PromptModeGadget, -1, "Optimize")
    AddGadgetItem(ChatGPT_PromptModeGadget, -1, "Generate")
    SetGadgetState(ChatGPT_PromptModeGadget, ChatGPT_SelectedPromptMode)
  EndIf
  ChatGPT_DiagnosticGadget = StringGadget(#PB_Any, 192, 0, 320, 25, "")
  ChatGPT_DiagnosticButton = ButtonGadget(#PB_Any, 518, 0, 110, 25, "Analyze error")
  ChatGPT_DiagnosticAlertButton = CanvasGadget(#PB_Any, 518, 0, 110, 25, #PB_Canvas_Keyboard | #PB_Canvas_DrawFocus)
  ChatGPT_DrawDiagnosticButton()
  If ChatGPT_SelectionGadget : GadgetToolTip(ChatGPT_SelectionGadget, "Prepare a prompt from selected source code") : EndIf
  If ChatGPT_FileGadget : GadgetToolTip(ChatGPT_FileGadget, "Prepare a prompt from the complete active source file") : EndIf
  If ChatGPT_ProcedureGadget : GadgetToolTip(ChatGPT_ProcedureGadget, "Prepare a prompt focused on the procedure at the cursor") : EndIf
  If ChatGPT_DiagnosticGadget : GadgetToolTip(ChatGPT_DiagnosticGadget, "Paste an error here, or leave empty to use the latest compiler output automatically") : EndIf
  If ChatGPT_DiagnosticButton : GadgetToolTip(ChatGPT_DiagnosticButton, "Analyze the error together with the active source file") : EndIf
  If ChatGPT_DiagnosticAlertButton : GadgetToolTip(ChatGPT_DiagnosticAlertButton, "Analyze the error together with the active source file") : EndIf

  If ChatGPT_BackGadget : GadgetToolTip(ChatGPT_BackGadget, Language("ChatGPT", "Back")) : EndIf
  If ChatGPT_ForwardGadget : GadgetToolTip(ChatGPT_ForwardGadget, Language("ChatGPT", "Forward")) : EndIf
  If ChatGPT_ReloadGadget : GadgetToolTip(ChatGPT_ReloadGadget, Language("ChatGPT", "Reload")) : EndIf
  If ChatGPT_HomeGadget : GadgetToolTip(ChatGPT_HomeGadget, Language("ChatGPT", "Home")) : EndIf
  If ChatGPT_OpenBrowserGadget : GadgetToolTip(ChatGPT_OpenBrowserGadget, Language("ChatGPT", "OpenBrowser")) : EndIf

  ; Independent from the SpiderBasic debugger WebView and its callbacks.
  ChatGPT_WebView = WebViewGadget(#PB_Any, 0, 62, 0, 0)
  If ChatGPT_WebView
    BindWebViewCallback(ChatGPT_WebView, "spiderAIInsertResult", @ChatGPT_InsertCallback())
    ChatGPT_IsOpen = #True
    SetGadgetText(ChatGPT_WebView, ChatGPT_CurrentURL$)
  Else
    ChatGPT_WebView = -1
    ChatGPT_IsOpen = #False
    MessageRequester(Language("Misc", "Error"), Language("Misc", "WebViewCreateFailed"), #FLAG_Error)
  EndIf

EndProcedure


Procedure ChatGPT_DestroyFunction(*Entry.ToolsPanelEntry)

  If ChatGPT_WebView > 0 And IsGadget(ChatGPT_WebView)
    UnbindWebViewCallback(ChatGPT_WebView, "spiderAIInsertResult")
    FreeGadget(ChatGPT_WebView)
  EndIf

  ChatGPT_WebView = -1
  ChatGPT_ProviderGadget = -1
  ChatGPT_OpenBrowserGadget = -1
  ChatGPT_BackGadget = -1
  ChatGPT_ForwardGadget = -1
  ChatGPT_ReloadGadget = -1
  ChatGPT_HomeGadget = -1
  ChatGPT_SelectionGadget = -1
  ChatGPT_FileGadget = -1
  ChatGPT_ProcedureGadget = -1
  ChatGPT_PromptModeGadget = -1
  ChatGPT_DiagnosticGadget = -1
  ChatGPT_DiagnosticButton = -1
  ChatGPT_DiagnosticAlertButton = -1
  ChatGPT_IsOpen = #False
  ChatGPT_CompilerPrompt$ = ""

EndProcedure


Procedure ChatGPT_ResizeHandler(*Entry.ToolsPanelEntry, PanelWidth, PanelHeight)

  Protected WebViewHeight, ProviderWidth, X, ButtonY, WebViewY, FunctionY, PromptY
  Protected NavX, NavY, ProviderX, BrowserX, DiagnosticWidth

  ; Wide layout: navigation, provider selector and external-browser button share one row.
  ; Narrow layout: navigation remains on row one; provider selector moves to row two.
  NavX = 4
  NavY = 4

  If PanelWidth >= 500
    ProviderX = 124
    ProviderWidth = PanelWidth - 165
    If ProviderWidth < 100 : ProviderWidth = 100 : EndIf
    BrowserX = ProviderX + ProviderWidth + 4
    ButtonY = 4
    FunctionY = 33
    WebViewY = 62
  Else
    ProviderX = 4
    ProviderWidth = PanelWidth - 37
    If ProviderWidth < 0 : ProviderWidth = 0 : EndIf
    BrowserX = ProviderX + ProviderWidth + 4
    ButtonY = 33
    FunctionY = 62
    WebViewY = 91
  EndIf

  If ChatGPT_HomeGadget > 0 And IsGadget(ChatGPT_HomeGadget)
    ResizeGadget(ChatGPT_HomeGadget, NavX, NavY, 27, 25)
  EndIf
  NavX + 29
  If ChatGPT_BackGadget > 0 And IsGadget(ChatGPT_BackGadget)
    ResizeGadget(ChatGPT_BackGadget, NavX, NavY, 27, 25)
  EndIf
  NavX + 29
  If ChatGPT_ForwardGadget > 0 And IsGadget(ChatGPT_ForwardGadget)
    ResizeGadget(ChatGPT_ForwardGadget, NavX, NavY, 27, 25)
  EndIf
  NavX + 29
  If ChatGPT_ReloadGadget > 0 And IsGadget(ChatGPT_ReloadGadget)
    ResizeGadget(ChatGPT_ReloadGadget, NavX, NavY, 27, 25)
  EndIf

  If ChatGPT_ProviderGadget > 0 And IsGadget(ChatGPT_ProviderGadget)
    ResizeGadget(ChatGPT_ProviderGadget, ProviderX, ButtonY, ProviderWidth, 25)
  EndIf
  If ChatGPT_OpenBrowserGadget > 0 And IsGadget(ChatGPT_OpenBrowserGadget)
    ResizeGadget(ChatGPT_OpenBrowserGadget, BrowserX, ButtonY, 25, 25)
  EndIf

  If ChatGPT_SelectionGadget > 0 And IsGadget(ChatGPT_SelectionGadget)
    ResizeGadget(ChatGPT_SelectionGadget, 4, FunctionY, 94, 25)
  EndIf
  If ChatGPT_FileGadget > 0 And IsGadget(ChatGPT_FileGadget)
    ResizeGadget(ChatGPT_FileGadget, 102, FunctionY, 94, 25)
  EndIf

  If ChatGPT_ProcedureGadget > 0 And IsGadget(ChatGPT_ProcedureGadget)
    ResizeGadget(ChatGPT_ProcedureGadget, 200, FunctionY, 94, 25)
  EndIf
  ; Keep the prompt controls in a dedicated row below the WebView.
  PromptY = PanelHeight - 29
  If PromptY < WebViewY + 25 : PromptY = WebViewY + 25 : EndIf
  If ChatGPT_PromptModeGadget > 0 And IsGadget(ChatGPT_PromptModeGadget)
    ResizeGadget(ChatGPT_PromptModeGadget, 4, PromptY, 180, 25)
  EndIf
  DiagnosticWidth = PanelWidth - 306
  If DiagnosticWidth < 40 : DiagnosticWidth = 40 : EndIf
  If ChatGPT_DiagnosticGadget > 0 And IsGadget(ChatGPT_DiagnosticGadget)
    ResizeGadget(ChatGPT_DiagnosticGadget, 192, PromptY, DiagnosticWidth, 25)
  EndIf
  If ChatGPT_DiagnosticButton > 0 And IsGadget(ChatGPT_DiagnosticButton)
    ResizeGadget(ChatGPT_DiagnosticButton, 196 + DiagnosticWidth, PromptY, 106, 25)
  EndIf
  If ChatGPT_DiagnosticAlertButton > 0 And IsGadget(ChatGPT_DiagnosticAlertButton)
    ResizeGadget(ChatGPT_DiagnosticAlertButton, 196 + DiagnosticWidth, PromptY, 106, 25)
    ChatGPT_DrawDiagnosticButton()
  EndIf

  If ChatGPT_WebView > 0 And IsGadget(ChatGPT_WebView)
    WebViewHeight = PromptY - WebViewY - 4
    If WebViewHeight < 0 : WebViewHeight = 0 : EndIf
    ResizeGadget(ChatGPT_WebView, 0, WebViewY, PanelWidth, WebViewHeight)
  EndIf

EndProcedure


Procedure ChatGPT_EventHandler(*Entry.ToolsPanelEntry, EventGadgetID)

  If ChatGPT_ProviderGadget > 0 And EventGadgetID = ChatGPT_ProviderGadget
    ChatGPT_SelectProvider(GetGadgetState(ChatGPT_ProviderGadget))
  ElseIf ChatGPT_BackGadget > 0 And EventGadgetID = ChatGPT_BackGadget
    If ChatGPT_WebView > 0 And IsGadget(ChatGPT_WebView)
      WebViewExecuteScript(ChatGPT_WebView, "history.back();")
    EndIf
  ElseIf ChatGPT_ForwardGadget > 0 And EventGadgetID = ChatGPT_ForwardGadget
    If ChatGPT_WebView > 0 And IsGadget(ChatGPT_WebView)
      WebViewExecuteScript(ChatGPT_WebView, "history.forward();")
    EndIf
  ElseIf ChatGPT_ReloadGadget > 0 And EventGadgetID = ChatGPT_ReloadGadget
    If ChatGPT_WebView > 0 And IsGadget(ChatGPT_WebView)
      WebViewExecuteScript(ChatGPT_WebView, "location.reload();")
    EndIf
  ElseIf ChatGPT_HomeGadget > 0 And EventGadgetID = ChatGPT_HomeGadget
    ChatGPT_SelectProvider(ChatGPT_SelectedProvider)
  ElseIf ChatGPT_OpenBrowserGadget > 0 And EventGadgetID = ChatGPT_OpenBrowserGadget
    OpenSpiderWebBrowser(ChatGPT_CurrentURL$)
  ElseIf ChatGPT_SelectionGadget > 0 And EventGadgetID = ChatGPT_SelectionGadget
    ChatGPT_CopyIDEContext(#True)
  ElseIf ChatGPT_FileGadget > 0 And EventGadgetID = ChatGPT_FileGadget
    ChatGPT_CopyIDEContext(#False)
  ElseIf ChatGPT_PromptModeGadget > 0 And EventGadgetID = ChatGPT_PromptModeGadget
    ChatGPT_SelectedPromptMode = GetGadgetState(ChatGPT_PromptModeGadget)
  ElseIf ChatGPT_ProcedureGadget > 0 And EventGadgetID = ChatGPT_ProcedureGadget
    ChatGPT_CopyProcedureContext()
  ElseIf ChatGPT_DiagnosticButton > 0 And EventGadgetID = ChatGPT_DiagnosticButton
    ChatGPT_CopyDiagnosticContext()
  ElseIf ChatGPT_DiagnosticAlertButton > 0 And EventGadgetID = ChatGPT_DiagnosticAlertButton
    If EventType() = #PB_EventType_LeftClick Or
       (EventType() = #PB_EventType_KeyDown And (GetGadgetAttribute(ChatGPT_DiagnosticAlertButton, #PB_Canvas_Key) = #PB_Shortcut_Return Or GetGadgetAttribute(ChatGPT_DiagnosticAlertButton, #PB_Canvas_Key) = #PB_Shortcut_Space))
      ChatGPT_CopyDiagnosticContext()
    EndIf
  EndIf

EndProcedure


Procedure ChatGPT_PreferenceStart(*Entry.ToolsPanelEntry)
EndProcedure

Procedure ChatGPT_PreferenceApply(*Entry.ToolsPanelEntry)
EndProcedure

Procedure ChatGPT_PreferenceCreate(*Entry.ToolsPanelEntry)
EndProcedure

Procedure ChatGPT_PreferenceDestroy(*Entry.ToolsPanelEntry)
EndProcedure

Procedure ChatGPT_PreferenceEvents(*Entry.ToolsPanelEntry, EventGadgetID)
EndProcedure

Procedure ChatGPT_PreferenceChanged(*Entry.ToolsPanelEntry, IsConfigOpen)
EndProcedure


;- Register the AI assistant as an additional integrated ToolsPanel tab.

Define ChatGPT_VT.ToolsPanelFunctions

ChatGPT_VT\CreateFunction      = @ChatGPT_CreateFunction()
ChatGPT_VT\DestroyFunction     = @ChatGPT_DestroyFunction()
ChatGPT_VT\ResizeHandler       = @ChatGPT_ResizeHandler()
ChatGPT_VT\EventHandler        = @ChatGPT_EventHandler()
ChatGPT_VT\PreferenceStart     = @ChatGPT_PreferenceStart()
ChatGPT_VT\PreferenceApply     = @ChatGPT_PreferenceApply()
ChatGPT_VT\PreferenceCreate    = @ChatGPT_PreferenceCreate()
ChatGPT_VT\PreferenceDestroy   = @ChatGPT_PreferenceDestroy()
ChatGPT_VT\PreferenceEvents    = @ChatGPT_PreferenceEvents()
ChatGPT_VT\PreferenceChanged   = @ChatGPT_PreferenceChanged()

AddElement(AvailablePanelTools())
AvailablePanelTools()\FunctionsVT          = @ChatGPT_VT
AvailablePanelTools()\NeedPreferences      = 0
AvailablePanelTools()\NeedConfiguration    = 0
AvailablePanelTools()\PreferencesWidth     = 320
AvailablePanelTools()\PreferencesHeight    = 80
AvailablePanelTools()\NeedDestroyFunction  = 1
AvailablePanelTools()\ToolID$              = "ChatGPT"
AvailablePanelTools()\PanelTitle$          = "ChatGPT"
AvailablePanelTools()\ToolName$            = "ChatGPT"
AvailablePanelTools()\PanelTabOrder        = 0
AvailablePanelTools()\ToolWindowWidth      = 1100
AvailablePanelTools()\ToolWindowHeight     = 760
AvailablePanelTools()\ToolMinWindowWidth   = 640
AvailablePanelTools()\ToolMinWindowHeight  = 480
