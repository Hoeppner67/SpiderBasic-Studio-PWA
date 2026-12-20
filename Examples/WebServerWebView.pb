; Independent native WebView preview. Compile with PureBasic 6.50 x86/x64.
EnableExplicit
XIncludeFile "../Modules/sbWebServer.pbi"

Define Event.i, URL.s, RuntimePath.s, Argument.s, PortText.s
Define Port.i, HasPort.i, Index.i, Position.i, ServerID.i
If CountProgramParameters() < 1 Or CountProgramParameters() > 3
  MessageRequester("Studio Preview", "Pass the absolute WebApp directory, optionally Libraries\JavaScript and --port=19080.")
  End 2
EndIf
For Index = 1 To CountProgramParameters() - 1
  Argument = ProgramParameter(Index)
  If Left(Argument, 7) = "--port="
    PortText = Mid(Argument, 8)
    If HasPort Or Len(PortText) < 1 Or Len(PortText) > 5
      MessageRequester("Studio Preview", "Invalid port argument.")
      End 2
    EndIf
    For Position = 1 To Len(PortText)
      If Not FindString("0123456789", Mid(PortText, Position, 1))
        MessageRequester("Studio Preview", "Invalid port argument.")
        End 2
      EndIf
    Next
    Port = Val(PortText)
    HasPort = #True
  ElseIf RuntimePath = "" And Argument <> ""
    RuntimePath = Argument
  Else
    MessageRequester("Studio Preview", "Invalid runtime argument.")
    End 2
  EndIf
Next
ServerID = sbWebServer::Start(ProgramParameter(0), Port, RuntimePath)
If ServerID = 0
  MessageRequester("Studio Preview - server error", sbWebServer::GetLastError(0))
  End 1
EndIf
URL = sbWebServer::GetURL(ServerID)
If Not OpenWindow(0, 0, 0, 960, 640, URL, #PB_Window_SystemMenu | #PB_Window_SizeGadget | #PB_Window_ScreenCentered)
  sbWebServer::Stop(ServerID)
  End 1
EndIf
If Not WebViewGadget(0, 0, 0, WindowWidth(0), WindowHeight(0), #PB_WebView_Debug)
  MessageRequester("Studio Preview", "WebView creation failed.")
  sbWebServer::Stop(ServerID)
  End 1
EndIf
SetGadgetText(0, URL)
Repeat
  Event = WaitWindowEvent(10)
  If Event = #PB_Event_SizeWindow
    ResizeGadget(0, 0, 0, WindowWidth(0), WindowHeight(0))
  EndIf
  sbWebServer::Pump()
Until Event = #PB_Event_CloseWindow
sbWebServer::Stop(ServerID)
End 0

; IDE Options = PureBasic 6.50 (Windows - x64)
; EnableXP
; DPIAware
; Executable = ..\WebServer.exe
; CommandLine = "C:\Users\Thors\Documents\Entwicklung\SpiderBasic\SpiderBasic Studio PWA\Tests\PWA" --port=19118