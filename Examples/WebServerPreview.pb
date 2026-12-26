; Native standalone preview. Compile with PureBasic 6.50 x86 or x64 /CONSOLE.
EnableExplicit
XIncludeFile "../Modules/sbWebServer.pbi"

Define Root.s, RuntimePath.s, Port.i = 19080, PortText.s, Position.i, QuitKey.s, ServerID.i
If Not OpenConsole()
  End 1
EndIf
If CountProgramParameters() < 1 Or CountProgramParameters() > 3
  PrintN("Usage: WebServerPreview.exe <absolute-export-directory> [port] [absolute Libraries\JavaScript directory]")
  PrintN("Example: WebServerPreview.exe " + Chr(34) + "C:\Test WebApp" + Chr(34) + " 19080")
  End 2
EndIf
Root = ProgramParameter(0)
If CountProgramParameters() >= 2
  PortText = ProgramParameter(1)
  If Len(PortText) < 1 Or Len(PortText) > 5
    PrintN("ERROR: invalid port.")
    End 2
  EndIf
  For Position = 1 To Len(PortText)
    If Not FindString("0123456789", Mid(PortText, Position, 1))
      PrintN("ERROR: invalid port.")
      End 2
    EndIf
  Next
  Port = Val(PortText)
EndIf
If CountProgramParameters() = 3
  RuntimePath = ProgramParameter(2)
EndIf
ServerID = sbWebServer::Start(Root, Port, RuntimePath)
If ServerID = 0
  PrintN("ERROR: " + sbWebServer::GetLastError(0))
  End 1
EndIf
PrintN("READY " + sbWebServer::GetURL(ServerID))
PrintN("Press Esc to stop.")
Repeat
  sbWebServer::Pump()
  QuitKey = Inkey()
  Delay(2)
Until QuitKey = Chr(27)
sbWebServer::Stop(ServerID)
End 0

; IDE Options = PureBasic 6.50 (Windows - x64)
; EnableXP
; DPIAware
; Executable = ..\WebServerPreview.exe