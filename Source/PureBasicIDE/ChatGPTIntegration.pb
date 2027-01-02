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
  #CHATGPT_OpenWebUI
EndEnumeration

Global ChatGPT_WebView = -1
Global ChatGPT_ProviderGadget = -1
Global ChatGPT_SettingsGadget = -1
Global ChatGPT_OpenWebUIURL$ = ""
Global ChatGPT_OpenWebUIConfigured = #False
Global ChatGPT_OpenBrowserGadget = -1
Global ChatGPT_BackGadget = -1
Global ChatGPT_ForwardGadget = -1
Global ChatGPT_ReloadGadget = -1
Global ChatGPT_HomeGadget = -1
Global ChatGPT_SelectionGadget = -1
Global ChatGPT_FileGadget = -1
Global ChatGPT_ProcedureGadget = -1
Global ChatGPT_ErrorGadget = -1
Global ChatGPT_ErrorAlertGadget = -1
Global ChatGPT_PromptsLabelGadget = -1
Global ChatGPT_PromptsFont = -1
Global ChatGPT_PromptModeGadget = -1
Global ChatGPT_DiagnosticGadget = -1
Global ChatGPT_DiagnosticButton = -1
Global ChatGPT_DiagnosticAlertButton = -1
Global ChatGPT_SelectedPromptMode = #CHATGPT_Prompt_FixGitHub
Global ChatGPT_SelectedProvider = #CHATGPT_ChatGPT
Global ChatGPT_CurrentURL$ = "https://chatgpt.com/"
Global ChatGPT_IsOpen = #False
Global ChatGPT_InsertResult = 0
Global ChatGPT_InsertRequest = 0
Global ChatGPT_CompilerPrompt$
Global ChatGPT_CompilerError$
Global ChatGPT_CompilerFixPrompt$
Global ChatGPT_CompilerPromptVersion = 0
Global ChatGPT_ErrorAlert = #False

Declare.s ChatGPT_InsertScript(Prompt$, Request.i)
Declare ChatGPT_SelectProvider(Provider.i)

