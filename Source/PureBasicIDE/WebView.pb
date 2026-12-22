Procedure WebView_CreateFunction(*Entry.ToolsPanelEntry)
  
  StringGadget(#GADGET_WebView_Url, 4, 4, 0, 25, "", #PB_String_ReadOnly)
  ButtonImageGadget(#GADGET_WebView_OpenBrowser, 0, 4, 25, 25, ImageID(#IMAGE_WebView_OpenBrowser))
  If WebViewGadget(#GADGET_WebView_WebView, 0, 33, 1090, 620, #PB_WebView_Debug)
    BindWebViewCallback(#GADGET_WebView_WebView, "spiderDebug", @WebView_Callback())
    WebViewOpen = #True
  Else
    WebViewOpen = #False
    MessageRequester(Language("Misc", "Error"), "WebView-Gadget konnte nicht erstellt werden.", #FLAG_Error)
  EndIf
EndProcedure

Procedure WebView_DestroyFunction(*Entry.ToolsPanelEntry)
  
  CompilerIf #SpiderBasic And #CompileWindows
    If WebView_TestServerID
      sbWebServer::Stop(WebView_TestServerID)
      WebView_TestServerID = 0
      WebView_TestRoot$ = ""
    EndIf
  CompilerEndIf
  If IsGadget(#GADGET_WebView_WebView)
    UnbindWebViewCallback(#GADGET_WebView_WebView, "spiderDebug")
    CompilerIf #SpiderBasic And #CompileWindows
      UnbindWebViewCallback(#GADGET_WebView_WebView, "pwaDiagnostics")
    CompilerEndIf
  EndIf
  WebViewOpen = #False
EndProcedure


Procedure WebView_ResizeHandler(*Entry.ToolsPanelEntry, PanelWidth, PanelHeight)
  Protected UrlWidth, WebViewHeight
  
  If IsGadget(#GADGET_WebView_Url)
    UrlWidth = PanelWidth - 35
    If UrlWidth < 0 : UrlWidth = 0 : EndIf
    ResizeGadget(#GADGET_WebView_Url, #PB_Ignore, #PB_Ignore, UrlWidth, #PB_Ignore)
  EndIf
  
  If IsGadget(#GADGET_WebView_OpenBrowser)
    ResizeGadget(#GADGET_WebView_OpenBrowser, PanelWidth - 27, #PB_Ignore, #PB_Ignore, #PB_Ignore)
  EndIf
  
  CompilerIf #SpiderBasic And #CompileWindows
    If IsGadget(#GADGET_WebView_TestStart)
      ResizeGadget(#GADGET_WebView_TestStart, 4, 33, 150, #PB_Ignore)
      ResizeGadget(#GADGET_WebView_Diagnose, 160, 33, 180, #PB_Ignore)
      ResizeGadget(#GADGET_WebView_DiagOnline, 4, 86, PanelWidth / 4 - 8, #PB_Ignore)
      ResizeGadget(#GADGET_WebView_DiagWorker, PanelWidth / 4, 86, PanelWidth / 4 - 8, #PB_Ignore)
      ResizeGadget(#GADGET_WebView_DiagCache, PanelWidth / 2, 86, PanelWidth / 4 - 8, #PB_Ignore)