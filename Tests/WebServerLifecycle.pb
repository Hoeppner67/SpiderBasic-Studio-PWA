; Native multi-instance lifecycle acceptance. Compile /CONSOLE under PB 6.50 x86/x64.
EnableExplicit
XIncludeFile "../Modules/sbWebServer.pbi"

Procedure Check(Condition.i, Message.s)
  If Not Condition
    PrintN("FAIL: " + Message + " | " + sbWebServer::GetLastError(0))
    sbWebServer::StopAll()
    End 1
  EndIf
  PrintN("PASS: " + Message)
EndProcedure

Define Root.s, Port1.i, Port2.i, URL1.s, URL2.s
Define Server1.i, Server2.i, Server3.i

If Not OpenConsole()
  End 1
EndIf
If CountProgramParameters() <> 1
  PrintN("Usage: WebServerLifecycle.exe <absolute separate test document root>")
  End 2
EndIf
Root = ProgramParameter(0)

sbWebServer::StopAll()
Check(Bool(Not sbWebServer::IsRunning(-1) And sbWebServer::GetPort(-1) = 0 And sbWebServer::GetURL(-1) = ""), "Initial StopAll and invalid ID are harmless")
Check(Bool(sbWebServer::Start("", 0) = 0), "Invalid document root rejected")
Check(Bool(sbWebServer::GetLastError(0) <> ""), "Start failure exposes its error")
Check(Bool(sbWebServer::Start(Root, 0, Root) = 0), "Invalid or overlapping runtime root rejected")

Server1 = sbWebServer::Start(Root, 0)
Check(Bool(Server1 > 0), "First instance starts")
Port1 = sbWebServer::GetPort(Server1)
URL1 = sbWebServer::GetURL(Server1)
Check(Bool(Port1 >= 19080 And Port1 <= 19111 And URL1 = "http://127.0.0.1:" + Str(Port1) + "/"), "First instance reports its actual port and URL")
Check(Bool(sbWebServer::OriginForURL(URL1 + "test.html") = Left(URL1, Len(URL1) - 1)), "Active server origin is accepted")
Check(Bool(sbWebServer::OriginForURL("https://127.0.0.1:" + Str(Port1) + "/") = ""), "Different scheme is rejected")
Check(Bool(sbWebServer::OriginForURL("http://127.0.0.1:" + Str(Port1) + ".example/") = ""), "Lookalike host is rejected")

Server2 = sbWebServer::Start(Root, 0)
Check(Bool(Server2 > 0 And Server2 <> Server1), "Second instance starts with a distinct ID")
Port2 = sbWebServer::GetPort(Server2)
URL2 = sbWebServer::GetURL(Server2)
Check(Bool(Port2 >= 19080 And Port2 <= 19111 And Port2 <> Port1 And URL2 = "http://127.0.0.1:" + Str(Port2) + "/"), "Second instance has an independent port and URL")
Check(Bool(sbWebServer::IsRunning(Server1) And sbWebServer::IsRunning(Server2)), "Both instances remain active")

Check(Bool(sbWebServer::Start(Root, Port1) = 0), "Occupied explicit port is rejected")
Check(Bool(sbWebServer::IsRunning(Server1) And sbWebServer::IsRunning(Server2)), "Failed third start does not affect active instances")

sbWebServer::Stop(Server1)
Check(Bool(sbWebServer::OriginForURL(URL1 + "test.html") = ""), "Stopped server origin is rejected")
Check(Bool(Not sbWebServer::IsRunning(Server1) And sbWebServer::GetPort(Server1) = 0), "Stopping first instance clears only its state")
Check(Bool(sbWebServer::IsRunning(Server2) And sbWebServer::GetURL(Server2) = URL2), "Second instance remains available after first stop")

Server3 = sbWebServer::Start(Root, Port1)
Check(Bool(Server3 > 0 And Server3 <> Server1), "Stopped port can be reused by a new instance")
Check(Bool(sbWebServer::IsRunning(Server2) And sbWebServer::IsRunning(Server3)), "Remaining and restarted instances coexist")

sbWebServer::Stop(Server3)
sbWebServer::Stop(Server3)
Check(Bool(Not sbWebServer::IsRunning(Server3) And sbWebServer::IsRunning(Server2)), "Repeated stop is harmless and preserves other instance")
sbWebServer::StopAll()
Check(Bool(Not sbWebServer::IsRunning(Server2) And sbWebServer::GetURL(Server2) = ""), "StopAll closes all remaining instances")
sbWebServer::StopAll()
Check(Bool(Not sbWebServer::IsRunning(Server1) And Not sbWebServer::IsRunning(Server2) And Not sbWebServer::IsRunning(Server3)), "StopAll is idempotent")

PrintN("Multi-instance lifecycle test passed.")
End 0

; IDE Options = PureBasic 6.50 (Windows - x64)
; Folding = -
; EnableXP
; DPIAware
; Executable = ..\WebServerLifecycle.exe
; CommandLine = "C:\Users\Thors\Documents\Entwicklung\SpiderBasic\WebApp"