; --------------------------------------------------------------------------------------------
; ChatGPTIntegration.pb
; Integrated ChatGPT tab for SpiderBasic Studio PWA.
;
; This is an initial, isolated ToolsPanel implementation. It deliberately does not automate
; ChatGPT input, access credentials, or transfer source code. Context transfer will be added
; separately after the embedded page has been confirmed to work.
; --------------------------------------------------------------------------------------------

#CHATGPT_URL$ = "https://chatgpt.com/"

Global ChatGPT_WebView = -1
Global ChatGPT_UrlGadget = -1
Global ChatGPT_OpenBrowserGadget = -1
Global ChatGPT_IsOpen = #False

Procedure ChatGPT_CreateFunction(*Entry.ToolsPanelEntry)

  ChatGPT_UrlGadget = StringGadget(#PB_Any, 4, 4, 0, 25, #CHATGPT_URL$, #PB_String_ReadOnly)
  ChatGPT_OpenBrowserGadget = ButtonImageGadget(#PB_Any, 0, 4, 25, 25, ImageID(#IMAGE_WebView_OpenBrowser))

  ; Keep the ChatGPT page separate from the existing SpiderBasic debugger WebView.
  ; No spiderDebug callback is registered here.
  ChatGPT_WebView = WebViewGadget(#PB_Any, 0, 33, 0, 0)
  If ChatGPT_WebView
    SetGadgetText(ChatGPT_WebView, #CHATGPT_URL$)
    ChatGPT_IsOpen = #True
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
  ChatGPT_UrlGadget = -1
  ChatGPT_OpenBrowserGadget = -1
  ChatGPT_IsOpen = #False

EndProcedure


Procedure ChatGPT_ResizeHandler(*Entry.ToolsPanelEntry, PanelWidth, PanelHeight)

  Protected UrlWidth, WebViewHeight

  If ChatGPT_UrlGadget >= 0 And IsGadget(ChatGPT_UrlGadget)
    UrlWidth = PanelWidth - 35
    If UrlWidth < 0 : UrlWidth = 0 : EndIf
    ResizeGadget(ChatGPT_UrlGadget, 4, 4, UrlWidth, 25)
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

  If EventGadgetID = ChatGPT_OpenBrowserGadget
    OpenSpiderWebBrowser(#CHATGPT_URL$)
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


;- Register ChatGPT as an additional integrated ToolsPanel tab.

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
AvailablePanelTools()\PanelTabOrder        = 6
AvailablePanelTools()\ToolWindowWidth      = 1100
AvailablePanelTools()\ToolWindowHeight     = 760
AvailablePanelTools()\ToolMinWindowWidth   = 640
AvailablePanelTools()\ToolMinWindowHeight  = 480
