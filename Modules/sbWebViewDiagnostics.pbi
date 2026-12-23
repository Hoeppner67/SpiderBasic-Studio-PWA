; --------------------------------------------------------------------------------------------
;  SpiderBasic WebView diagnostics window
;  Kept separate from the IDE's integrated WebView to reduce IDE update coupling.
; --------------------------------------------------------------------------------------------


  Global DiagWindow = 0
  Global DiagUrlGadget = 0
  Global DiagOpenButton = 0
  Global DiagRunButton = 0
  Global DiagOfflineButton = 0
  Global DiagProgressLabel = 0
  Global DiagLogWindow = 0
  Global DiagLogEditor = 0
  Global DiagLogCloseButton = 0
  Global DiagLogCopyButton = 0
  Global DiagLogResultLabel = 0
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
  Global DiagWorkerStatus$ = "nicht geprüft"
  Global DiagCacheStatus$ = "nicht geprüft"
  Global DiagManifestStatus$ = "nicht geprüft"
  Global DiagServerStatus$ = "Server: gestoppt"
  Global DiagHtmlStatus$ = "HTML: nicht geladen"

  Declare PWA_Diagnostics_UpdateStatusDisplay()
  Declare PWA_Diagnostics_DiagnosticsCallback(JsonParameters$)
  Global DiagWebViewGadget = 0
  Global DiagServerID = 0
  Global DiagRootPath$ = ""
  Global DiagRuntimePath$ = ""
  Global DiagActiveRuntimePath$ = ""
  Global DiagServerPort = 0

  Procedure PWA_Diagnostics_Log(Message$)
    Protected Line$
    Line$ = FormatDate("%hh:%ii:%ss", Date()) + "  " + Message$
    If DiagLogWindow = 0 Or IsWindow(DiagLogWindow) = 0
      DiagLogWindow = OpenWindow(#PB_Any, 0, 0, 560, 370, "PWA-Diagnose", #PB_Window_SystemMenu | #PB_Window_ScreenCentered, WindowID(DiagWindow))
      If DiagLogWindow
        DiagLogEditor = EditorGadget(#PB_Any, 4, 4, 552, 286, #PB_Editor_ReadOnly)
        DiagLogResultLabel = TextGadget(#PB_Any, 8, 296, 544, 24, "")
        DiagLogCopyButton = ButtonGadget(#PB_Any, 4, 334, 96, 28, "Kopieren")
        DiagLogCloseButton = ButtonGadget(#PB_Any, 460, 334, 96, 28, "Schließen")
      EndIf
    EndIf
    If DiagLogWindow And IsWindow(DiagLogWindow)
      If Left(Message$, 13) = "Offline-Test:"
        SetWindowTitle(DiagLogWindow, "Offline-Test")
      ElseIf Left(Message$, 17) = "PWA-Konfiguration"
        SetWindowTitle(DiagLogWindow, "PWA-Diagnose")
      EndIf
    EndIf
    If DiagLogEditor And IsGadget(DiagLogEditor)
      AddGadgetItem(DiagLogEditor, -1, Line$)
      SetGadgetState(DiagLogEditor, CountGadgetItems(DiagLogEditor) - 1)
    EndIf
  EndProcedure

  Procedure PWA_Diagnostics_SetProgress(Message$)
    PWA_Diagnostics_Log(Message$)
  EndProcedure

  Procedure PWA_Diagnostics_SetResult(Message$, Color)
    PWA_Diagnostics_Log(Message$)
    If DiagLogResultLabel And IsGadget(DiagLogResultLabel)
      SetGadgetText(DiagLogResultLabel, Message$)
      SetGadgetColor(DiagLogResultLabel, #PB_Gadget_FrontColor, Color)
    EndIf
  EndProcedure

  Procedure PWA_Diagnostics_StopServer()
    If DiagServerID
      sbWebServer::Stop(DiagServerID)
      DiagServerID = 0
    EndIf
    DiagRootPath$ = ""
    DiagActiveRuntimePath$ = ""
    DiagServerPort = 0
    If DiagUrlGadget And IsGadget(DiagUrlGadget)
      SetGadgetText(DiagUrlGadget, "")
    EndIf
    If DiagWebViewGadget And IsGadget(DiagWebViewGadget)
      SetGadgetText(DiagWebViewGadget, "")
    EndIf
    DiagServerStatus$ = "Server: gestoppt"
    DiagHtmlStatus$ = "HTML: nicht geladen"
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
    ResizeGadget(DiagRunButton, Width - 310, 35, 170, 26)
    ResizeGadget(DiagOfflineButton, Width - 136, 35, 132, 26)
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
    Select Status$
      Case "OK", "aktiv", "geladen", "Server: aktiv", "HTML: geladen"
        Color = RGB(40, 160, 65)
      Case "Fehler", "gestoppt", "Start fehlgeschlagen", "Server: gestoppt", "Server: Start fehlgeschlagen", "HTML: nicht geladen"
        Color = RGB(210, 45, 45)
      Case "läuft", "wird gestartet", "wird geladen", "Server: wird gestartet", "HTML: wird geladen"
        Color = RGB(225, 160, 20)
      Default
        Color = RGB(135, 135, 135)
    EndSelect
    If Gadget And IsGadget(Gadget)
      SetGadgetColor(Gadget, #PB_Gadget_FrontColor, Color)
    EndIf
  EndProcedure

  Procedure.s PWA_Diagnostics_LocalizeStatus(Status$)
    Select Status$
      Case "nicht geprüft"
        ProcedureReturn Language("PWADiagnostics", "NotChecked")
      Case "läuft"
        ProcedureReturn Language("PWADiagnostics", "Running")
      Case "OK"
        ProcedureReturn Language("PWADiagnostics", "OK")
      Case "Fehler"
        ProcedureReturn Language("PWADiagnostics", "Error")
      Case "nicht verfügbar"
        ProcedureReturn Language("PWADiagnostics", "Unavailable")
      Case "aktiv"
        ProcedureReturn Language("PWADiagnostics", "Active")
      Case "geladen"
        ProcedureReturn Language("PWADiagnostics", "Loaded")
      Case "nicht geladen"
        ProcedureReturn Language("PWADiagnostics", "NotLoaded")
      Case "gestoppt"
        ProcedureReturn Language("PWADiagnostics", "Stopped")
      Case "wird gestartet"
        ProcedureReturn Language("PWADiagnostics", "Starting")
      Case "wird geladen"
        ProcedureReturn Language("PWADiagnostics", "Loading")
      Case "Start fehlgeschlagen"
        ProcedureReturn Language("PWADiagnostics", "StartFailed")
    EndSelect
    ProcedureReturn Status$
  EndProcedure

  Procedure PWA_Diagnostics_UpdateStatusDisplay()
    If DiagServerLabel
      SetGadgetText(DiagServerLabel, Language("PWADiagnostics", "Server") + ": " + PWA_Diagnostics_LocalizeStatus(Mid(DiagServerStatus$, 9)))
      PWA_Diagnostics_SetDotColor(DiagServerDot, DiagServerStatus$)
      SetGadgetText(DiagHtmlLabel, Language("PWADiagnostics", "HTML") + ": " + PWA_Diagnostics_LocalizeStatus(Mid(DiagHtmlStatus$, 7)))
      PWA_Diagnostics_SetDotColor(DiagHtmlDot, DiagHtmlStatus$)
      SetGadgetText(DiagWorkerLabel, Language("PWADiagnostics", "Worker") + ": " + PWA_Diagnostics_LocalizeStatus(DiagWorkerStatus$))
      PWA_Diagnostics_SetDotColor(DiagWorkerDot, DiagWorkerStatus$)
      SetGadgetText(DiagCacheLabel, Language("PWADiagnostics", "Cache") + ": " + PWA_Diagnostics_LocalizeStatus(DiagCacheStatus$))
      PWA_Diagnostics_SetDotColor(DiagCacheDot, DiagCacheStatus$)
      SetGadgetText(DiagManifestLabel, Language("PWADiagnostics", "Manifest") + ": " + PWA_Diagnostics_LocalizeStatus(DiagManifestStatus$))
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
    DiagRunButton = ButtonGadget(#PB_Any, 786, 35, 170, 26, Language("PWADiagnostics", "MoreDiagnostics"))
    DiagOfflineButton = ButtonGadget(#PB_Any, 964, 35, 132, 26, "Offline-Test")
    DisableGadget(DiagRunButton, #True)
    DisableGadget(DiagOfflineButton, #True)
    DiagServerDot = TextGadget(#PB_Any, 8, 0, 14, 20, "●")
    DiagServerLabel = TextGadget(#PB_Any, 24, 0, 175, 20, "")
    DiagHtmlDot = TextGadget(#PB_Any, 208, 0, 14, 20, "●")
    DiagHtmlLabel = TextGadget(#PB_Any, 224, 0, 145, 20, "")
    DiagWorkerDot = TextGadget(#PB_Any, 378, 0, 14, 20, "●")
    DiagWorkerLabel = TextGadget(#PB_Any, 394, 0, 160, 20, Language("PWADiagnostics", "Worker") + ": nicht geprüft")
    DiagCacheDot = TextGadget(#PB_Any, 566, 0, 14, 20, "●")
    DiagCacheLabel = TextGadget(#PB_Any, 582, 0, 135, 20, Language("PWADiagnostics", "Cache") + ": nicht geprüft")
    DiagManifestDot = TextGadget(#PB_Any, 730, 0, 14, 20, "●")
    DiagManifestLabel = TextGadget(#PB_Any, 746, 0, 190, 20, Language("PWADiagnostics", "Manifest") + ": nicht geprüft")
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
    If DiagLogWindow And IsWindow(DiagLogWindow)
      CloseWindow(DiagLogWindow)
    EndIf
    DiagLogWindow = 0
    DiagLogEditor = 0
    DiagLogCloseButton = 0
    DiagLogCopyButton = 0
    DiagLogResultLabel = 0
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
    DiagOfflineButton = 0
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

  Procedure PWA_Diagnostics_DiagnosticsCallback(JsonParameters$)
    Protected Json, Root, Values
    If DiagServerLabel = 0
      ProcedureReturn UTF8("")
    EndIf
    Json = ParseJSON(#PB_Any, JsonParameters$)
    If Json
      Root = JSONValue(Json)
      If JSONType(Root) = #PB_JSON_Array And JSONArraySize(Root) = 1
        If Left(GetJSONString(GetJSONElement(Root, 0)), 10) = "config-log"
          PWA_Diagnostics_SetProgress(Mid(GetJSONString(GetJSONElement(Root, 0)), 12))
        ElseIf Left(GetJSONString(GetJSONElement(Root, 0)), 14) = "config-result:"
          Values = ParseJSON(#PB_Any, "[" + Chr(34) + ReplaceString(Mid(GetJSONString(GetJSONElement(Root, 0)), 15), "|", Chr(34) + "," + Chr(34)) + Chr(34) + "]")
          If Values
            Root = JSONValue(Values)
            DiagWorkerStatus$ = GetJSONString(GetJSONElement(Root, 0))
            DiagCacheStatus$ = GetJSONString(GetJSONElement(Root, 1))
            DiagManifestStatus$ = GetJSONString(GetJSONElement(Root, 2))
            DiagServerStatus$ = "Server: aktiv"
            DiagHtmlStatus$ = "HTML: geladen"
            PWA_Diagnostics_UpdateStatusDisplay()
            FreeJSON(Values)
            PWA_Diagnostics_SetResult("PWA-Diagnose abgeschlossen.", RGB(0, 150, 0))
          Else
            PWA_Diagnostics_SetResult("PWA-Diagnose: Ergebnis konnte nicht ausgewertet werden.", RGB(200, 0, 0))
          EndIf
        Else
          Select GetJSONString(GetJSONElement(Root, 0))
          Case "offline-start"
            PWA_Diagnostics_SetProgress("JavaScript gestartet; Service-Worker-Controller vorhanden.")
          Case "offline-stop"
            PWA_Diagnostics_SetProgress("Service Worker bestätigt; WebServer wird gestoppt.")
            If DiagServerID
              DiagServerPort = sbWebServer::GetPort(DiagServerID)
              sbWebServer::Stop(DiagServerID)
              DiagServerID = 0
              DiagServerStatus$ = "Server: gestoppt"
              PWA_Diagnostics_UpdateStatusDisplay()
              PWA_Diagnostics_SetProgress("WebServer gestoppt; HTML-Offline-Fallback wird geprüft ...")
              WebViewExecuteScript(DiagWebViewGadget, "(async()=>{try{const page=await fetch(location.href,{cache:'reload'});if(!page.ok){window.sbDiagnosticsResult('offline-failed');return;}const urls=window.__sbOfflineResources||[];let missing=0;for(const url of urls){try{if(!await caches.match(url))missing++;}catch(e){missing++;}}window.sbDiagnosticsResult(missing?'offline-resources-failed':'offline-resources-ok');}catch(e){window.sbDiagnosticsResult('offline-failed');}})();")
            Else
              PWA_Diagnostics_SetProgress("FEHLER: WebServer konnte nicht gestoppt werden.")
              SetGadgetText(DiagOfflineButton, "Offline-Test")
              DisableGadget(DiagOfflineButton, #False)
            EndIf
          Case "offline-ok", "offline-failed", "offline-resources-ok", "offline-resources-failed"
            If GetJSONString(GetJSONElement(Root, 0)) = "offline-resources-failed"
              PWA_Diagnostics_SetProgress("Mindestens eine zuvor geladene Ressource fehlt im Offline-Cache.")
              PWA_Diagnostics_SetProgress("WebServer wird wieder gestartet ...")
              If DiagServerID = 0 And DiagRootPath$ <> "" And DiagServerPort > 0
                DiagServerID = sbWebServer::Start(DiagRootPath$, DiagServerPort, DiagActiveRuntimePath$)
              EndIf
              If DiagServerID
                DiagServerStatus$ = "Server: aktiv"
                PWA_Diagnostics_UpdateStatusDisplay()
                WebViewExecuteScript(DiagWebViewGadget, "window.sbDiagnosticsResult('offline-restore-failed');")
              Else
                SetGadgetText(DiagOfflineButton, "Offline-Test")
                DisableGadget(DiagOfflineButton, #False)
                PWA_Diagnostics_SetResult("FAIL: Ressourcen fehlen; WebServer-Neustart fehlgeschlagen.", RGB(200, 0, 0))
              EndIf
            ElseIf GetJSONString(GetJSONElement(Root, 0)) = "offline-resources-ok"
              PWA_Diagnostics_SetProgress("Alle zuvor geladenen Ressourcen sind im Offline-Cache vorhanden.")
              PWA_Diagnostics_SetProgress("WebServer wird wieder gestartet ...")
              If DiagServerID = 0 And DiagRootPath$ <> "" And DiagServerPort > 0
                DiagServerID = sbWebServer::Start(DiagRootPath$, DiagServerPort, DiagActiveRuntimePath$)
              EndIf
              If DiagServerID
                DiagServerStatus$ = "Server: aktiv"
                PWA_Diagnostics_UpdateStatusDisplay()
                WebViewExecuteScript(DiagWebViewGadget, "(async()=>{try{const r=await fetch(location.href,{cache:'no-store'});window.sbDiagnosticsResult(r.ok?'offline-restored':'offline-restore-failed');}catch(e){window.sbDiagnosticsResult('offline-restore-failed');}})();")
              Else
                SetGadgetText(DiagOfflineButton, "Offline-Test")
                DisableGadget(DiagOfflineButton, #False)
                PWA_Diagnostics_SetResult("FAIL: WebServer-Neustart fehlgeschlagen.", RGB(200, 0, 0))
              EndIf
            ElseIf GetJSONString(GetJSONElement(Root, 0)) = "offline-ok"
              PWA_Diagnostics_SetProgress("HTML-Offline-Fallback erfolgreich; Ressourcen werden geprüft ...")
              ; Keep the server stopped while JavaScript checks the resources.
            ElseIf GetJSONString(GetJSONElement(Root, 0)) = "offline-resources-ok"
              PWA_Diagnostics_SetProgress("Offline-Ressourcenprüfung erfolgreich; WebServer wird wieder gestartet ...")
              If DiagServerID = 0 And DiagRootPath$ <> "" And DiagServerPort > 0
                DiagServerID = sbWebServer::Start(DiagRootPath$, DiagServerPort, DiagActiveRuntimePath$)
              EndIf
              If DiagServerID
                DiagServerStatus$ = "Server: aktiv"
                PWA_Diagnostics_UpdateStatusDisplay()
                WebViewExecuteScript(DiagWebViewGadget, "(async()=>{try{const r=await fetch(location.href,{cache:'no-store'});window.sbDiagnosticsResult(r.ok?'offline-restored':'offline-restore-failed');}catch(e){window.sbDiagnosticsResult('offline-restore-failed');}})();")
              Else
                SetGadgetText(DiagOfflineButton, "Offline-Test")
                DisableGadget(DiagOfflineButton, #False)
                PWA_Diagnostics_SetResult("FAIL: Ressourcen offline verfügbar, WebServer-Neustart fehlgeschlagen.", RGB(200, 0, 0))
              EndIf
            ElseIf GetJSONString(GetJSONElement(Root, 0)) = "offline-resources-failed"
              PWA_Diagnostics_SetProgress("Mindestens eine wichtige Ressource fehlt im Offline-Cache; WebServer wird wieder gestartet ...")
              If DiagServerID = 0 And DiagRootPath$ <> "" And DiagServerPort > 0
                DiagServerID = sbWebServer::Start(DiagRootPath$, DiagServerPort, DiagActiveRuntimePath$)
              EndIf
              If DiagServerID
                DiagServerStatus$ = "Server: aktiv"
                PWA_Diagnostics_UpdateStatusDisplay()
                WebViewExecuteScript(DiagWebViewGadget, "window.sbDiagnosticsResult('offline-restore-failed');")
              Else
                SetGadgetText(DiagOfflineButton, "Offline-Test")
                DisableGadget(DiagOfflineButton, #False)
                PWA_Diagnostics_SetResult("FAIL: Offline-Ressourcen fehlen und WebServer-Neustart fehlgeschlagen.", RGB(200, 0, 0))
              EndIf
            Else
              PWA_Diagnostics_SetProgress("HTML-Offline-Fallback fehlgeschlagen; WebServer wird wieder gestartet ...")
              If DiagServerID = 0 And DiagRootPath$ <> "" And DiagServerPort > 0
                DiagServerID = sbWebServer::Start(DiagRootPath$, DiagServerPort, DiagActiveRuntimePath$)
              EndIf
              If DiagServerID
                DiagServerStatus$ = "Server: aktiv"
                PWA_Diagnostics_UpdateStatusDisplay()
              EndIf
              SetGadgetText(DiagOfflineButton, "Offline-Test")
              DisableGadget(DiagOfflineButton, #False)
              PWA_Diagnostics_SetResult("FAIL: HTML-Offline-Fallback fehlgeschlagen.", RGB(200, 0, 0))
            EndIf
          Case "offline-restored", "offline-restore-failed"
            If DiagServerID
              DiagServerStatus$ = "Server: aktiv"
              DiagHtmlStatus$ = "HTML: geladen"
              PWA_Diagnostics_UpdateStatusDisplay()
            Else
              DiagServerStatus$ = "Server: Start fehlgeschlagen"
              PWA_Diagnostics_UpdateStatusDisplay()
            EndIf
            SetGadgetText(DiagOfflineButton, "Offline-Test")
            DisableGadget(DiagOfflineButton, #False)
            If GetJSONString(GetJSONElement(Root, 0)) = "offline-restored" And DiagServerID
              PWA_Diagnostics_SetResult("PASS: HTML und Ressourcen offline verfügbar; WebServer-Wiederherstellung erfolgreich.", RGB(0, 150, 0))
            Else
              PWA_Diagnostics_SetResult("FAIL: Offline-Ressourcen oder WebServer-Wiederherstellung fehlgeschlagen.", RGB(200, 0, 0))
            EndIf
          EndSelect
        EndIf
      ElseIf JSONType(Root) = #PB_JSON_Array And JSONArraySize(Root) >= 3
        DiagWorkerStatus$ = GetJSONString(GetJSONElement(Root, 0))
        DiagCacheStatus$ = GetJSONString(GetJSONElement(Root, 1))
        DiagManifestStatus$ = GetJSONString(GetJSONElement(Root, 2))
        DiagServerStatus$ = "Server: aktiv"
        DiagHtmlStatus$ = "HTML: geladen"
        PWA_Diagnostics_UpdateStatusDisplay()
      EndIf
      FreeJSON(Json)
    EndIf
    ProcedureReturn UTF8("")
  EndProcedure

  Procedure PWA_Diagnostics_RunOfflineTest()
    Protected Script$
    If DiagServerID = 0 Or DiagWebViewGadget = 0 Or DiagRootPath$ = ""
      MessageRequester(Language("PWADiagnostics", "Notice"), Language("PWADiagnostics", "LoadHtmlFirst"))
      ProcedureReturn
    EndIf
    SetGadgetText(DiagOfflineButton, "Offline-Test läuft...")
    DisableGadget(DiagOfflineButton, #True)
    If DiagLogWindow And IsWindow(DiagLogWindow)
      SetWindowTitle(DiagLogWindow, "Offline-Test")
    EndIf
    PWA_Diagnostics_SetProgress("Offline-Test gestartet.")
    Script$ = "(async()=>{" +
      "const report=(value)=>{if(typeof window.sbDiagnosticsResult==='function')window.sbDiagnosticsResult(value);};" +
      "try{" +
      "report('offline-start');" +
      "if(!('serviceWorker' in navigator)||!navigator.serviceWorker.controller){report('offline-failed');return;}" +
      "const resources=new Set([location.href]);" +
      "document.querySelectorAll('script[src],link[rel=stylesheet][href],img[src],source[src]').forEach(e=>{const u=e.src||e.href;if(u&&new URL(u).origin===location.origin)resources.add(u);});" +
      "performance.getEntriesByType('resource').forEach(e=>{try{const u=new URL(e.name);if(u.origin===location.origin&&['script','css','img','font'].includes(e.initiatorType))resources.add(u.href);}catch(x){}});" +
      "window.__sbOfflineResources=Array.from(resources);" +
      "report('offline-stop');" +
      "}catch(error){report('offline-failed');}" +
      "})();"
    WebViewExecuteScript(DiagWebViewGadget, Script$)
  EndProcedure

  Procedure PWA_Diagnostics_RunAdditionalDiagnostics()
    Protected Script$
    If DiagServerID = 0 Or DiagWebViewGadget = 0
      MessageRequester(Language("PWADiagnostics", "Notice"), Language("PWADiagnostics", "LoadHtmlFirst"))
      ProcedureReturn
    EndIf
    DiagWorkerStatus$ = "läuft"
    DiagCacheStatus$ = "läuft"
    DiagManifestStatus$ = "läuft"
    PWA_Diagnostics_UpdateStatusDisplay()
    PWA_Diagnostics_SetProgress("PWA-Konfiguration wird geprüft ...")
    If DiagLogWindow And IsWindow(DiagLogWindow)
      SetWindowTitle(DiagLogWindow, "PWA-Diagnose")
    EndIf
    Script$ = "(async()=>{let finished=false;const log=(s)=>{if(typeof window.sbDiagnosticsResult==='function')window.sbDiagnosticsResult('config-log:'+s);};" +
      "const finish=(s)=>{if(!finished){finished=true;if(typeof window.sbDiagnosticsResult==='function')window.sbDiagnosticsResult(s);}};" +
      "setTimeout(()=>{log('Zeitüberschreitung: PWA-Prüfung wurde nach 15 Sekunden abgebrochen.');finish('config-result:Fehler|Fehler|Fehler');},15000);" +
      "log('JavaScript der PWA-Diagnose gestartet.');" +
      "let worker='Fehler',cache='Fehler',manifest='Fehler';let declaredCache='';" +
      "try{" +
      "if(!('serviceWorker' in navigator)){log('Service Worker API: nicht verfügbar.');}" +
      "else{const regs=await navigator.serviceWorker.getRegistrations();const active=regs.filter(r=>r.active);worker=active.length===1?'OK':'Fehler';" +
      "log('Service-Worker-Registrierungen: '+regs.length+'; aktive Worker: '+active.length+'.');" +
      "if(regs.length){const reg=regs[0];log('Service-Worker-Scope: '+reg.scope);if(reg.active){log('Aktives Worker-Script: '+reg.active.scriptURL);" +
      "try{const swResponse=await fetch(reg.active.scriptURL,{cache:'no-store'});log('Service-Worker-Script HTTP-Status: '+swResponse.status+'.');if(swResponse.ok){const swText=await swResponse.text();const part=swText.split('CACHE_NAME = CACHE_PREFIX + ')[1];if(part){declaredCache=part.split(String.fromCharCode(34))[1]||'';if(declaredCache)log('Cache-Suffix im Service Worker: '+declaredCache);else worker='Fehler';}else{worker='Fehler';log('FEHLER: CACHE_NAME im Service-Worker-Script nicht gefunden.');}}else worker='Fehler';}catch(e){worker='Fehler';log('Service-Worker-Script konnte nicht geprüft werden: '+e.message);}}}" +
      "}catch(e){log('Service-Worker-Prüfung fehlgeschlagen: '+e.message);}" +
      "try{" +
      "if(!('caches' in window)){log('Cache API: nicht verfügbar.');}" +
      "else{const names=await caches.keys();const pwa=names.filter(n=>n.startsWith('sb-pwa-'));const versioned=pwa.filter(n=>/-v[0-9]+(?:-[0-9]+)?$/.test(n));" +
      "cache=versioned.length===1&&declaredCache&&names.includes(declaredCache)?'OK':'Fehler';log('Cache-Speicher gesamt: '+names.length+'; SB-PWA-Caches: '+pwa.length+'; versionierte Caches: '+versioned.length+'.');" +
      "pwa.forEach(n=>log('Cache: '+n));if(versioned.length>1)log('WARNUNG: Mehrere versionierte SB-PWA-Caches vorhanden; alte Cache-Versionen prüfen.');" +
      "if(declaredCache&&!names.includes(declaredCache))log('FEHLER: Der im Service Worker deklarierte Cache ist nicht vorhanden.');if(declaredCache&&names.includes(declaredCache))log('Cache-Version stimmt mit dem aktiven Service Worker überein.');}" +
      "}catch(e){log('Cache-Prüfung fehlgeschlagen: '+e.message);}" +
      "try{" +
      "const link=document.querySelector('link[rel=manifest]');if(!link){log('Manifest-Link fehlt im HTML.');}" +
      "else{const response=await fetch(link.href,{cache:'no-store'});if(!response.ok){log('Manifest konnte nicht geladen werden: HTTP '+response.status+'.');}" +
      "else{const data=await response.json();let valid=true;log('Manifest geladen: '+link.href);" +
      "if(!(data.name||data.short_name)){valid=false;log('Manifest: name und short_name fehlen.');}else log('Name: '+(data.name||data.short_name));" +
      "if(!data.start_url){valid=false;log('Manifest: start_url fehlt.');}else{const start=new URL(data.start_url,link.href);log('Start-URL: '+start.href);if(start.origin!==location.origin){valid=false;log('FEHLER: Start-URL liegt auf einer anderen Origin.');}else{const sr=await fetch(start.href,{cache:'no-store'});log('Start-URL HTTP-Status: '+sr.status+'.');if(!sr.ok)valid=false;}}" +
      "if(!['standalone','fullscreen','minimal-ui','browser'].includes(data.display||'browser')){valid=false;log('Manifest: ungültiger display-Wert.');}else log('Display-Modus: '+(data.display||'browser'));" +
      "const icons=Array.isArray(data.icons)?data.icons:[];let has192=false,has512=false,iconsOk=icons.length>0;" +
      "for(const icon of icons){const sizes=String(icon.sizes||'');if(sizes.split(/\\s+/).includes('192x192'))has192=true;if(sizes.split(/\\s+/).includes('512x512'))has512=true;" +
      "try{const ir=await fetch(new URL(icon.src,link.href),{cache:'no-store'});if(!ir.ok){iconsOk=false;log('Icon nicht erreichbar: '+icon.src);}else log('Icon erreichbar: '+icon.src+' ('+sizes+').');}catch(e){iconsOk=false;log('Icon-Prüfung fehlgeschlagen: '+icon.src);}}" +
      "if(!has192){valid=false;log('WARNUNG: Icon mit 192x192 fehlt.');}if(!has512){valid=false;log('WARNUNG: Icon mit 512x512 fehlt.');}if(!iconsOk){valid=false;log('Mindestens ein Manifest-Icon ist nicht erreichbar.');}" +
      "manifest=valid?'OK':'Fehler';}}" +
      "}catch(e){log('Manifest-Prüfung fehlgeschlagen: '+e.message);manifest='Fehler';}" +
      "log('Alle Prüfschritte abgeschlossen.');finish('config-result:'+worker+'|'+cache+'|'+manifest);" +
      "})().catch(e=>{if(typeof window.sbDiagnosticsResult==='function'){window.sbDiagnosticsResult('config-log:Unerwarteter JavaScript-Fehler: '+e.message);window.sbDiagnosticsResult('config-result:Fehler|Fehler|Fehler');}});"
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
    DisableGadget(DiagRunButton, #True)
    DisableGadget(DiagOfflineButton, #True)
    DiagWorkerStatus$ = "nicht geprüft"
    DiagCacheStatus$ = "nicht geprüft"
    DiagManifestStatus$ = "nicht geprüft"
    DiagServerStatus$ = "Server: wird gestartet"
    DiagHtmlStatus$ = "HTML: wird geladen"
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
      DiagActiveRuntimePath$ = RuntimePath$
      DiagServerPort = sbWebServer::GetPort(ServerID)
      SetGadgetText(DiagUrlGadget, sbWebServer::GetURL(ServerID) + GetFilePart(SelectedFile$))
      SetGadgetText(DiagWebViewGadget, GetGadgetText(DiagUrlGadget))
      DiagServerStatus$ = "Server: aktiv"
      DiagHtmlStatus$ = "HTML: geladen"
      DisableGadget(DiagRunButton, #False)
      DisableGadget(DiagOfflineButton, #False)
      PWA_Diagnostics_UpdateStatusDisplay()
    Else
      DiagServerStatus$ = "Server: Start fehlgeschlagen"
      DiagHtmlStatus$ = "HTML: nicht geladen"
      DisableGadget(DiagRunButton, #True)
      DisableGadget(DiagOfflineButton, #True)
      PWA_Diagnostics_UpdateStatusDisplay()
      MessageRequester(Language("PWADiagnostics", "Error"), sbWebServer::GetLastError(0))
    EndIf
  EndProcedure

  Procedure PWA_Diagnostics_HandleEvent(EventID)
    If DiagLogWindow And EventWindow() = DiagLogWindow
      Select EventID
        Case #PB_Event_CloseWindow
          DiagLogWindow = 0
          DiagLogEditor = 0
          DiagLogCloseButton = 0
          DiagLogCopyButton = 0
          DiagLogResultLabel = 0
        Case #PB_Event_Gadget
          Select EventGadget()
            Case DiagLogCopyButton
              If DiagLogEditor And IsGadget(DiagLogEditor)
                SetClipboardText(GetGadgetText(DiagLogEditor))
              EndIf
            Case DiagLogCloseButton
            CloseWindow(DiagLogWindow)
            DiagLogWindow = 0
            DiagLogEditor = 0
            DiagLogCloseButton = 0
            DiagLogCopyButton = 0
            DiagLogResultLabel = 0
          EndSelect
      EndSelect
      ProcedureReturn #True
    EndIf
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
          Case DiagOfflineButton
            PWA_Diagnostics_RunOfflineTest()
          Case DiagRunButton
            PWA_Diagnostics_RunAdditionalDiagnostics()
        EndSelect
        ProcedureReturn #True
    EndSelect

    ProcedureReturn #False
  EndProcedure