Procedure ChatGPT_DrawAlertButton(Button, AlertButton, Label$, IsAlert)
  Protected Focused, Width, Height
  If Button > 0 And IsGadget(Button) And AlertButton > 0 And IsGadget(AlertButton)
    Focused = GetActiveGadget()
    HideGadget(Button, IsAlert)
    HideGadget(AlertButton, Bool(Not IsAlert))
    If IsAlert And Focused = Button
      SetActiveGadget(AlertButton)
    ElseIf IsAlert = #False And Focused = AlertButton
      SetActiveGadget(Button)
    EndIf
    If StartDrawing(CanvasOutput(AlertButton))
      Width = OutputWidth()
      Height = OutputHeight()
      Box(0, 0, Width, Height, ToolsPanelBackColor)
      RoundBox(0, 0, Width, Height, DesktopScaledX(3), DesktopScaledY(3), RGB(105, 20, 20))
      RoundBox(1, 1, Width - 2, Height - 3, DesktopScaledX(3), DesktopScaledY(3), RGB(180, 35, 35))
      DrawingMode(#PB_2DDrawing_Transparent)
      DrawingFont(GetGadgetFont(AlertButton))
      DrawText((Width - TextWidth(Label$)) / 2, (Height - TextHeight(Label$)) / 2, Label$, RGB(255, 255, 255))
      StopDrawing()
    EndIf
  EndIf
EndProcedure

Procedure ChatGPT_DrawDiagnosticButton()
  ChatGPT_DrawAlertButton(ChatGPT_DiagnosticButton, ChatGPT_DiagnosticAlertButton,
                          Language("ChatGPT", "AnalyzeError"), Bool(ChatGPT_CompilerPrompt$ <> ""))
EndProcedure

Procedure ChatGPT_DrawErrorButton()
  ChatGPT_DrawAlertButton(ChatGPT_ErrorGadget, ChatGPT_ErrorAlertGadget, "Error", ChatGPT_ErrorAlert)
EndProcedure

; Insert plain compiler diagnostic text at the current cursor in the provider chat.
Procedure.i ChatGPT_InsertCompilerError()
  Protected Script$, Started.q
  If ChatGPT_CompilerError$ = ""
    MessageRequester(Language("ChatGPT", "Title"), "No compiler error is available.", #FLAG_Info)
    ProcedureReturn #False
  EndIf
  If ChatGPT_WebView < 0 Or IsGadget(ChatGPT_WebView) = 0
    MessageRequester(Language("ChatGPT", "Title"), Language("ChatGPT", "WebViewUnavailable"), #FLAG_Warning)
    ProcedureReturn #False
  EndIf
  ChatGPT_InsertRequest + 1
  Script$ = ChatGPT_InsertScript(ChatGPT_CompilerError$, ChatGPT_InsertRequest)
  If Script$ = "" : ProcedureReturn #False : EndIf
  ChatGPT_InsertResult = 0
  WebViewExecuteScript(ChatGPT_WebView, Script$)
  Started = ElapsedMilliseconds()
  Repeat
    WindowEvent()
    Delay(10)
  Until ChatGPT_InsertResult <> 0 Or ElapsedMilliseconds() - Started > 5000
  ProcedureReturn Bool(ChatGPT_InsertResult = 1)
EndProcedure

; Capture errors only while the assistant is open and attach matching source.
Procedure ChatGPT_RecordCompilerError(ErrorText$, ErrorFile$)
  Protected SourceData.String
  If ChatGPT_IsOpen = #False Or Trim(ErrorText$) = ""
    ProcedureReturn
  EndIf
  If *ActiveSource And ErrorFile$ <> "" And IsEqualFile(*ActiveSource\FileName$, ErrorFile$)
    ChatGPT_IDE_ReadSource(*ActiveSource, #False, @SourceData)
  EndIf
  ; Keep one English file header; the compiler message may already contain a German file line.
  ChatGPT_CompilerError$ = Trim(ErrorText$)
  ChatGPT_CompilerError$ = ReplaceString(ChatGPT_CompilerError$, "Datei: " + ErrorFile$ + #CRLF$, "")
  ChatGPT_CompilerError$ = ReplaceString(ChatGPT_CompilerError$, "Datei: " + ErrorFile$ + #LF$, "")
  ChatGPT_CompilerError$ = ReplaceString(ChatGPT_CompilerError$, "Zeile ", "Line ")
  ChatGPT_CompilerError$ = ReplaceString(ChatGPT_CompilerError$, "Modul nicht gefunden:", "Module not found:")
  ChatGPT_CompilerError$ = "File: " + ErrorFile$ + #CRLF$ + Trim(ChatGPT_CompilerError$)
  ChatGPT_CompilerPrompt$ = ChatGPT_IDE_BuildPrompt(#CHATGPT_Prompt_Debug, SourceData\s, ErrorText$, "Analyze this compiler error. If the supplied context is insufficient, state what is missing.")
  ChatGPT_CompilerFixPrompt$ = ChatGPT_IDE_BuildPrompt(#CHATGPT_Prompt_FixGitHub, SourceData\s, ErrorText$, "")
  ChatGPT_CompilerPromptVersion + 1
  ChatGPT_ErrorAlert = #True
  If ChatGPT_DiagnosticGadget > 0 And IsGadget(ChatGPT_DiagnosticGadget)
    SetGadgetText(ChatGPT_DiagnosticGadget, ReplaceString(ReplaceString(ErrorText$, #CR$, " "), #LF$, " "))
  EndIf
  ChatGPT_DrawDiagnosticButton()
  ChatGPT_DrawErrorButton()
EndProcedure

; Do not clear a newer error if it arrived while the prompt dialog was open.
Procedure ChatGPT_FinishCompilerPrompt(Version, DialogResult)
  If DialogResult >= 0 And Version = ChatGPT_CompilerPromptVersion
    ChatGPT_CompilerPrompt$ = ""
    ChatGPT_CompilerFixPrompt$ = ""
    ChatGPT_CompilerError$ = ""
    ChatGPT_ErrorAlert = #False
    ChatGPT_DrawDiagnosticButton()
    ChatGPT_DrawErrorButton()
  EndIf
EndProcedure

Procedure.s ChatGPT_ProviderURL(Provider.i)
  Select Provider
    Case #CHATGPT_ChatGPT  : ProcedureReturn "https://chatgpt.com/"
    Case #CHATGPT_Claude   : ProcedureReturn "https://claude.ai/"
    Case #CHATGPT_Gemini   : ProcedureReturn "https://gemini.google.com/"
    Case #CHATGPT_DeepSeek : ProcedureReturn "https://chat.deepseek.com/"
    Case #CHATGPT_Qwen     : ProcedureReturn "https://chat.qwen.ai/"
    Case #CHATGPT_OpenWebUI : ProcedureReturn ChatGPT_OpenWebUIURL$
  EndSelect
  ProcedureReturn "https://chatgpt.com/"
EndProcedure


Procedure ChatGPT_ConfigureOpenWebUI()
  Protected Address$
  Address$ = InputRequester("Open WebUI Settings", "Open WebUI server URL:", ChatGPT_OpenWebUIURL$)
  If Address$ = "" : ProcedureReturn : EndIf
  Address$ = Trim(Address$)
  If FindString(Address$, "http://") <> 1 And FindString(Address$, "https://") <> 1
    MessageRequester("Open WebUI Settings", "Please enter a URL starting with http:// or https://.", #FLAG_Warning)
    ProcedureReturn
  EndIf
  ; Store the endpoint in the existing IDE preferences file.
  If OpenPreferences(PreferencesFile$)
    PreferenceGroup("ChatGPT")
    WritePreferenceString("OpenWebUI_URL", Address$)
    ClosePreferences()
  Else
    MessageRequester("Open WebUI Settings", "The IDE preferences file could not be opened. The address was not saved.", #FLAG_Error)
    ProcedureReturn
  EndIf
  ChatGPT_OpenWebUIURL$ = Address$
  ChatGPT_OpenWebUIConfigured = #True
  If ChatGPT_ProviderGadget > 0 And IsGadget(ChatGPT_ProviderGadget)
    If CountGadgetItems(ChatGPT_ProviderGadget) = 5
      AddGadgetItem(ChatGPT_ProviderGadget, -1, "Open WebUI")
    EndIf
  EndIf
  If ChatGPT_SelectedProvider = #CHATGPT_OpenWebUI
    ChatGPT_SelectProvider(#CHATGPT_OpenWebUI)
  EndIf
EndProcedure

Procedure ChatGPT_SelectProvider(Provider.i)
  If Provider < #CHATGPT_ChatGPT Or Provider > #CHATGPT_OpenWebUI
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


; Match asynchronous WebView responses to the current insertion request.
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

; Insert into a supported provider editor without submitting the prompt.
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
  Dialog = OpenWindow(#PB_Any, 0, 0, DialogWidth, DialogHeight, Language("ChatGPT", "PreviewTitle"), #PB_Window_SystemMenu | #PB_Window_WindowCentered, WindowID(#WINDOW_Main))
  If Dialog = 0
    SetClipboardText(Prompt$)
    MessageRequester(Language("ChatGPT", "Title"), Language("ChatGPT", "PreviewFailed"), #FLAG_Info)
    ProcedureReturn -1
  EndIf

  TextGadget(#PB_Any, 12, 10, DialogWidth-24, 22, Language("ChatGPT", "PreviewInstructions"))
  Preview = EditorGadget(#PB_Any, 12, 38, DialogWidth-24, DialogHeight-92, #PB_Editor_WordWrap | #PB_Editor_ReadOnly)
  SetGadgetText(Preview, Prompt$)
  InsertButton = ButtonGadget(#PB_Any, DialogWidth-190, DialogHeight-42, 82, 28, Language("ChatGPT", "Insert"))
  CancelButton = ButtonGadget(#PB_Any, DialogWidth-98, DialogHeight-42, 86, 28, Language("ChatGPT", "Cancel"))
  SetActiveGadget(Preview)

  Repeat
    Event = WaitWindowEvent(100)
    Select Event
      Case #PB_Event_CloseWindow
        If EventWindow() = Dialog And Pending = #False : Break : EndIf
      Case #PB_Event_Gadget
        If EventGadget() = InsertButton And Pending = #False
          If ChatGPT_WebView < 0 Or IsGadget(ChatGPT_WebView) = 0
            MessageRequester(Language("ChatGPT", "Title"), Language("ChatGPT", "WebViewUnavailable"), #FLAG_Warning)
          Else
            ChatGPT_InsertRequest + 1
            Script$ = ChatGPT_InsertScript(Prompt$, ChatGPT_InsertRequest)
            If Script$ = ""
              MessageRequester(Language("ChatGPT", "Title"), Language("ChatGPT", "PrepareFailed"), #FLAG_Warning)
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
          MessageRequester(Language("ChatGPT", "Title"), Language("ChatGPT", "InsertFailed"), #FLAG_Warning)
        Else
          MessageRequester(Language("ChatGPT", "Title"), Language("ChatGPT", "InsertTimeout"), #FLAG_Warning)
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
  Protected SourceData.String, Prompt$, Preview$, ErrorText$, Result

  Result = ChatGPT_IDE_ReadSource(*ActiveSource, SelectionOnly, @SourceData)
  If Result <> #CHATGPT_IDE_Ok
    Select Result
      Case #CHATGPT_IDE_NoSource : Preview$ = Language("ChatGPT", "NoSource")
      Case #CHATGPT_IDE_NoEditor : Preview$ = Language("ChatGPT", "NoEditor")
      Case #CHATGPT_IDE_FormDesign : Preview$ = Language("ChatGPT", "FormDesign")
      Case #CHATGPT_IDE_NoSelection : Preview$ = Language("ChatGPT", "NoSelection")
      Case #CHATGPT_IDE_OutOfMemory : Preview$ = Language("ChatGPT", "OutOfMemory")
      Default : Preview$ = Language("ChatGPT", "ReadFailed")
    EndSelect
    MessageRequester(Language("ChatGPT", "Title"), Preview$, #FLAG_Info)
    ProcedureReturn #False
  EndIf

  If ChatGPT_SelectedPromptMode = #CHATGPT_Prompt_FixGitHub And IsGadget(ChatGPT_DiagnosticGadget)
    ErrorText$ = GetGadgetText(ChatGPT_DiagnosticGadget)
  EndIf
  Prompt$ = ChatGPT_IDE_BuildPrompt(ChatGPT_SelectedPromptMode, SourceData\s, ErrorText$, "")
  ProcedureReturn ChatGPT_ShowPromptDialog(Prompt$)
EndProcedure

; Supply the cursor line so the provider can identify the relevant procedure.
Procedure.i ChatGPT_CopyProcedureContext()
  Protected SourceData.String, Prompt$, Question$, ErrorText$, CursorPos, CursorLine, Result
  Result = ChatGPT_IDE_ReadSource(*ActiveSource, #False, @SourceData)
  If Result <> #CHATGPT_IDE_Ok
    MessageRequester(Language("ChatGPT", "Title"), Language("ChatGPT", "NoCodeView"), #FLAG_Info)
    ProcedureReturn #False
  EndIf
  CursorPos = ScintillaSendMessage(*ActiveSource\EditorGadget, #SCI_GETCURRENTPOS)
  CursorLine = ScintillaSendMessage(*ActiveSource\EditorGadget, #SCI_LINEFROMPOSITION, CursorPos) + 1
  Question$ = "Focus on the procedure containing the editor cursor. The cursor is on source line " + Str(CursorLine) + ". Use the complete source only to identify that procedure and its dependencies; do not propose unrelated changes."
  If ChatGPT_SelectedPromptMode = #CHATGPT_Prompt_FixGitHub And IsGadget(ChatGPT_DiagnosticGadget)
    ErrorText$ = GetGadgetText(ChatGPT_DiagnosticGadget)
  EndIf
  Prompt$ = ChatGPT_IDE_BuildPrompt(ChatGPT_SelectedPromptMode, SourceData\s, ErrorText$, Question$)
  ProcedureReturn ChatGPT_ShowPromptDialog(Prompt$)
EndProcedure

; Prefer the captured compiler error, then the entered or recent output.
Procedure.i ChatGPT_CopyDiagnosticContext()
  Protected SourceData.String, Prompt$, ErrorText$, Result, Version
  If ChatGPT_CompilerPrompt$ <> ""
    If ChatGPT_SelectedPromptMode = #CHATGPT_Prompt_FixGitHub
      Prompt$ = ChatGPT_CompilerFixPrompt$
    Else
      Prompt$ = ChatGPT_CompilerPrompt$
    EndIf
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
      MessageRequester(Language("ChatGPT", "Title"), Language("ChatGPT", "NoCompilerOutput"), #FLAG_Info)
      ProcedureReturn #False
    EndIf
  EndIf
  Result = ChatGPT_IDE_ReadSource(*ActiveSource, #False, @SourceData)
  If Result <> #CHATGPT_IDE_Ok
    SourceData\s = ""
  EndIf
  If ChatGPT_SelectedPromptMode = #CHATGPT_Prompt_FixGitHub
    Prompt$ = ChatGPT_IDE_BuildPrompt(#CHATGPT_Prompt_FixGitHub, SourceData\s, ErrorText$, "")
  Else
    Prompt$ = ChatGPT_IDE_BuildPrompt(#CHATGPT_Prompt_Debug, SourceData\s, ErrorText$, "Analyze this diagnostic in the context of the supplied active source. If the source is insufficient, state what is missing.")
  EndIf
  ProcedureReturn ChatGPT_ShowPromptDialog(Prompt$)
EndProcedure

Procedure ChatGPT_CreateFunction(*Entry.ToolsPanelEntry)
  Protected Mode

  ; Load the optional Open WebUI endpoint from the existing IDE preferences.
  ChatGPT_OpenWebUIURL$ = ""
  ChatGPT_OpenWebUIConfigured = #False
  If OpenPreferences(PreferencesFile$)
    PreferenceGroup("ChatGPT")
    ChatGPT_OpenWebUIURL$ = Trim(ReadPreferenceString("OpenWebUI_URL", ""))
    ClosePreferences()
  EndIf
  If Left(ChatGPT_OpenWebUIURL$, 7) = "http://" Or Left(ChatGPT_OpenWebUIURL$, 8) = "https://"
    ChatGPT_OpenWebUIConfigured = #True
  Else
    ChatGPT_OpenWebUIURL$ = ""
  EndIf

  ChatGPT_HomeGadget = ChatGPT_CreateButton(#IMAGE_ChatGPT_Home, 27, "H")
  ChatGPT_BackGadget = ChatGPT_CreateButton(#IMAGE_ChatGPT_Back, 27, "<")
  ChatGPT_ForwardGadget = ChatGPT_CreateButton(#IMAGE_ChatGPT_Forward, 27, ">")
  ChatGPT_ReloadGadget = ChatGPT_CreateButton(#IMAGE_ChatGPT_Reload, 27, "R")

  ChatGPT_SettingsGadget = ChatGPT_CreateButton(#IMAGE_ChatGPT_Settings, 25, "")

  ChatGPT_ProviderGadget = ComboBoxGadget(#PB_Any, 4, 4, 210, 25)
  If ChatGPT_ProviderGadget
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "ChatGPT")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "Claude")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "Google Gemini")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "DeepSeek")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "Qwen")
    If ChatGPT_OpenWebUIURL$ <> ""
      AddGadgetItem(ChatGPT_ProviderGadget, -1, "Open WebUI")
    EndIf
    If ChatGPT_SelectedProvider = #CHATGPT_OpenWebUI And ChatGPT_OpenWebUIURL$ = ""
      ChatGPT_SelectedProvider = #CHATGPT_ChatGPT
    EndIf
    SetGadgetState(ChatGPT_ProviderGadget, ChatGPT_SelectedProvider)
  EndIf

  ; The four navigation buttons are positioned before the provider selector.
  ChatGPT_OpenBrowserGadget = ChatGPT_CreateButton(#IMAGE_WebView_OpenBrowser, 25, "...")

  ; Prompt context actions; no automatic upload to the provider.
  ChatGPT_PromptsLabelGadget = TextGadget(#PB_Any, 4, 36, 58, 19, "Prompts:")
  ChatGPT_PromptsFont = LoadFont(#PB_Any, "Segoe UI", 10, #PB_Font_Bold)
  If ChatGPT_PromptsLabelGadget > 0 And ChatGPT_PromptsFont > 0
    SetGadgetFont(ChatGPT_PromptsLabelGadget, FontID(ChatGPT_PromptsFont))
  EndIf
  ChatGPT_SelectionGadget = ButtonGadget(#PB_Any, 66, 33, 94, 25, Language("ChatGPT", "Selection"))
  ChatGPT_FileGadget = ButtonGadget(#PB_Any, 164, 33, 94, 25, Language("ChatGPT", "CurrentFile"))
  ChatGPT_ProcedureGadget = ButtonGadget(#PB_Any, 262, 33, 94, 25, Language("ChatGPT", "Procedure"))
  ChatGPT_ErrorGadget = ButtonGadget(#PB_Any, 0, 33, 72, 25, "Error")
  ChatGPT_ErrorAlertGadget = CanvasGadget(#PB_Any, 0, 33, 72, 25, #PB_Canvas_Keyboard | #PB_Canvas_DrawFocus)
  ChatGPT_DrawErrorButton()
  ChatGPT_PromptModeGadget = ComboBoxGadget(#PB_Any, 4, 0, 180, 25)
  If ChatGPT_PromptModeGadget
    AddGadgetItem(ChatGPT_PromptModeGadget, -1, Language("ChatGPT", "ModeFixGitHub"))
    For Mode = #CHATGPT_Prompt_Explain To #CHATGPT_Prompt_Generate
      AddGadgetItem(ChatGPT_PromptModeGadget, -1, Language("ChatGPT", "Mode" + ChatGPT_PromptModeName(Mode)))
    Next
    If ChatGPT_SelectedPromptMode = #CHATGPT_Prompt_FixGitHub
      SetGadgetState(ChatGPT_PromptModeGadget, 0)
    Else
      SetGadgetState(ChatGPT_PromptModeGadget, ChatGPT_SelectedPromptMode + 1)
    EndIf
  EndIf
  ChatGPT_DiagnosticGadget = StringGadget(#PB_Any, 192, 0, 320, 25, "")
  ChatGPT_DiagnosticButton = ButtonGadget(#PB_Any, 518, 0, 110, 25, Language("ChatGPT", "AnalyzeError"))
  ChatGPT_DiagnosticAlertButton = CanvasGadget(#PB_Any, 518, 0, 110, 25, #PB_Canvas_Keyboard | #PB_Canvas_DrawFocus)
  ChatGPT_DrawDiagnosticButton()
  If ChatGPT_SelectionGadget : GadgetToolTip(ChatGPT_SelectionGadget, Language("ChatGPT", "SelectionTip")) : EndIf
  If ChatGPT_FileGadget : GadgetToolTip(ChatGPT_FileGadget, Language("ChatGPT", "CurrentFileTip")) : EndIf
  If ChatGPT_ProcedureGadget : GadgetToolTip(ChatGPT_ProcedureGadget, Language("ChatGPT", "ProcedureTip")) : EndIf
  If ChatGPT_ErrorGadget : GadgetToolTip(ChatGPT_ErrorGadget, "Insert the latest compiler error into the chat input") : EndIf
  If ChatGPT_ErrorAlertGadget : GadgetToolTip(ChatGPT_ErrorAlertGadget, "Insert the latest compiler error into the chat input") : EndIf
  If ChatGPT_DiagnosticGadget : GadgetToolTip(ChatGPT_DiagnosticGadget, Language("ChatGPT", "DiagnosticTip")) : EndIf
  If ChatGPT_DiagnosticButton : GadgetToolTip(ChatGPT_DiagnosticButton, Language("ChatGPT", "AnalyzeErrorTip")) : EndIf
  If ChatGPT_DiagnosticAlertButton : GadgetToolTip(ChatGPT_DiagnosticAlertButton, Language("ChatGPT", "AnalyzeErrorTip")) : EndIf

  If ChatGPT_BackGadget : GadgetToolTip(ChatGPT_BackGadget, Language("ChatGPT", "Back")) : EndIf
  If ChatGPT_ForwardGadget : GadgetToolTip(ChatGPT_ForwardGadget, Language("ChatGPT", "Forward")) : EndIf
  If ChatGPT_ReloadGadget : GadgetToolTip(ChatGPT_ReloadGadget, Language("ChatGPT", "Reload")) : EndIf
  If ChatGPT_HomeGadget : GadgetToolTip(ChatGPT_HomeGadget, Language("ChatGPT", "Home")) : EndIf
  If ChatGPT_OpenBrowserGadget : GadgetToolTip(ChatGPT_OpenBrowserGadget, Language("ChatGPT", "OpenBrowser")) : EndIf
  If ChatGPT_SettingsGadget : GadgetToolTip(ChatGPT_SettingsGadget, "Configure Open WebUI server address") : EndIf
  CompilerIf #CompileWindows
    If IsGadget(ChatGPT_BackGadget) And GadgetType(ChatGPT_BackGadget) = #PB_GadgetType_ButtonImage : SetGadgetText(ChatGPT_BackGadget, Language("ChatGPT", "Back")) : EndIf
    If IsGadget(ChatGPT_ForwardGadget) And GadgetType(ChatGPT_ForwardGadget) = #PB_GadgetType_ButtonImage : SetGadgetText(ChatGPT_ForwardGadget, Language("ChatGPT", "Forward")) : EndIf
    If IsGadget(ChatGPT_ReloadGadget) And GadgetType(ChatGPT_ReloadGadget) = #PB_GadgetType_ButtonImage : SetGadgetText(ChatGPT_ReloadGadget, Language("ChatGPT", "Reload")) : EndIf
    If IsGadget(ChatGPT_HomeGadget) And GadgetType(ChatGPT_HomeGadget) = #PB_GadgetType_ButtonImage : SetGadgetText(ChatGPT_HomeGadget, Language("ChatGPT", "Home")) : EndIf
    If IsGadget(ChatGPT_OpenBrowserGadget) And GadgetType(ChatGPT_OpenBrowserGadget) = #PB_GadgetType_ButtonImage : SetGadgetText(ChatGPT_OpenBrowserGadget, Language("ChatGPT", "OpenBrowser")) : EndIf
  CompilerEndIf

  ; Independent from the SpiderBasic debugger WebView and its callbacks.
  ChatGPT_WebView = WebViewGadget(#PB_Any, 0, 62, 0, 0)
  If ChatGPT_WebView
    BindWebViewCallback(ChatGPT_WebView, "spiderAIInsertResult", @ChatGPT_InsertCallback())
    ChatGPT_IsOpen = #True
    SetGadgetText(ChatGPT_WebView, ChatGPT_CurrentURL$)
  Else
    ChatGPT_WebView = -1
    ChatGPT_IsOpen = #False
    MessageRequester(Language("Misc", "Error"), Language("ChatGPT", "WebViewCreateFailed"), #FLAG_Error)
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
  ChatGPT_ErrorGadget = -1
  ChatGPT_ErrorAlertGadget = -1
  ChatGPT_ErrorAlert = #False
  ChatGPT_PromptsLabelGadget = -1
  If ChatGPT_PromptsFont > 0 And IsFont(ChatGPT_PromptsFont) : FreeFont(ChatGPT_PromptsFont) : EndIf
  ChatGPT_PromptsFont = -1
  ChatGPT_PromptModeGadget = -1
  ChatGPT_DiagnosticGadget = -1
  ChatGPT_DiagnosticButton = -1
  ChatGPT_DiagnosticAlertButton = -1
  ChatGPT_IsOpen = #False
  ChatGPT_CompilerPrompt$ = ""
  ChatGPT_CompilerFixPrompt$ = ""
  ChatGPT_CompilerError$ = ""

EndProcedure


Procedure.i ChatGPT_ControlWidth(Gadget, Label$, Minimum, Padding)
  Protected Width = Minimum, Font
  If IsGadget(ChatGPT_DiagnosticAlertButton) And StartDrawing(CanvasOutput(ChatGPT_DiagnosticAlertButton))
    Font = GetGadgetFont(Gadget)
    If Font : DrawingFont(Font) : EndIf
    Width = Max(Width, DesktopUnscaledX(TextWidth(Label$)) + Padding)
    StopDrawing()
  EndIf
  ProcedureReturn Width
EndProcedure

Procedure ChatGPT_ResizeHandler(*Entry.ToolsPanelEntry, PanelWidth, PanelHeight)

  Protected WebViewHeight, ProviderWidth, X, ButtonY, WebViewY, FunctionY, PromptY, Index, Width
  Protected NavX, NavY, ProviderX, BrowserX, DiagnosticWidth, DiagnosticButtonWidth, ModeWidth, Rows
  Protected DiagnosticY, DiagnosticX, ButtonX, ButtonRowY, Mode, AvailableWidth
  Protected Dim ActionGadgets(2)

  ; Wide layout: navigation, provider selector and external-browser button share one row.
  ; Narrow layout: navigation remains on row one; provider selector moves to row two.
  NavX = 4
  NavY = 4

  If PanelWidth >= 500
    ProviderX = 124
    ; Reserve space for both the external-browser and settings buttons.
    ProviderWidth = PanelWidth - 194
    If ProviderWidth < 100 : ProviderWidth = 100 : EndIf
    BrowserX = ProviderX + ProviderWidth + 4
    ButtonY = 4
    FunctionY = 33
  Else
    ProviderX = 4
    ; Keep both buttons inside the panel in the compact layout as well.
    ProviderWidth = PanelWidth - 66
    If ProviderWidth < 0 : ProviderWidth = 0 : EndIf
    BrowserX = ProviderX + ProviderWidth + 4
    ButtonY = 33
    FunctionY = 62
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
  If ChatGPT_SettingsGadget > 0 And IsGadget(ChatGPT_SettingsGadget)
    ResizeGadget(ChatGPT_SettingsGadget, BrowserX + 29, ButtonY, 25, 25)
  EndIf

  AvailableWidth = Max(0, PanelWidth - 8)
  ActionGadgets(0) = ChatGPT_SelectionGadget
  ActionGadgets(1) = ChatGPT_FileGadget
  ActionGadgets(2) = ChatGPT_ProcedureGadget
  If ChatGPT_PromptsLabelGadget > 0 And IsGadget(ChatGPT_PromptsLabelGadget)
    ResizeGadget(ChatGPT_PromptsLabelGadget, 4, FunctionY + 3, 58, 19)
  EndIf
  X = 66
  For Index = 0 To 2
    If ActionGadgets(Index) > 0 And IsGadget(ActionGadgets(Index))
      Width = ChatGPT_ControlWidth(ActionGadgets(Index), GetGadgetText(ActionGadgets(Index)), 94, 24)
      Width = Min(Width, AvailableWidth)
      If X > 4 And X + Width > PanelWidth - 4
        X = 4
        FunctionY + 29
      EndIf
      ResizeGadget(ActionGadgets(Index), X, FunctionY, Width, 25)
      X + Width + 4
    EndIf
  Next
  If ChatGPT_ErrorGadget > 0 And IsGadget(ChatGPT_ErrorGadget)
    ResizeGadget(ChatGPT_ErrorGadget, Max(4, PanelWidth - 76), FunctionY, 72, 25)
  EndIf
  If ChatGPT_ErrorAlertGadget > 0 And IsGadget(ChatGPT_ErrorAlertGadget)
    ResizeGadget(ChatGPT_ErrorAlertGadget, Max(4, PanelWidth - 76), FunctionY, 72, 25)
    ChatGPT_DrawErrorButton()
  EndIf
  WebViewY = FunctionY + 29

  ModeWidth = 180
  If ChatGPT_PromptModeGadget > 0 And IsGadget(ChatGPT_PromptModeGadget)
    For Mode = 0 To CountGadgetItems(ChatGPT_PromptModeGadget) - 1
      ModeWidth = ChatGPT_ControlWidth(ChatGPT_PromptModeGadget, GetGadgetItemText(ChatGPT_PromptModeGadget, Mode), ModeWidth, 42)
    Next
  EndIf
  ModeWidth = Min(ModeWidth, AvailableWidth)
  DiagnosticButtonWidth = Min(ChatGPT_ControlWidth(ChatGPT_DiagnosticButton, Language("ChatGPT", "AnalyzeError"), 106, 24), AvailableWidth)
  Rows = 1
  If ModeWidth + DiagnosticButtonWidth + 56 > AvailableWidth
    Rows = 2
    If DiagnosticButtonWidth + 44 > AvailableWidth : Rows = 3 : EndIf
  EndIf
  PromptY = PanelHeight - Rows * 29
  If PromptY < WebViewY + 25 : PromptY = WebViewY + 25 : EndIf
  If ChatGPT_PromptModeGadget > 0 And IsGadget(ChatGPT_PromptModeGadget)
    ResizeGadget(ChatGPT_PromptModeGadget, 4, PromptY, ModeWidth, 25)
  EndIf
  DiagnosticX = 4
  DiagnosticY = PromptY
  If Rows = 1
    DiagnosticX = 4 + ModeWidth + 8
  Else
    DiagnosticY + 29
  EndIf
  ButtonRowY = DiagnosticY
  If Rows = 3
    DiagnosticWidth = AvailableWidth
    ButtonX = 4
    ButtonRowY + 29
  Else
    DiagnosticWidth = Max(0, PanelWidth - 4 - DiagnosticX - DiagnosticButtonWidth - 4)
    ButtonX = DiagnosticX + DiagnosticWidth + 4
  EndIf
  If ChatGPT_DiagnosticGadget > 0 And IsGadget(ChatGPT_DiagnosticGadget)
    ResizeGadget(ChatGPT_DiagnosticGadget, DiagnosticX, DiagnosticY, DiagnosticWidth, 25)
  EndIf
  If ChatGPT_DiagnosticButton > 0 And IsGadget(ChatGPT_DiagnosticButton)
    ResizeGadget(ChatGPT_DiagnosticButton, ButtonX, ButtonRowY, DiagnosticButtonWidth, 25)
  EndIf
  If ChatGPT_DiagnosticAlertButton > 0 And IsGadget(ChatGPT_DiagnosticAlertButton)
    ResizeGadget(ChatGPT_DiagnosticAlertButton, ButtonX, ButtonRowY, DiagnosticButtonWidth, 25)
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
  ElseIf ChatGPT_SettingsGadget > 0 And EventGadgetID = ChatGPT_SettingsGadget
    ChatGPT_ConfigureOpenWebUI()
  ElseIf ChatGPT_SelectionGadget > 0 And EventGadgetID = ChatGPT_SelectionGadget
    ChatGPT_CopyIDEContext(#True)
  ElseIf ChatGPT_FileGadget > 0 And EventGadgetID = ChatGPT_FileGadget
    ChatGPT_CopyIDEContext(#False)
  ElseIf ChatGPT_PromptModeGadget > 0 And EventGadgetID = ChatGPT_PromptModeGadget
    If GetGadgetState(ChatGPT_PromptModeGadget) = 0
      ChatGPT_SelectedPromptMode = #CHATGPT_Prompt_FixGitHub
    ElseIf GetGadgetState(ChatGPT_PromptModeGadget) > 0
      ChatGPT_SelectedPromptMode = GetGadgetState(ChatGPT_PromptModeGadget) - 1
    EndIf
  ElseIf ChatGPT_ProcedureGadget > 0 And EventGadgetID = ChatGPT_ProcedureGadget
    ChatGPT_CopyProcedureContext()
  ElseIf ChatGPT_ErrorGadget > 0 And EventGadgetID = ChatGPT_ErrorGadget
    ChatGPT_InsertCompilerError()
  ElseIf ChatGPT_ErrorAlertGadget > 0 And EventGadgetID = ChatGPT_ErrorAlertGadget
    If EventType() = #PB_EventType_LeftClick Or
       (EventType() = #PB_EventType_KeyDown And (GetGadgetAttribute(ChatGPT_ErrorAlertGadget, #PB_Canvas_Key) = #PB_Shortcut_Return Or GetGadgetAttribute(ChatGPT_ErrorAlertGadget, #PB_Canvas_Key) = #PB_Shortcut_Space))
      ChatGPT_ErrorAlert = #False
      ChatGPT_DrawErrorButton()
      ChatGPT_InsertCompilerError()
    EndIf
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
