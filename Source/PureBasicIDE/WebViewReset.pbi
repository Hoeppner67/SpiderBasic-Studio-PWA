CompilerIf #CompileWindows
  Structure WebViewResetHandler
    *VTable
    References.l
    Stage.i
  EndStructure

  Global WebViewResetPending, WebViewResetOrigin$

  DeclareDLL.l WebViewReset_QueryInterface(*This.WebViewResetHandler, *IID, *Object.Integer)
  DeclareDLL.l WebViewReset_AddRef(*This.WebViewResetHandler)
  DeclareDLL.l WebViewReset_Release(*This.WebViewResetHandler)
  DeclareDLL.l WebViewReset_Invoke(*This.WebViewResetHandler, ErrorCode.l, *Result)
  Declare.i WebViewReset_Command(Core.ICoreWebView2, Method$, Parameters$, Stage)

  DataSection
    WebViewReset_IUnknown:
    Data.l $00000000
    Data.w $0000, $0000
    Data.b $C0, $00, $00, $00, $00, $00, $00, $46
    WebViewReset_CompletedIID:
    Data.l $5C4889F0
    Data.w $5EF6, $4C5A
    Data.b $95, $2C, $D8, $F1, $B9, $2D, $05, $74
    WebViewReset_VTable:
    Data.i @WebViewReset_QueryInterface(), @WebViewReset_AddRef(), @WebViewReset_Release(), @WebViewReset_Invoke()
  EndDataSection

  ProcedureDLL.l WebViewReset_QueryInterface(*This.WebViewResetHandler, *IID, *Object.Integer)
    If *Object = 0 : ProcedureReturn $80004003 : EndIf
    *Object\i = 0
    If *IID And (CompareMemory(*IID, ?WebViewReset_IUnknown, 16) Or
                 CompareMemory(*IID, ?WebViewReset_CompletedIID, 16))
      *Object\i = *This
      WebViewReset_AddRef(*This)
      ProcedureReturn #S_OK
    EndIf
    ProcedureReturn $80004002
  EndProcedure

  ProcedureDLL.l WebViewReset_AddRef(*This.WebViewResetHandler)
    *This\References + 1
    ProcedureReturn *This\References
  EndProcedure

  ProcedureDLL.l WebViewReset_Release(*This.WebViewResetHandler)
    Protected References = *This\References - 1
    *This\References = References
    If References = 0 : FreeStructure(*This) : EndIf
    ProcedureReturn References
  EndProcedure

  Procedure WebViewReset_Finish(Error$)
    WebViewResetPending = #False
    If IsGadget(#GADGET_WebView_Reset)
      DisableGadget(#GADGET_WebView_Reset, #False)
    EndIf
    If Error$ <> ""
      MessageRequester(Language("Misc", "Error"), Error$, #FLAG_Error)
    EndIf
  EndProcedure

  Procedure.i WebViewReset_Core()
    Protected Controller.ICoreWebView2Controller, Core.ICoreWebView2
    If IsGadget(#GADGET_WebView_WebView)
      Controller = GetGadgetAttribute(#GADGET_WebView_WebView, #PB_WebView_ICoreController)
      If Controller And Controller\get_CoreWebView2(@Core) = #S_OK
        ProcedureReturn Core
      EndIf
    EndIf
    ProcedureReturn 0
  EndProcedure

  Procedure.s WebViewReset_Source(Core.ICoreWebView2)
    Protected *URL, URL$
    If Core\get_Source(@*URL) = #S_OK And *URL
      URL$ = PeekS(*URL, -1, #PB_Unicode)
      CoTaskMemFree_(*URL)
    EndIf
    ProcedureReturn URL$
  EndProcedure

  Procedure.i WebViewReset_Command(Core.ICoreWebView2, Method$, Parameters$, Stage)
    Protected *Handler.WebViewResetHandler, Result.l
    *Handler = AllocateStructure(WebViewResetHandler)
    If *Handler = 0 : ProcedureReturn #False : EndIf
    *Handler\VTable = ?WebViewReset_VTable
    *Handler\References = 1
    *Handler\Stage = Stage
    Result = Core\CallDevToolsProtocolMethod(Method$, Parameters$, *Handler)
    WebViewReset_Release(*Handler)
    ProcedureReturn Bool(Result = #S_OK)
  EndProcedure

  ProcedureDLL.l WebViewReset_Invoke(*This.WebViewResetHandler, ErrorCode.l, *Result)
    Protected Core.ICoreWebView2, Result$, Started
    If *Result : Result$ = PeekS(*Result, -1, #PB_Unicode) : EndIf
    If ErrorCode < 0
      If *This\Stage = 3
        WebViewReset_Finish(Language("ToolsPanel", "WebViewResetReloadFailed"))
        ProcedureReturn #S_OK
      EndIf
      WebViewReset_Finish(LanguagePattern("ToolsPanel", "WebViewResetFailed", "%error%", "0x" + Hex(ErrorCode)))
      ProcedureReturn #S_OK
    EndIf
    If FindString(Result$, ~"\"error\"")
      WebViewReset_Finish(LanguagePattern("ToolsPanel", "WebViewResetFailed", "%error%", Result$))
      ProcedureReturn #S_OK
    EndIf
    Core = WebViewReset_Core()
    If Core = 0
      WebViewReset_Finish(LanguagePattern("ToolsPanel", "WebViewResetFailed", "%error%", "WebView"))
      ProcedureReturn #S_OK
    EndIf
    Select *This\Stage
      Case 1
        Started = WebViewReset_Command(Core, "Network.clearBrowserCache", "{}", 2)
        If Not Started
          WebViewReset_Finish(LanguagePattern("ToolsPanel", "WebViewResetFailed", "%error%", "HTTP cache"))
        EndIf
      Case 2
        If sbWebServer::OriginForURL(WebViewReset_Source(Core)) = WebViewResetOrigin$
          Started = WebViewReset_Command(Core, "Page.reload", ~"{\"ignoreCache\":true}", 3)
          If Not Started : WebViewReset_Finish(Language("ToolsPanel", "WebViewResetReloadFailed")) : EndIf
        Else
          WebViewReset_Finish("")
        EndIf
      Case 3
        WebViewReset_Finish("")
    EndSelect
    Core\Release()
    ProcedureReturn #S_OK
  EndProcedure

  Procedure WebView_Reset()
    Protected Core.ICoreWebView2, Origin$, Started
    If WebViewResetPending : ProcedureReturn : EndIf
    Core = WebViewReset_Core()
    If Core
      Origin$ = sbWebServer::OriginForURL(WebViewReset_Source(Core))
    EndIf
    If Origin$ = ""
      If Core : Core\Release() : EndIf
      MessageRequester(Language("ToolsPanel", "WebViewReset"), Language("ToolsPanel", "WebViewResetUnavailable"), #FLAG_Error)
      ProcedureReturn
    EndIf
    If MessageRequester(Language("ToolsPanel", "WebViewReset"),
                        LanguagePattern("ToolsPanel", "WebViewResetConfirm", "%origin%", Origin$),
                        #PB_MessageRequester_YesNo | #FLAG_Question | #MB_DEFBUTTON2) = #PB_MessageRequester_Yes
      If sbWebServer::OriginForURL(WebViewReset_Source(Core)) <> Origin$
        Core\Release()
        MessageRequester(Language("ToolsPanel", "WebViewReset"), Language("ToolsPanel", "WebViewResetUnavailable"), #FLAG_Error)
        ProcedureReturn
      EndIf
      WebViewResetPending = #True
      WebViewResetOrigin$ = Origin$
      DisableGadget(#GADGET_WebView_Reset, #True)
      Started = WebViewReset_Command(Core, "Storage.clearDataForOrigin",
                                     ~"{\"origin\":\"" + Origin$ + ~"\",\"storageTypes\":\"all\"}", 1)
      If Not Started
        WebViewReset_Finish(LanguagePattern("ToolsPanel", "WebViewResetFailed", "%error%", "WebView"))
      EndIf
    EndIf
    Core\Release()
  EndProcedure
CompilerEndIf
