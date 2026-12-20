; Independent native WebView preview. Compile with PureBasic 6.50 x86/x64.
EnableExplicit
XIncludeFile "../Modules/sbWebServer.pbi"

Define Event.i, URL.s, RuntimePath.s
If CountProgramParameters() < 1 Or CountProgramParameters() > 2
  MessageRequester("Studio Preview", "Pass the absolute WebApp directory and optionally the SpiderBasic Libraries\JavaScript directory.")
  End 2
EndIf
If CountProgramParameters() = 2
  RuntimePath = ProgramParameter(1)
EndIf
If Not sbWebServer::Start(ProgramParameter(0), 0, RuntimePath)
  MessageRequester("Studio Preview - server error", sbWebServer::GetLastError())
  End 1
EndIf
URL = sbWebServer::GetURL()
If Not OpenWindow(0, 0, 0, 960, 640, URL, #PB_Window_SystemMenu | #PB_Window_SizeGadget | #PB_Window_ScreenCentered)
  sbWebServer::Stop()
  End 1
EndIf
If Not WebViewGadget(0, 0, 0, WindowWidth(0), WindowHeight(0), #PB_WebView_Debug)
  MessageRequester("Studio Preview", "WebView creation failed.")
  sbWebServer::Stop()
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
sbWebServer::Stop()
End 0

; IDE Options = PureBasic 6.50 (Windows - x64)
; EnableXP
; DPIAware
; Executable = ..\WebServer.exe
; CommandLine = "C:\Users\Thors\Documents\Entwicklung\SpiderBasic\Module\sbPDF\Examples" "C:\Program Files (x86)\SpiderBasic\Libraries\javascript"