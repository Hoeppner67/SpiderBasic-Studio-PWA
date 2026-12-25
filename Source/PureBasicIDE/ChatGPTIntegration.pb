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

  If ChatGPT_WebView >= 0 And IsGadget(ChatGPT_WebView)
    SetGadgetText(ChatGPT_WebView, ChatGPT_CurrentURL$)
  EndIf
EndProcedure


Procedure ChatGPT_CreateFunction(*Entry.ToolsPanelEntry)

  ChatGPT_ProviderGadget = ComboBoxGadget(#PB_Any, 4, 4, 210, 25)
  If ChatGPT_ProviderGadget >= 0
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "ChatGPT")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "Claude")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "Google Gemini")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "DeepSeek")
    AddGadgetItem(ChatGPT_ProviderGadget, -1, "Qwen")
    SetGadgetState(ChatGPT_ProviderGadget, ChatGPT_SelectedProvider)
  EndIf

  ChatGPT_OpenBrowserGadget = ButtonImageGadget(#PB_Any, 0, 4, 25, 25, ImageID(#IMAGE_WebView_OpenBrowser))

  ; Independent from the SpiderBasic debugger WebView and its callbacks.
  ChatGPT_WebView = WebViewGadget(#PB_Any, 0, 33, 0, 0)
  If ChatGPT_WebView >= 0
    ChatGPT_IsOpen = #True
    SetGadgetText(ChatGPT_WebView, ChatGPT_CurrentURL$)
  Else
    ChatGPT_WebView = -1
    ChatGPT_IsOpen = #False
    MessageRequester(Language("Misc", "Error"), Language("Misc", "WebViewCreateFailed"), #FLAG_Error)
  EndIf

EndProcedure


Procedure ChatGPT_DestroyFunction(*Entry.ToolsPanelEntry)

  If ChatGPT_WebView >= 0 And IsGadget(ChatGPT_WebView)
    FreeGadget(ChatGPT_WebView)
  EndIf

  ChatGPT_WebView = -1
  ChatGPT_ProviderGadget = -1
  ChatGPT_OpenBrowserGadget = -1
  ChatGPT_IsOpen = #False

EndProcedure


Procedure ChatGPT_ResizeHandler(*Entry.ToolsPanelEntry, PanelWidth, PanelHeight)

  Protected WebViewHeight, ProviderWidth

  ProviderWidth = PanelWidth - 39
  If ProviderWidth < 120 : ProviderWidth = 120 : EndIf

  If ChatGPT_ProviderGadget >= 0 And IsGadget(ChatGPT_ProviderGadget)
    ResizeGadget(ChatGPT_ProviderGadget, 4, 4, ProviderWidth, 25)
  EndIf

  If ChatGPT_OpenBrowserGadget >= 0 And IsGadget(ChatGPT_OpenBrowserGadget)
    ResizeGadget(ChatGPT_OpenBrowserGadget, PanelWidth - 27, 4, 25, 25)
  EndIf

  If ChatGPT_WebView >= 0 And IsGadget(ChatGPT_WebView)
    WebViewHeight = PanelHeight - 35
    If WebViewHeight < 0 : WebViewHeight = 0 : EndIf
    ResizeGadget(ChatGPT_WebView, 0, 33, PanelWidth, WebViewHeight)
  EndIf

EndProcedure


Procedure ChatGPT_EventHandler(*Entry.ToolsPanelEntry, EventGadgetID)

  If EventGadgetID = ChatGPT_ProviderGadget
    ChatGPT_SelectProvider(GetGadgetState(ChatGPT_ProviderGadget))
  ElseIf EventGadgetID = ChatGPT_OpenBrowserGadget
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
AvailablePanelTools()\PanelTitle$          = "KI-Assistent"
AvailablePanelTools()\ToolName$            = "KI-Assistent"
AvailablePanelTools()\PanelTabOrder        = 6
AvailablePanelTools()\ToolWindowWidth      = 1100
AvailablePanelTools()\ToolWindowHeight     = 760
AvailablePanelTools()\ToolMinWindowWidth   = 640
AvailablePanelTools()\ToolMinWindowHeight  = 480
