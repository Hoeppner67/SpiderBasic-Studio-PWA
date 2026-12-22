; --------------------------------------------------------------------------------------------
;  SpiderBasic WebView diagnostics window
;  Kept separate from the IDE's integrated WebView to reduce IDE update coupling.
; --------------------------------------------------------------------------------------------

Module sbWebViewDiagnostics

  Global DiagWindow = 0
  Global DiagUrlGadget = 0
  Global DiagOpenButton = 0
  Global DiagStopButton = 0
  Global DiagStatusGadget = 0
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
    If DiagStatusGadget And IsGadget(DiagStatusGadget)
      SetGadgetText(DiagStatusGadget, "Server: gestoppt")
    EndIf
    If DiagStopButton And IsGadget(DiagStopButton)
      DisableGadget(DiagStopButton, #True)
    EndIf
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
    ResizeGadget(DiagStopButton, 155, 35, 110, 26)
    ResizeGadget(DiagStatusGadget, 275, 38, Width - 285, 22)
    ResizeGadget(DiagWebViewGadget, 4, 68, Width - 8, Height - 72)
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
    DiagStopButton = ButtonGadget(#PB_Any, 155, 35, 110, 26, "Test beenden")
    DiagStatusGadget = TextGadget(#PB_Any, 275, 38, 800, 22, "Server: gestoppt")
    DiagWebViewGadget = WebViewGadget(#PB_Any, 4, 68, 1092, 688, #PB_WebView_Debug)

    DisableGadget(DiagStopButton, #True)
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
      CloseWindow(DiagWindow)
    EndIf
    DiagWindow = 0
    DiagUrlGadget = 0
    DiagOpenButton = 0
    DiagStopButton = 0
    DiagStatusGadget = 0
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

  Procedure OpenHtmlFile()
    Protected SelectedFile$, RootPath$, RuntimePath$, ServerID

    SelectedFile$ = OpenFileRequester("HTML-Startseite auswählen", GetCurrentDirectory() + "*.html",
                                      "HTML-Dateien (*.html;*.htm)|*.html;*.htm|Alle Dateien (*.*)|*.*", 0)
    If SelectedFile$ = ""
      ProcedureReturn
    EndIf

    StopServer()
    RootPath$ = GetPathPart(SelectedFile$)
    RuntimePath$ = RootPath$ + "spiderbasic\libraries\javascript\"
    If FileSize(RuntimePath$) <> -2
      RuntimePath$ = DiagRuntimePath$
    EndIf
    If FileSize(RuntimePath$) <> -2
      RuntimePath$ = ""
    EndIf

    ServerID = sbWebServer::Start(RootPath$, 0, RuntimePath$)
    If ServerID
      DiagServerID = ServerID
      DiagRootPath$ = RootPath$
      SetGadgetText(DiagUrlGadget, sbWebServer::GetURL(ServerID) + GetFilePart(SelectedFile$))
      SetGadgetText(DiagWebViewGadget, GetGadgetText(DiagUrlGadget))
      SetGadgetText(DiagStatusGadget, "Server: aktiv")
      DisableGadget(DiagStopButton, #False)
    Else
      SetGadgetText(DiagStatusGadget, "Server: Start fehlgeschlagen")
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
          Case DiagStopButton
            StopServer()
        EndSelect
        ProcedureReturn #True
    EndSelect

    ProcedureReturn #False
  EndProcedure

EndModule
