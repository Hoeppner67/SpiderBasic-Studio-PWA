; --------------------------------------------------------------------------------------------
;  SpiderBasic WebView diagnostics window
;  Kept separate from the IDE's integrated WebView to reduce IDE update coupling.
; --------------------------------------------------------------------------------------------


  Global DiagWindow = 0
  Global DiagUrlGadget = 0
  Global DiagOpenButton = 0
  Global DiagRunButton = 0
  Global DiagBrowserButton = 0
  Global DiagBrowserImage = 0
  Global DiagDotGreen = 0
  Global DiagDotRed = 0
  Global DiagDotYellow = 0
  Global DiagDotGray = 0
  Global DiagServerDot = 0
  Global DiagHtmlDot = 0
  Global DiagWorkerDot = 0
  Global DiagCacheDot = 0
  Global DiagManifestDot = 0
  Global DiagServerLabel = 0
  Global DiagHtmlLabel = 0
  Global DiagWorkerLabel = 0
  Global DiagCacheLabel = 0
  Global DiagManifestLabel = 0
  Global DiagWorkerStatus$ = Language("PWADiagnostics", "NotChecked")
  Global DiagCacheStatus$ = Language("PWADiagnostics", "NotChecked")
  Global DiagManifestStatus$ = Language("PWADiagnostics", "NotChecked")
  Global DiagServerStatus$ = Language("PWADiagnostics", "Server") + ": " + Language("PWADiagnostics", "Stopped")
  Global DiagHtmlStatus$ = Language("PWADiagnostics", "HTML") + ": " + Language("PWADiagnostics", "NotLoaded")

  Declare PWA_Diagnostics_UpdateStatusDisplay()
  Declare PWA_Diagnostics_DiagnosticsCallback(JsonParameters$)
  Global DiagWebViewGadget = 0
  Global DiagServerID = 0
  Global DiagRootPath$ = ""
  Global DiagRuntimePath$ = ""

  Procedure PWA_Diagnostics_StopServer()
    If DiagServerID
      sbWebServer::Stop(DiagServerID)
      DiagServerID = 0
    EndIf
    DiagRootPath$ = ""
    If DiagUrlGadget And IsGadget(DiagUrlGadget)
      SetGadgetText(DiagUrlGadget, "")
    EndIf
    If DiagWebViewGadget And IsGadget(DiagWebViewGadget)
      SetGadgetText(DiagWebViewGadget, "")
    EndIf
    DiagServerStatus$ = Language("PWADiagnostics", "Server") + ": " + Language("PWADiagnostics", "Stopped")
    DiagHtmlStatus$ = Language("PWADiagnostics", "HTML") + ": " + Language("PWADiagnostics", "NotLoaded")
    PWA_Diagnostics_UpdateStatusDisplay()
  EndProcedure

  Procedure PWA_Diagnostics_Resize()
    Protected Width, Height
    If DiagWindow = 0 Or IsWindow(DiagWindow) = 0
      ProcedureReturn
    EndIf
    Width = WindowWidth(DiagWindow)
    Height = WindowHeight(DiagWindow)
    ResizeGadget(DiagUrlGadget, 4, 4, Width - 48, 25)
    ResizeGadget(DiagBrowserButton, Width - 38, 4, 34, 25)
    ResizeGadget(DiagOpenButton, 4, 35, 145, 26)
    ResizeGadget(DiagRunButton, Width - 174, 35, 170, 26)
    ResizeGadget(DiagWebViewGadget, 4, 68, Width - 8, Height - 104)
    ResizeGadget(DiagServerDot, 8, Height - 28, 14, 20)
    ResizeGadget(DiagServerLabel, 24, Height - 28, 175, 20)
    ResizeGadget(DiagHtmlDot, 208, Height - 28, 14, 20)
    ResizeGadget(DiagHtmlLabel, 224, Height - 28, 145, 20)
    ResizeGadget(DiagWorkerDot, 378, Height - 28, 14, 20)
    ResizeGadget(DiagWorkerLabel, 394, Height - 28, 160, 20)
    ResizeGadget(DiagCacheDot, 566, Height - 28, 14, 20)
    ResizeGadget(DiagCacheLabel, 582, Height - 28, 135, 20)
    ResizeGadget(DiagManifestDot, 730, Height - 28, 14, 20)
    ResizeGadget(DiagManifestLabel, 746, Height - 28, Width - 754, 20)
  EndProcedure

  Procedure PWA_Diagnostics_SetDotColor(Gadget, Status$)
    Protected Color
    Color = RGB(135, 135, 135)
    If Status$ = "OK" Or Status$ = Language("PWADiagnostics", "Active") Or Status$ = Language("PWADiagnostics", "Loaded") Or
       Status$ = Language("PWADiagnostics", "Server") + ": " + Language("PWADiagnostics", "Active") Or
       Status$ = Language("PWADiagnostics", "HTML") + ": " + Language("PWADiagnostics", "Loaded")
      Color = RGB(40, 160, 65)
    ElseIf Status$ = Language("PWADiagnostics", "Error") Or Status$ = Language("PWADiagnostics", "Stopped") Or
           Status$ = Language("PWADiagnostics", "StartFailed") Or
           Status$ = Language("PWADiagnostics", "Server") + ": " + Language("PWADiagnostics", "Stopped") Or
           Status$ = Language("PWADiagnostics", "Server") + ": " + Language("PWADiagnostics", "StartFailed") Or
           Status$ = Language("PWADiagnostics", "HTML") + ": " + Language("PWADiagnostics", "NotLoaded")
      Color = RGB(210, 45, 45)
    ElseIf Status$ = Language("PWADiagnostics", "Running") Or Status$ = Language("PWADiagnostics", "Starting") Or
           Status$ = Language("PWADiagnostics", "Loading") Or
           Status$ = Language("PWADiagnostics", "Server") + ": " + Language("PWADiagnostics", "Starting") Or
           Status$ = Language("PWADiagnostics", "HTML") + ": " + Language("PWADiagnostics", "Loading")
      Color = RGB(225, 160, 20)
    EndIf
    If Gadget And IsGadget(Gadget)
      SetGadgetColor(Gadget, #PB_Gadget_FrontColor, Color)
    EndIf
  EndProcedure

  Procedure PWA_Diagnostics_UpdateStatusDisplay()
    If DiagServerLabel
      SetGadgetText(DiagServerLabel, DiagServerStatus$)
      PWA_Diagnostics_SetDotColor(DiagServerDot, DiagServerStatus$)
      SetGadgetText(DiagHtmlLabel, DiagHtmlStatus$)
      PWA_Diagnostics_SetDotColor(DiagHtmlDot, DiagHtmlStatus$)
      SetGadgetText(DiagWorkerLabel, Language("PWADiagnostics", "Worker") + ": " + DiagWorkerStatus$)
      PWA_Diagnostics_SetDotColor(DiagWorkerDot, DiagWorkerStatus$)
      SetGadgetText(DiagCacheLabel, Language("PWADiagnostics", "Cache") + ": " + DiagCacheStatus$)
      PWA_Diagnostics_SetDotColor(DiagCacheDot, DiagCacheStatus$)
      SetGadgetText(DiagManifestLabel, Language("PWADiagnostics", "Manifest") + ": " + DiagManifestStatus$)
      PWA_Diagnostics_SetDotColor(DiagManifestDot, DiagManifestStatus$)
    EndIf
  EndProcedure

  Procedure PWA_Diagnostics_SetRuntimePath(Path$)
    DiagRuntimePath$ = Path$
  EndProcedure

  Procedure PWA_Diagnostics_Open()
    If DiagWindow And IsWindow(DiagWindow)
      SetActiveWindow(DiagWindow)
      ProcedureReturn
    EndIf

    DiagWindow = OpenWindow(#PB_Any, 0, 0, 1100, 760,
                            Language("PWADiagnostics", "WindowTitle"),
                            #PB_Window_SystemMenu | #PB_Window_SizeGadget |
                            #PB_Window_MinimizeGadget | #PB_Window_MaximizeGadget |
                            #PB_Window_ScreenCentered)
    If DiagWindow = 0
      ProcedureReturn
    EndIf
    ; Keep all five diagnostic indicators and both right-aligned controls visible.
    WindowBounds(DiagWindow, 980, 480, #PB_Ignore, #PB_Ignore)

    DiagUrlGadget = StringGadget(#PB_Any, 4, 4, 1048, 25, "", #PB_String_ReadOnly)
    ; Use the image handle loaded by the IDE theme manager.
    DiagBrowserImage = ImageID(#IMAGE_WebView_OpenBrowser)
    If DiagBrowserImage
      DiagBrowserButton = ButtonImageGadget(#PB_Any, 1058, 4, 34, 25, DiagBrowserImage)
    Else
      DiagBrowserButton = ButtonGadget(#PB_Any, 1058, 4, 34, 25, "↗")
    EndIf
    DiagOpenButton = ButtonGadget(#PB_Any, 4, 35, 145, 26, Language("PWADiagnostics", "OpenHtml"))
    DiagRunButton = ButtonGadget(#PB_Any, 926, 35, 170, 26, Language("PWADiagnostics", "MoreDiagnostics"))
    DiagServerDot = TextGadget(#PB_Any, 8, 0, 14, 20, "●")
    DiagServerLabel = TextGadget(#PB_Any, 24, 0, 175, 20, Language("PWADiagnostics", "Server") + ": " + Language("PWADiagnostics", "Stopped"))
    DiagHtmlDot = TextGadget(#PB_Any, 208, 0, 14, 20, "●")
    DiagHtmlLabel = TextGadget(#PB_Any, 224, 0, 145, 20, Language("PWADiagnostics", "HTML") + ": " + Language("PWADiagnostics", "NotLoaded"))
    DiagWorkerDot = TextGadget(#PB_Any, 378, 0, 14, 20, "●")
    DiagWorkerLabel = TextGadget(#PB_Any, 394, 0, 160, 20, Language("PWADiagnostics", "Worker") + ": " + Language("PWADiagnostics", "NotChecked"))
    DiagCacheDot = TextGadget(#PB_Any, 566, 0, 14, 20, "●")
    DiagCacheLabel = TextGadget(#PB_Any, 582, 0, 135, 20, Language("PWADiagnostics", "Cache") + ": " + Language("PWADiagnostics", "NotChecked"))
    DiagManifestDot = TextGadget(#PB_Any, 730, 0, 14, 20, "●")
    DiagManifestLabel = TextGadget(#PB_Any, 746, 0, 190, 20, Language("PWADiagnostics", "Manifest") + ": " + Language("PWADiagnostics", "NotChecked"))
    DiagWebViewGadget = WebViewGadget(#PB_Any, 4, 68, 1092, 660, #PB_WebView_Debug)
    If DiagWebViewGadget
      BindWebViewCallback(DiagWebViewGadget, "sbDiagnosticsResult", @PWA_Diagnostics_DiagnosticsCallback())
    EndIf
    PWA_Diagnostics_UpdateStatusDisplay()
    If DiagWebViewGadget = 0
      MessageRequester(Language("PWADiagnostics", "Error"), Language("PWADiagnostics", "WebViewCreateFailed"))
      CloseWindow(DiagWindow)
      DiagWindow = 0
      ProcedureReturn
    EndIf
    PWA_Diagnostics_Resize()
  EndProcedure

  Procedure PWA_Diagnostics_Close()
    If DiagWindow And IsWindow(DiagWindow)
      PWA_Diagnostics_StopServer()
      If DiagWebViewGadget And IsGadget(DiagWebViewGadget)
        UnbindWebViewCallback(DiagWebViewGadget, "sbDiagnosticsResult")
      EndIf
      CloseWindow(DiagWindow)
    EndIf
    DiagWindow = 0
    DiagUrlGadget = 0
    DiagOpenButton = 0
    DiagRunButton = 0
    DiagBrowserButton = 0
    DiagWebViewGadget = 0
  EndProcedure

  Procedure PWA_Diagnostics_IsOpen()
    ProcedureReturn Bool(DiagWindow <> 0 And IsWindow(DiagWindow))
  EndProcedure

  Procedure PWA_Diagnostics_Toggle()
    If PWA_Diagnostics_IsOpen()
      SetActiveWindow(DiagWindow)
    Else
      PWA_Diagnostics_Open()
    EndIf
  EndProcedure

  Procedure.s PWA_Diagnostics_LocalizeResult(Result$)
    Select Result$
      Case "OK"
        ProcedureReturn Language("PWADiagnostics", "OK")
      Case "ERROR"
        ProcedureReturn Language("PWADiagnostics", "Error")
      Default
        ProcedureReturn Language("PWADiagnostics", "Unavailable")
    EndSelect
  EndProcedure

  Procedure PWA_Diagnostics_DiagnosticsCallback(JsonParameters$)
    Protected Json, Root, Values
    If DiagServerLabel = 0
      ProcedureReturn UTF8("")
    EndIf
    Json = ParseJSON(#PB_Any, JsonParameters$)
    If Json
      Root = JSONValue(Json)
      If JSONType(Root) = #PB_JSON_Array And JSONArraySize(Root) >= 3
        DiagWorkerStatus$ = PWA_Diagnostics_LocalizeResult(GetJSONString(GetJSONElement(Root, 0)))
        DiagCacheStatus$ = PWA_Diagnostics_LocalizeResult(GetJSONString(GetJSONElement(Root, 1)))
        DiagManifestStatus$ = PWA_Diagnostics_LocalizeResult(GetJSONString(GetJSONElement(Root, 2)))
        DiagServerStatus$ = Language("PWADiagnostics", "Server") + ": " + Language("PWADiagnostics", "Active")
        DiagHtmlStatus$ = Language("PWADiagnostics", "HTML") + ": " + Language("PWADiagnostics", "Loaded")
        PWA_Diagnostics_UpdateStatusDisplay()
      EndIf
      FreeJSON(Json)
    EndIf
    ProcedureReturn UTF8("")
  EndProcedure

  Procedure PWA_Diagnostics_RunAdditionalDiagnostics()
    Protected Script$
    If DiagServerID = 0 Or DiagWebViewGadget = 0
      MessageRequester(Language("PWADiagnostics", "Notice"), Language("PWADiagnostics", "LoadHtmlFirst"))
      ProcedureReturn
    EndIf
    DiagWorkerStatus$ = Language("PWADiagnostics", "Running")
    DiagCacheStatus$ = Language("PWADiagnostics", "Running")
    DiagManifestStatus$ = Language("PWADiagnostics", "Running")
    PWA_Diagnostics_UpdateStatusDisplay()
    Script$ = "(async()=>{const out=[];" +
      "try{if(!('serviceWorker' in navigator)){out.push('UNAVAILABLE');}" +
      "else{const regs=await navigator.serviceWorker.getRegistrations();out.push(regs.length?'OK':'ERROR');}}" +
      "catch(e){out.push('ERROR');}" +
      "try{if(!('caches' in window)){out.push('unavailable');}" +
      "else{const names=await caches.keys();out.push(names.length?'OK':'ERROR');}}" +
      "catch(e){out.push('ERROR');}" +
      "try{const link=document.querySelector('link[rel=manifest]');" +
      "if(!link){out.push('unavailable');}else{const response=await fetch(link.href,{cache:'no-store'});" +
      "if(response.ok){const data=await response.json();out.push(data.name||data.short_name?'OK':'ERROR');}else{out.push('Fehler');}}}" +
      "catch(e){out.push('Fehler');}" +
      "if(typeof window.sbDiagnosticsResult==='function'){window.sbDiagnosticsResult(out);}" +
      "})();"
    WebViewExecuteScript(DiagWebViewGadget, Script$)
  EndProcedure

  Procedure PWA_Diagnostics_OpenHtmlFile()
    Protected SelectedFile$, RootPath$, RuntimePath$, ServerID

    SelectedFile$ = OpenFileRequester(Language("PWADiagnostics", "SelectHtml"), GetCurrentDirectory() + "*.html",
                                      Language("PWADiagnostics", "HtmlFilePattern"), 0)
    If SelectedFile$ = ""
      ProcedureReturn
    EndIf

    PWA_Diagnostics_StopServer()
    DiagWorkerStatus$ = Language("PWADiagnostics", "NotChecked")
    DiagCacheStatus$ = Language("PWADiagnostics", "NotChecked")
    DiagManifestStatus$ = Language("PWADiagnostics", "NotChecked")
    DiagServerStatus$ = Language("PWADiagnostics", "Server") + ": " + Language("PWADiagnostics", "Starting")
    DiagHtmlStatus$ = Language("PWADiagnostics", "HTML") + ": " + Language("PWADiagnostics", "Loading")
    PWA_Diagnostics_UpdateStatusDisplay()
    RootPath$ = GetPathPart(SelectedFile$)
    ; Prefer the runtime copied into a complete generated PWA folder.
    ; Its HTML references /spiderbasic/platform.js, /spiderbasic/init.js,
    ; /spiderbasic/dojo/dojo.js and /spiderbasic/main.js directly.
    RuntimePath$ = ""
    If FileSize(RootPath$ + "spiderbasic\\platform.js") = -1 Or
       FileSize(RootPath$ + "spiderbasic\\init.js") = -1 Or
       FileSize(RootPath$ + "spiderbasic\\main.js") = -1 Or
       FileSize(RootPath$ + "spiderbasic\\dojo\\dojo.js") = -1
      ; Compatibility for older HTML files using /spiderbasic/libraries/javascript/.
      RuntimePath$ = RootPath$ + "spiderbasic\\libraries\\javascript\\"
      If FileSize(RuntimePath$ + "platform.js") = -1
        RuntimePath$ = DiagRuntimePath$
      EndIf
      If FileSize(RuntimePath$) <> -2
        RuntimePath$ = ""
      EndIf
    EndIf

    ServerID = sbWebServer::Start(RootPath$, 0, RuntimePath$)
    If ServerID
      DiagServerID = ServerID
      DiagRootPath$ = RootPath$
      SetGadgetText(DiagUrlGadget, sbWebServer::GetURL(ServerID) + GetFilePart(SelectedFile$))
      SetGadgetText(DiagWebViewGadget, GetGadgetText(DiagUrlGadget))
      DiagServerStatus$ = Language("PWADiagnostics", "Server") + ": " + Language("PWADiagnostics", "Active")
      DiagHtmlStatus$ = Language("PWADiagnostics", "HTML") + ": " + Language("PWADiagnostics", "Loaded")
      PWA_Diagnostics_UpdateStatusDisplay()
    Else
      DiagServerStatus$ = Language("PWADiagnostics", "Server") + ": " + Language("PWADiagnostics", "StartFailed")
      DiagHtmlStatus$ = Language("PWADiagnostics", "HTML") + ": " + Language("PWADiagnostics", "NotLoaded")
      PWA_Diagnostics_UpdateStatusDisplay()
      MessageRequester(Language("PWADiagnostics", "Error"), sbWebServer::GetLastError(0))
    EndIf
  EndProcedure

  Procedure PWA_Diagnostics_HandleEvent(EventID)
    If PWA_Diagnostics_IsOpen() = 0 Or EventWindow() <> DiagWindow
      ProcedureReturn #False
    EndIf

    Select EventID
      Case #PB_Event_CloseWindow
        PWA_Diagnostics_Close()
        ProcedureReturn #True

      Case #PB_Event_SizeWindow
        PWA_Diagnostics_Resize()
        ProcedureReturn #True

      Case #PB_Event_Gadget
        Select EventGadget()
          Case DiagOpenButton
            PWA_Diagnostics_OpenHtmlFile()
          Case DiagBrowserButton
            If GetGadgetText(DiagUrlGadget) <> ""
              ; The IDE runs as a native Windows process. Use the Windows
              ; URL protocol handler instead of OpenURL(), which is not
              ; available in the PureBasic/SpiderBasic IDE build.
              RunProgram("rundll32.exe",
                         "url.dll,FileProtocolHandler " + Chr(34) + GetGadgetText(DiagUrlGadget) + Chr(34),
                         "", #PB_Program_Hide)
            EndIf
          Case DiagRunButton
            PWA_Diagnostics_RunAdditionalDiagnostics()
        EndSelect
        ProcedureReturn #True
    EndSelect

    ProcedureReturn #False
  EndProcedure

