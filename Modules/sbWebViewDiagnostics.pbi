; --------------------------------------------------------------------------------------------
;  SpiderBasic WebView diagnostics window
;  Kept separate from the IDE's integrated WebView to reduce IDE update coupling.
; --------------------------------------------------------------------------------------------

Module sbWebViewDiagnostics

  Global DiagWindow = 0
  Global DiagUrlGadget = 0
  Global DiagOpenButton = 0
  Global DiagRunButton = 0
  Global DiagBrowserButton = 0
  Global DiagDotGreen = 0
  Global DiagDotRed = 0
  Global DiagDotYellow = 0
  Global DiagDotGray = 0
  Global DiagWorkerStatus$ = "nicht geprüft"
  Global DiagCacheStatus$ = "nicht geprüft"
  Global DiagManifestStatus$ = "nicht geprüft"
  #DiagStatusBar = 10000
  Global DiagStatusCreated = #False

  Declare UpdateStatusBar(ServerText$, HtmlLoaded = #False)
  Declare DiagnosticsCallback(JsonParameters$)
  Global DiagWebViewGadget = 0
  Global DiagServerID = 0
  Global DiagRootPath$ = ""
  Global DiagRuntimePath$ = ""

  Procedure StopServer()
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
    UpdateStatusBar("Server: gestoppt")
  EndProcedure

  Procedure Resize()
    Protected Width, Height
    If DiagWindow = 0 Or IsWindow(DiagWindow) = 0
      ProcedureReturn
    EndIf
    Width = WindowWidth(DiagWindow)
    Height = WindowHeight(DiagWindow)
    ResizeGadget(DiagUrlGadget, 4, 4, Width - 12, 25)
    ResizeGadget(DiagOpenButton, 4, 35, 145, 26)
    ResizeGadget(DiagBrowserButton, 155, 35, 150, 26)
    ResizeGadget(DiagRunButton, Width - 174, 35, 170, 26)
    ResizeGadget(DiagWebViewGadget, 4, 68, Width - 8, Height - 100)
  EndProcedure

  Procedure CreateStatusDots()
    Protected ImageID
    If DiagDotGreen = 0
      DiagDotGreen = CreateImage(#PB_Any, 12, 12, 32, #PB_Image_Transparent)
      If DiagDotGreen And StartDrawing(ImageOutput(DiagDotGreen))
        Circle(6, 6, 5, RGB(40, 170, 65))
        StopDrawing()
      EndIf
    EndIf
    If DiagDotRed = 0
      DiagDotRed = CreateImage(#PB_Any, 12, 12, 32, #PB_Image_Transparent)
      If DiagDotRed And StartDrawing(ImageOutput(DiagDotRed))
        Circle(6, 6, 5, RGB(210, 45, 45))
        StopDrawing()
      EndIf
    EndIf
    If DiagDotYellow = 0
      DiagDotYellow = CreateImage(#PB_Any, 12, 12, 32, #PB_Image_Transparent)
      If DiagDotYellow And StartDrawing(ImageOutput(DiagDotYellow))
        Circle(6, 6, 5, RGB(230, 170, 20))
        StopDrawing()
      EndIf
    EndIf
    If DiagDotGray = 0
      DiagDotGray = CreateImage(#PB_Any, 12, 12, 32, #PB_Image_Transparent)
      If DiagDotGray And StartDrawing(ImageOutput(DiagDotGray))
        Circle(6, 6, 5, RGB(130, 130, 130))
        StopDrawing()
      EndIf
    EndIf
  EndProcedure

  Procedure UpdateStatusDot(Field, Status$)
    Protected ImageID = DiagDotGray
    Select Status$
      Case "OK" : ImageID = DiagDotGreen
      Case "Fehler" : ImageID = DiagDotRed
      Case "nicht verfügbar" : ImageID = DiagDotYellow
    EndSelect
    If ImageID
      StatusBarImage(#DiagStatusBar, Field, ImageID(ImageID))
    EndIf
  EndProcedure

  Procedure UpdateStatusBar(ServerText$, HtmlLoaded = #False)
    If DiagStatusCreated
      StatusBarText(#DiagStatusBar, 0, ServerText$)
      If HtmlLoaded
        StatusBarText(#DiagStatusBar, 1, "HTML: geladen")
      Else
        StatusBarText(#DiagStatusBar, 1, "HTML: nicht geladen")
      EndIf
      StatusBarText(#DiagStatusBar, 2, "Worker: " + DiagWorkerStatus$)
      StatusBarText(#DiagStatusBar, 3, "Cache: " + DiagCacheStatus$)
      StatusBarText(#DiagStatusBar, 4, "Manifest: " + DiagManifestStatus$)
      UpdateStatusDot(0, "OK")
      If HtmlLoaded
        UpdateStatusDot(1, "OK")
      Else
        UpdateStatusDot(1, "Fehler")
      EndIf
      UpdateStatusDot(2, DiagWorkerStatus$)
      UpdateStatusDot(3, DiagCacheStatus$)
      UpdateStatusDot(4, DiagManifestStatus$)
    EndIf
  EndProcedure

  Procedure SetRuntimePath(Path$)
    DiagRuntimePath$ = Path$
  EndProcedure

  Procedure Open()
    If DiagWindow And IsWindow(DiagWindow)
      SetActiveWindow(DiagWindow)
      ProcedureReturn
    EndIf

    DiagWindow = OpenWindow(#PB_Any, 0, 0, 1100, 760,
                            "SpiderBasic WebView-Diagnosefenster",
                            #PB_Window_SystemMenu | #PB_Window_SizeGadget |
                            #PB_Window_MinimizeGadget | #PB_Window_MaximizeGadget |
                            #PB_Window_ScreenCentered)
    If DiagWindow = 0
      ProcedureReturn
    EndIf
    WindowBounds(DiagWindow, 640, 480, #PB_Ignore, #PB_Ignore)

    DiagUrlGadget = StringGadget(#PB_Any, 4, 4, 1088, 25, "", #PB_String_ReadOnly)
    DiagOpenButton = ButtonGadget(#PB_Any, 4, 35, 145, 26, "HTML-Datei öffnen")
    DiagBrowserButton = ButtonGadget(#PB_Any, 155, 35, 150, 26, "Im Browser öffnen")
    DiagRunButton = ButtonGadget(#PB_Any, 926, 35, 170, 26, "Weitere Diagnosen")
    If CreateStatusBar(#DiagStatusBar, WindowID(DiagWindow))
      DiagStatusCreated = #True
      AddStatusBarField(125)
      AddStatusBarField(145)
      AddStatusBarField(190)
      AddStatusBarField(110)
      AddStatusBarField(-1)
    EndIf
    DiagWebViewGadget = WebViewGadget(#PB_Any, 4, 68, 1092, 660, #PB_WebView_Debug)
    If DiagWebViewGadget
      BindWebViewCallback(DiagWebViewGadget, "sbDiagnosticsResult", @DiagnosticsCallback())
    EndIf
    CreateStatusDots()
    UpdateStatusBar("Server: gestoppt")
    If DiagWebViewGadget = 0
      MessageRequester("Fehler", "Das Diagnose-WebView konnte nicht erstellt werden.")
      CloseWindow(DiagWindow)
      DiagWindow = 0
      ProcedureReturn
    EndIf
    Resize()
  EndProcedure

  Procedure Close()
    If DiagWindow And IsWindow(DiagWindow)
      StopServer()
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
    DiagStatusCreated = #False
    DiagWebViewGadget = 0
  EndProcedure

  Procedure IsOpen()
    ProcedureReturn Bool(DiagWindow <> 0 And IsWindow(DiagWindow))
  EndProcedure

  Procedure Toggle()
    If IsOpen()
      SetActiveWindow(DiagWindow)
    Else
      Open()
    EndIf
  EndProcedure

  Procedure DiagnosticsCallback(JsonParameters$)
    Protected Json, Root, Values
    If DiagStatusCreated = 0
      ProcedureReturn UTF8("")
    EndIf
    Json = ParseJSON(#PB_Any, JsonParameters$)
    If Json
      Root = JSONValue(Json)
      If JSONType(Root) = #PB_JSON_Array And JSONArraySize(Root) >= 3
        DiagWorkerStatus$ = GetJSONString(GetJSONElement(Root, 0))
        DiagCacheStatus$ = GetJSONString(GetJSONElement(Root, 1))
        DiagManifestStatus$ = GetJSONString(GetJSONElement(Root, 2))
        UpdateStatusBar("Server: aktiv", #True)
      EndIf
      FreeJSON(Json)
    EndIf
    ProcedureReturn UTF8("")
  EndProcedure

  Procedure RunAdditionalDiagnostics()
    Protected Script$
    If DiagServerID = 0 Or DiagWebViewGadget = 0
      MessageRequester("Hinweis", "Bitte zuerst eine HTML-Datei laden.")
      ProcedureReturn
    EndIf
    DiagWorkerStatus$ = "läuft"
    DiagCacheStatus$ = "läuft"
    DiagManifestStatus$ = "läuft"
    UpdateStatusBar("Diagnosen: laufen", #True)
    Script$ = "(async()=>{const out=[];" +
      "try{if(!('serviceWorker' in navigator)){out.push('nicht verfügbar');}" +
      "else{const regs=await navigator.serviceWorker.getRegistrations();out.push(regs.length?'OK':'Fehler');}}" +
      "catch(e){out.push('Fehler');}" +
      "try{if(!('caches' in window)){out.push('nicht verfügbar');}" +
      "else{const names=await caches.keys();out.push(names.length?'OK':'Fehler');}}" +
      "catch(e){out.push('Fehler');}" +
      "try{const link=document.querySelector('link[rel=manifest]');" +
      "if(!link){out.push('nicht verfügbar');}else{const response=await fetch(link.href,{cache:'no-store'});" +
      "if(response.ok){const data=await response.json();out.push(data.name||data.short_name?'OK':'Fehler');}else{out.push('Fehler');}}}" +
      "catch(e){out.push('Fehler');}" +
      "if(typeof window.sbDiagnosticsResult==='function'){window.sbDiagnosticsResult(out);}" +
      "})();"
    WebViewExecuteScript(DiagWebViewGadget, Script$)
  EndProcedure

  Procedure OpenHtmlFile()
    Protected SelectedFile$, RootPath$, RuntimePath$, ServerID

    SelectedFile$ = OpenFileRequester("HTML-Startseite auswählen", GetCurrentDirectory() + "*.html",
                                      "HTML-Dateien (*.html;*.htm)|*.html;*.htm|Alle Dateien (*.*)|*.*", 0)
    If SelectedFile$ = ""
      ProcedureReturn
    EndIf

    StopServer()
    DiagWorkerStatus$ = "nicht geprüft"
    DiagCacheStatus$ = "nicht geprüft"
    DiagManifestStatus$ = "nicht geprüft"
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
      UpdateStatusBar("Server: aktiv", #True)
    Else
      UpdateStatusBar("Server: Start fehlgeschlagen")
      MessageRequester("Fehler", sbWebServer::GetLastError(0))
    EndIf
  EndProcedure

  Procedure HandleEvent(EventID)
    If IsOpen() = 0 Or EventWindow() <> DiagWindow
      ProcedureReturn #False
    EndIf

    Select EventID
      Case #PB_Event_CloseWindow
        Close()
        ProcedureReturn #True

      Case #PB_Event_SizeWindow
        Resize()
        ProcedureReturn #True

      Case #PB_Event_Gadget
        Select EventGadget()
          Case DiagOpenButton
            OpenHtmlFile()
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
            RunAdditionalDiagnostics()
        EndSelect
        ProcedureReturn #True
    EndSelect

    ProcedureReturn #False
  EndProcedure

EndModule
