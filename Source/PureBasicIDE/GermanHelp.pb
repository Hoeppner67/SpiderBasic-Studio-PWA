; Local German help in a separate WebView window.

CompilerIf #SpiderBasic
  CompilerIf #CompileLinuxGtk2 = 0
    Global GermanHelpWindow, GermanHelpWebView, GermanHelpBack, GermanHelpForward, GermanHelpHome
    Global GermanHelpURL$

    ; Encode UTF-8 path bytes for local file URLs, including UNC paths.
    Procedure.s GermanHelp_FileURL(FileName$)
      Protected Path$ = ReplaceString(FileName$, "\", "/"), URL$, Byte, i, *Bytes
      If Left(Path$, 2) = "//"
        URL$ = "file:"
      ElseIf Left(Path$, 1) = "/"
        URL$ = "file://"
      Else
        URL$ = "file:///"
      EndIf
      *Bytes = UTF8(Path$)
      If *Bytes = 0 : ProcedureReturn "" : EndIf
      For i = 0 To MemorySize(*Bytes) - 2
        Byte = PeekA(*Bytes + i) & $FF
        If (Byte >= 'A' And Byte <= 'Z') Or (Byte >= 'a' And Byte <= 'z') Or
           (Byte >= '0' And Byte <= '9') Or FindString("-._~/:", Chr(Byte))
          URL$ + Chr(Byte)
        Else
          URL$ + "%" + RSet(Hex(Byte), 2, "0")
        EndIf
      Next
      FreeMemory(*Bytes)
      ProcedureReturn URL$
    EndProcedure

    Procedure GermanHelp_Close()
      If GermanHelpWindow And IsWindow(GermanHelpWindow)
        CloseWindow(GermanHelpWindow)
      EndIf
      GermanHelpWindow = 0
      GermanHelpWebView = 0
      GermanHelpBack = 0
      GermanHelpForward = 0
      GermanHelpHome = 0
      GermanHelpURL$ = ""
    EndProcedure

    Procedure GermanHelp_Resize()
      If GermanHelpWindow And IsWindow(GermanHelpWindow) And GermanHelpWebView And IsGadget(GermanHelpWebView)
        ResizeGadget(GermanHelpWebView, 0, 33, WindowWidth(GermanHelpWindow), Max(0, WindowHeight(GermanHelpWindow) - 33))
      EndIf
    EndProcedure

    ; Reuse the window and load the installed German HTML help.
    Procedure GermanHelp_Open()
      Protected FileName$, URL$
      If GermanHelpWindow And IsWindow(GermanHelpWindow)
        SetActiveWindow(GermanHelpWindow)
        ProcedureReturn
      EndIf
      FileName$ = PureBasicPath$ + #DEFAULT_CatalogPath + "Deutsch" + #Separator + "Hilfe" + #Separator + "index.html"
      If FileSize(FileName$) < 0
        MessageRequester(#ProductName$, LanguagePattern("Misc", "GermanHelpMissing", "%filename%", FileName$), #FLAG_Error)
        ProcedureReturn
      EndIf
      URL$ = GermanHelp_FileURL(FileName$)
      If URL$ = ""
        MessageRequester(#ProductName$, Language("Misc", "GermanHelpOpenError"), #FLAG_Error)
        ProcedureReturn
      EndIf
      GermanHelpWindow = OpenWindow(#PB_Any, 0, 0, 1100, 760, Language("MenuItem", "GermanHelp"),
                                   #PB_Window_SystemMenu | #PB_Window_SizeGadget | #PB_Window_MinimizeGadget |
                                   #PB_Window_MaximizeGadget | #PB_Window_ScreenCentered)
      If GermanHelpWindow = 0
        MessageRequester(#ProductName$, Language("Misc", "GermanHelpOpenError"), #FLAG_Error)
        ProcedureReturn
      EndIf
      WindowBounds(GermanHelpWindow, 400, 300, #PB_Ignore, #PB_Ignore)
      GermanHelpBack = ButtonGadget(#PB_Any, 4, 4, 30, 25, "<")
      GermanHelpForward = ButtonGadget(#PB_Any, 38, 4, 30, 25, ">")
      GermanHelpHome = ButtonGadget(#PB_Any, 72, 4, 90, 25, Language("Misc", "Start"))
      If GermanHelpBack = 0 Or GermanHelpForward = 0 Or GermanHelpHome = 0
        GermanHelp_Close()
        MessageRequester(#ProductName$, Language("Misc", "GermanHelpOpenError"), #FLAG_Error)
        ProcedureReturn
      EndIf
      GadgetToolTip(GermanHelpBack, Language("Help", "Back"))
      GadgetToolTip(GermanHelpForward, Language("Help", "Forward"))
      GadgetToolTip(GermanHelpHome, Language("MenuItem", "GermanHelp"))
      GermanHelpWebView = WebViewGadget(#PB_Any, 0, 33, 1100, 727)
      If GermanHelpWebView = 0
        GermanHelp_Close()
        MessageRequester(#ProductName$, Language("Misc", "WebViewCreateFailed"), #FLAG_Error)
        ProcedureReturn
      EndIf
      GermanHelpURL$ = URL$
      SetGadgetText(GermanHelpWebView, GermanHelpURL$)
      GermanHelp_Resize()
    EndProcedure

    ; Consume only events belonging to the separate help window.
    Procedure.i GermanHelp_HandleEvent(EventID)
      If GermanHelpWindow = 0 Or EventWindow() <> GermanHelpWindow : ProcedureReturn #False : EndIf
      Select EventID
        Case #PB_Event_CloseWindow
          GermanHelp_Close()
        Case #PB_Event_SizeWindow
          GermanHelp_Resize()
        Case #PB_Event_Gadget
          Select EventGadget()
            Case GermanHelpBack : WebViewExecuteScript(GermanHelpWebView, "history.back();")
            Case GermanHelpForward : WebViewExecuteScript(GermanHelpWebView, "history.forward();")
            Case GermanHelpHome : SetGadgetText(GermanHelpWebView, GermanHelpURL$)
          EndSelect
      EndSelect
      ProcedureReturn #True
    EndProcedure
  CompilerElse
    Procedure GermanHelp_Open()
      MessageRequester(#ProductName$, Language("Misc", "WebViewCreateFailed"), #FLAG_Error)
    EndProcedure
  CompilerEndIf
CompilerEndIf
