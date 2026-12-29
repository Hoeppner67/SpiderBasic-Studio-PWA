; Run in a separate test process and WebView profile with an empty temporary directory.
EnableExplicit
#CompileWindows = 1
#FLAG_Error = 0
#FLAG_Question = 0
Enumeration
  #GADGET_WebView_WebView
  #GADGET_WebView_Reset
EndEnumeration
XIncludeFile "../Modules/sbWebServer.pbi"
Procedure.s Language(Group$, Name$)
  ProcedureReturn Group$ + ":" + Name$
EndProcedure
Procedure.s LanguagePattern(Group$, Name$, Pattern$, Replacement$)
  ProcedureReturn Group$ + ":" + Name$ + ":" + Replacement$
EndProcedure
XIncludeFile "../Source/PureBasicIDE/WebViewReset.pbi"

Global TestStage, LastEvent$
Procedure TestCallback(JsonParameters$)
  Protected J, Root
  J = ParseJSON(#PB_Any, JsonParameters$)
  If J
    Root = JSONValue(J)
    If JSONType(Root) = #PB_JSON_Array And JSONArraySize(Root) = 1
      LastEvent$ = GetJSONString(GetJSONElement(Root, 0))
    EndIf
    FreeJSON(J)
  EndIf
  ProcedureReturn UTF8("")
EndProcedure

Define Root$, File, Server, OtherServer, URL$, OtherURL$, Core.ICoreWebView2, StartTime.q
OpenConsole()
If CountProgramParameters() <> 1 : PrintN("Provide an empty temporary directory.") : End 2 : EndIf
Root$ = ProgramParameter(0)
If FileSize(Root$) <> -2 Or FileSize(Root$ + "\reset-fixture.html") <> -1 Or FileSize(Root$ + "\reset-worker.js") <> -1
  PrintN("The fixture directory is missing or already contains fixture files.") : End 2
EndIf
File = CreateFile(#PB_Any, Root$ + "\reset-fixture.html", #PB_UTF8)
If Not File : PrintN("Cannot create fixture") : End 3 : EndIf
WriteString(File, ~"<!doctype html><title>Reset test</title><script>window.addEventListener('load',()=>window.resetTest('page'))</script>")
CloseFile(File)
File = CreateFile(#PB_Any, Root$ + "\reset-worker.js", #PB_UTF8)
If Not File : PrintN("Cannot create worker fixture") : End 3 : EndIf
WriteString(File, ~"self.addEventListener('install',()=>self.skipWaiting());self.addEventListener('activate',()=>self.clients.claim());")
CloseFile(File)
Server = sbWebServer::Start(Root$, 0)
If Not Server : PrintN("Cannot start server: " + sbWebServer::GetLastError(0)) : End 5 : EndIf
OtherServer = sbWebServer::Start(Root$, 0)
If Not OtherServer : PrintN("Cannot start second server: " + sbWebServer::GetLastError(0)) : End 5 : EndIf
URL$ = sbWebServer::GetURL(Server) + "reset-fixture.html"
OtherURL$ = sbWebServer::GetURL(OtherServer) + "reset-fixture.html"
If Not OpenWindow(0, 0, 0, 400, 300, "Isolated WebView reset test", #PB_Window_Invisible)
  PrintN("Cannot create test window") : End 6
EndIf
If Not WebViewGadget(#GADGET_WebView_WebView, 0, 0, 400, 250)
  PrintN("Cannot create test WebView") : End 7
EndIf
ButtonGadget(#GADGET_WebView_Reset, 0, 250, 80, 25, "Reset")
BindWebViewCallback(#GADGET_WebView_WebView, "resetTest", @TestCallback())
SetGadgetText(#GADGET_WebView_WebView, OtherURL$)
StartTime = ElapsedMilliseconds()
While ElapsedMilliseconds() - StartTime < 30000
  WaitWindowEvent(10)
  sbWebServer::Pump()
  If LastEvent$ <> ""
    Select LastEvent$
      Case "page"
        If TestStage = 0
          TestStage = 10
          WebViewExecuteScript(#GADGET_WebView_WebView, "localStorage.setItem('other','keep');window.resetTest('other-seeded');")
        ElseIf TestStage = 11
          TestStage = 1
          WebViewExecuteScript(#GADGET_WebView_WebView, ~"(async()=>{localStorage.setItem('test','value');document.cookie='reset_test=1; path=/';let r=indexedDB.open('reset-test');await new Promise((ok,no)=>{r.onsuccess=()=>{r.result.close();ok()};r.onerror=()=>no(r.error)});await caches.open('reset-cache');await navigator.serviceWorker.register('/reset-worker.js');await navigator.serviceWorker.ready;window.resetTest('seeded')})().catch(e=>window.resetTest('ERROR:'+e.message));")
        ElseIf TestStage = 2
          TestStage = 3
          WebViewExecuteScript(#GADGET_WebView_WebView, ~"(async()=>{const d=await indexedDB.databases(),c=await caches.keys(),w=await navigator.serviceWorker.getRegistrations();window.resetTest(localStorage.getItem('test')===null&&!document.cookie.includes('reset_test=')&&d.length===0&&c.length===0&&w.length===0?'cleared':'NOT_CLEARED')})().catch(e=>window.resetTest('ERROR:'+e.message));")
        ElseIf TestStage = 4
          TestStage = 5
          WebViewExecuteScript(#GADGET_WebView_WebView, "window.resetTest(localStorage.getItem('other')==='keep'?'isolated':'OTHER_ORIGIN_CLEARED');")
        EndIf
      Case "other-seeded"
        TestStage = 11
        SetGadgetText(#GADGET_WebView_WebView, URL$)
      Case "seeded"
        Core = WebViewReset_Core()
        If Not Core : PrintN("No WebView core") : End 8 : EndIf
        WebViewResetOrigin$ = sbWebServer::OriginForURL(WebViewReset_Source(Core))
        WebViewResetPending = #True
        TestStage = 2
        If Not WebViewReset_Command(Core, "Storage.clearDataForOrigin", ~"{\"origin\":\"" + WebViewResetOrigin$ + ~"\",\"storageTypes\":\"all\"}", 1)
          PrintN("Cannot start reset") : End 9
        EndIf
        Core\Release()
      Case "cleared"
        TestStage = 4
        SetGadgetText(#GADGET_WebView_WebView, OtherURL$)
      Case "isolated"
        PrintN("PASS: real WebView reset cleared storage, cookies and service worker, reloaded, and preserved the other origin's localStorage")
        sbWebServer::StopAll()
        End 0
      Default
        PrintN("FAIL: " + LastEvent$)
        End 10
    EndSelect
    LastEvent$ = ""
  EndIf
Wend
PrintN("FAIL: timeout at stage " + Str(TestStage) + ", pending " + Str(WebViewResetPending))
sbWebServer::StopAll()
End 11
