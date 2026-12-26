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
Global ChatGPT_SelectedProvider = #CHATGPT_ChatGPT
Global ChatGPT_CurrentURL$ = "https://chatgpt.com/"
Global ChatGPT_IsOpen = #False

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


Procedure ChatGPT_CreateFunction(*Entry.ToolsPanelEntry)

  ChatGPT_ProviderGadget = ComboBoxGadget(#PB_Any, 4, 4, 210, 25)
  If ChatGPT_ProviderGadget
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "ChatGPT")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "Claude")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "Google Gemini")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "DeepSeek")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "Qwen")
    SetGadgetState(ChatGPT_ProviderGadget, ChatGPT_SelectedProvider)
  EndIf

  ; Compact navigation controls for the embedded browser.
  ChatGPT_BackGadget = ChatGPT_CreateButton(#IMAGE_ChatGPT_Back, 27, "<")
  ChatGPT_ForwardGadget = ChatGPT_CreateButton(#IMAGE_ChatGPT_Forward, 27, ">")
  ChatGPT_ReloadGadget = ChatGPT_CreateButton(#IMAGE_ChatGPT_Reload, 27, "R")
  ChatGPT_HomeGadget = ChatGPT_CreateButton(#IMAGE_ChatGPT_Home, 27, "H")
  ChatGPT_OpenBrowserGadget = ChatGPT_CreateButton(#IMAGE_WebView_OpenBrowser, 25, "...")

  If ChatGPT_BackGadget : GadgetToolTip(ChatGPT_BackGadget, Language("ChatGPT", "Back")) : EndIf
  If ChatGPT_ForwardGadget : GadgetToolTip(ChatGPT_ForwardGadget, Language("ChatGPT", "Forward")) : EndIf
  If ChatGPT_ReloadGadget : GadgetToolTip(ChatGPT_ReloadGadget, Language("ChatGPT", "Reload")) : EndIf
  If ChatGPT_HomeGadget : GadgetToolTip(ChatGPT_HomeGadget, Language("ChatGPT", "Home")) : EndIf
  If ChatGPT_OpenBrowserGadget : GadgetToolTip(ChatGPT_OpenBrowserGadget, Language("ChatGPT", "OpenBrowser")) : EndIf

  ; Independent from the SpiderBasic debugger WebView and its callbacks.
  ChatGPT_WebView = WebViewGadget(#PB_Any, 0, 33, 0, 0)
  If ChatGPT_WebView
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
    FreeGadget(ChatGPT_WebView)
  EndIf

  ChatGPT_WebView = -1
  ChatGPT_ProviderGadget = -1
  ChatGPT_OpenBrowserGadget = -1
  ChatGPT_BackGadget = -1
  ChatGPT_ForwardGadget = -1
  ChatGPT_ReloadGadget = -1
  ChatGPT_HomeGadget = -1
  ChatGPT_IsOpen = #False

EndProcedure


Procedure ChatGPT_ResizeHandler(*Entry.ToolsPanelEntry, PanelWidth, PanelHeight)

  Protected WebViewHeight, ProviderWidth, X, ButtonY, WebViewY

  If PanelWidth < 285
    ProviderWidth = PanelWidth - 8
    If ProviderWidth < 0 : ProviderWidth = 0 : EndIf
    X = 4
    ButtonY = 33
    WebViewY = 62
  Else
    ProviderWidth = PanelWidth - 165
    X = ProviderWidth + 8
    ButtonY = 4
    WebViewY = 33
  EndIf

  If ChatGPT_ProviderGadget > 0 And IsGadget(ChatGPT_ProviderGadget)
    ResizeGadget(ChatGPT_ProviderGadget, 4, 4, ProviderWidth, 25)
  EndIf

  If ChatGPT_BackGadget > 0 And IsGadget(ChatGPT_BackGadget)
    ResizeGadget(ChatGPT_BackGadget, X, ButtonY, 27, 25)
  EndIf
  X + 29
  If ChatGPT_ForwardGadget > 0 And IsGadget(ChatGPT_ForwardGadget)
    ResizeGadget(ChatGPT_ForwardGadget, X, ButtonY, 27, 25)
  EndIf
  X + 29
  If ChatGPT_ReloadGadget > 0 And IsGadget(ChatGPT_ReloadGadget)
    ResizeGadget(ChatGPT_ReloadGadget, X, ButtonY, 27, 25)
  EndIf
  X + 29
  If ChatGPT_HomeGadget > 0 And IsGadget(ChatGPT_HomeGadget)
    ResizeGadget(ChatGPT_HomeGadget, X, ButtonY, 27, 25)
  EndIf

  X + 29
  If ChatGPT_OpenBrowserGadget > 0 And IsGadget(ChatGPT_OpenBrowserGadget)
    ResizeGadget(ChatGPT_OpenBrowserGadget, X, ButtonY, 25, 25)
  EndIf

  If ChatGPT_WebView > 0 And IsGadget(ChatGPT_WebView)
    WebViewHeight = PanelHeight - WebViewY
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
