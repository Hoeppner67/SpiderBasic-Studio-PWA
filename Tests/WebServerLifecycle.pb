; Native module lifecycle acceptance. Compile /CONSOLE under PB 6.50 x86/x64.
EnableExplicit
XIncludeFile "../Modules/sbWebServer.pbi"

Procedure Check(Condition.i, Message.s)
  If Not Condition
    PrintN("FAIL: " + Message + " | " + sbWebServer::GetLastError())
    sbWebServer::Stop()
    End 1
  EndIf
  PrintN("PASS: " + Message)
EndProcedure

Define Root.s, Port.i, URL.s
If Not OpenConsole()
  End 1
EndIf
If CountProgramParameters() <> 1
  PrintN("Usage: WebServerLifecycle.exe <absolute separate test document root>")
  End 2
EndIf
Root = ProgramParameter(0)

sbWebServer::Stop()
Check(Bool(Not sbWebServer::IsRunning() And sbWebServer::GetPort() = 0 And sbWebServer::GetURL() = ""), "Initial stop is harmless")
Check(Bool(Not sbWebServer::Start("", 0)), "Invalid document root rejected")
Check(Bool(Not sbWebServer::IsRunning() And sbWebServer::GetPort() = 0), "No state after failed start")
Check(Bool(Not sbWebServer::Start(Root, 0, Root)), "Invalid or overlapping runtime root rejected")
Check(Bool(Not sbWebServer::IsRunning() And sbWebServer::GetURL() = ""), "No listener state after invalid runtime")
Check(sbWebServer::Start(Root, 0), "Start succeeds after failed starts")
Port = sbWebServer::GetPort()
URL = sbWebServer::GetURL()
Check(Bool(Port >= 19080 And Port <= 19111 And URL = "http://127.0.0.1:" + Str(Port) + "/"), "Actual port and URL")
Check(Bool(Not sbWebServer::Start(Root, 0)), "Duplicate start rejected")
Check(Bool(sbWebServer::IsRunning() And sbWebServer::GetPort() = Port And sbWebServer::GetURL() = URL), "Duplicate start leaves original listener intact")
sbWebServer::Stop()
sbWebServer::Stop()
Check(Bool(Not sbWebServer::IsRunning() And sbWebServer::GetPort() = 0 And sbWebServer::GetURL() = ""), "Idempotent stop clears state")
Check(sbWebServer::Start(Root, Port), "Restart on the same port")
Check(Bool(sbWebServer::GetURL() = URL), "Stable origin after restart")
sbWebServer::Stop()
Check(Bool(Not sbWebServer::IsRunning() And sbWebServer::GetURL() = ""), "Final stop")
PrintN("Lifecycle test passed.")
End 0

; IDE Options = PureBasic 6.50 (Windows - x64)
; Folding = -
; EnableXP
; DPIAware
; Executable = WebServerLifecycle.exe