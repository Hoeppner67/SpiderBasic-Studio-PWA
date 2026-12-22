; --------------------------------------------------------------------------------------------
;  Copyright (c) Fantaisie Software. All rights reserved.
;  Dual licensed under the GPL and Fantaisie Software licenses.
;  See LICENSE and LICENSE-FANTAISIE in the project root for license information.
; --------------------------------------------------------------------------------------------

Structure WebViewBaseParameter
  command.i
EndStructure

Structure WebViewInitParameter Extends WebViewBaseParameter
  filename.s
  sourcePath.s
  List includes.s()
EndStructure

Structure WebViewErrorParameter Extends WebViewBaseParameter
  lineId.i
  text.s
EndStructure

Structure WebViewWarningParameter Extends WebViewBaseParameter
  lineId.i
  text.s
EndStructure

Structure WebViewDebugParameter Extends WebViewBaseParameter
  text.s
EndStructure


Structure WebViewControlDebugOutputParameter Extends WebViewBaseParameter
  value.i
  filename.s
EndStructure

Structure WebViewMessage
  JsonParameters$
  TimeStamp.i
EndStructure



; Settings here are also in Global variables because they are needed elsewhere

Procedure WebView_ProcessMessage(JsonParameters$, TimeStamp)
  Protected Json, JsonRoot, ParameterJSON, BaseParameter.WebViewBaseParameter, InitParameter.WebViewInitParameter
  Protected IncludeLength, *NewBuffer, *Output, ErrorParameter.WebViewErrorParameter
  Protected WarningParameter.WebViewWarningParameter, DebugParameter.WebViewDebugParameter
  Protected ControlDebugOutputParameter.WebViewControlDebugOutputParameter
  
  Debug JsonParameters$
  
  If *WebViewDebugger = 0
    ProcedureReturn
  EndIf
  
  ; The callback always returns an array of parameters. In our case, we always have only one parameter, with a specific object
  ;
  Json = ParseJSON(#PB_Any, JsonParameters$)
  If Json = 0
    ProcedureReturn
  EndIf
  
  JsonRoot = JSONValue(Json)
  If JSONType(JsonRoot) <> #PB_JSON_Array Or JSONArraySize(JsonRoot) = 0
    FreeJSON(Json)
    ProcedureReturn
  EndIf
  
  ; Get the first element of the parameter array
  ParameterJSON = GetJSONElement(JsonRoot, 0)
  If JSONType(ParameterJSON) <> #PB_JSON_Object
    FreeJSON(Json)
    ProcedureReturn
  EndIf
  
  ; Get the base parameter, common to all commands
  ExtractJSONStructure(ParameterJSON, @BaseParameter.WebViewBaseParameter, WebViewBaseParameter)
  
  Debug BaseParameter\command
  
  ; Update the debugger structure
  *WebViewDebugger\Command\Command = BaseParameter\command
  *WebViewDebugger\Command\TimeStamp = TimeStamp
    
  Select BaseParameter\command
      
    Case #COMMAND_Init ; Init
      
      ; Map the JSON to a PB structure
      ;
      ExtractJSONStructure(ParameterJSON, @InitParameter.WebViewInitParameter, WebViewInitParameter)
      Debug "****** Init"
      
      Debug "filename: "+ InitParameter\filename
      Debug "sourcePath: "+ InitParameter\sourcePath
      Debug "ListSize " + ListSize(InitParameter\Includes())
      ForEach InitParameter\Includes()
        Debug InitParameter\Includes()
      Next
      
      ; Map to the internal IDE debugger structure format, so we can reuse most of the code for the debugger
      ; It's a bit complex as it was though for native PureBasic executable 
      ;
      *WebViewDebugger\FileName$ = InitParameter\filename
      *WebViewDebugger\NbIncludedFiles = ListSize(InitParameter\includes())
      
      ; Calc the exact needed UTF-8 byte size. The buffer contains the source path, the main filename and all included files as UTF-8
      IncludeLength = StringByteLength(InitParameter\sourcePath, #PB_UTF8) + 1
      IncludeLength + StringByteLength(InitParameter\filename, #PB_UTF8) + 1
      
      ForEach InitParameter\Includes()
        IncludeLength + StringByteLength(InitParameter\Includes(), #PB_UTF8) + 1 ; Include the null terminated char
      Next
      
      *NewBuffer = ReAllocateMemory(*WebViewDebugger\IncludedFiles, IncludeLength)
      If *NewBuffer
        *WebViewDebugger\IncludedFiles = *NewBuffer
        *Output = *NewBuffer
        
        ; Write the source path as UTF-8 in the buffer
        *Output + PokeS(*Output, InitParameter\sourcePath, -1, #PB_UTF8) + 1
        
        ; Write the main filename as UTF-8 in the buffer
        *Output + PokeS(*Output, InitParameter\filename, -1, #PB_UTF8) + 1
        
        ; Write the includes as UTF-8 in the buffer
        ForEach InitParameter\Includes()
          *Output + PokeS(*Output, InitParameter\Includes(), -1, #PB_UTF8) + 1
        Next
      Else
        *WebViewDebugger\NbIncludedFiles = 0
      EndIf
      
      ; Close any previous window before launching a new one
      ;
      If IsWindow(*WebViewDebugger\Windows[#DEBUGGER_WINDOW_Debug])
        CloseWindow(*WebViewDebugger\Windows[#DEBUGGER_WINDOW_Debug])
      EndIf
      
      ; The output window is always created
      CreateDebugWindow(*WebViewDebugger)
      
    Case #COMMAND_Error
      
      ; Map the JSON To a PB Structure
      ;
      ExtractJSONStructure(ParameterJSON, @ErrorParameter.WebViewErrorParameter, WebViewErrorParameter)
      Debug "****** Error"
      
      ; Map to the internal IDE debugger structure format, so we can reuse most of the code for the debugger
      ;
      *WebViewDebugger\Command\Value1 = ErrorParameter\lineId
      *WebViewDebugger\CommandData = UTF8(ErrorParameter\text)
      If *WebViewDebugger\CommandData
        DebuggerCallback(*WebViewDebugger)
      EndIf
      
    Case #COMMAND_Warning
      
      ; Map the JSON To a PB Structure
      ;
      ExtractJSONStructure(ParameterJSON, @WarningParameter.WebViewWarningParameter, WebViewWarningParameter)
      Debug "****** Warning"
      
      ; Map to the internal IDE debugger structure format, so we can reuse most of the code for the debugger
      ;
      *WebViewDebugger\Command\Value1 = WarningParameter\lineId
      *WebViewDebugger\CommandData = UTF8(WarningParameter\text)
      If *WebViewDebugger\CommandData
        DebuggerCallback(*WebViewDebugger)
      EndIf
      
            
    Case #COMMAND_Debug
      
      ; Map the JSON To a PB Structure
      ;
      ExtractJSONStructure(ParameterJSON, @DebugParameter.WebViewDebugParameter, WebViewDebugParameter)
      Debug "****** Debug"
      Debug DebugParameter\text
      
      *WebViewDebugger\IsDebugMessage = #True
      *WebViewDebugger\DebugMessage$ = DebugParameter\text
      UpdateDebugOutputWindow(*WebViewDebugger)
      
      ; show the debug window if needed.
      ; Activating a window processes some events, so the WebView callback can be called again here. The queue in
      ; WebView_Callback() keeps the messages in order: https://forums.spiderbasic.com/viewtopic.php?t=2675
      ;
      If *WebViewDebugger\OutputFirstVisible
        OpenDebugWindow(*WebViewDebugger, #True)
      EndIf
      
    Case #COMMAND_ControlDebugOutput
      
      ; Map the JSON To a PB Structure
      ;
      ExtractJSONStructure(ParameterJSON, @ControlDebugOutputParameter.WebViewControlDebugOutputParameter, WebViewControlDebugOutputParameter)
      Debug "****** ControlDebugOutput"
      Debug ControlDebugOutputParameter\value
      
      *WebViewDebugger\Command\Value1 = ControlDebugOutputParameter\value
      
      ; Use a dynamic allocated memory for 'CommandData' as it is freed below
      If ControlDebugOutputParameter\filename <> ""
        *WebViewDebugger\CommandData = AllocateMemory((Len(ControlDebugOutputParameter\filename)+1)*SizeOf(Character))
        If *WebViewDebugger\CommandData
          PokeS(*WebViewDebugger\CommandData, ControlDebugOutputParameter\filename)
          *WebViewDebugger\Command\DataSize = Len(ControlDebugOutputParameter\filename)
        Else
          *WebViewDebugger\Command\DataSize = 0
        EndIf
      Else
        *WebViewDebugger\Command\DataSize = 0
      EndIf
      
      DebugOutput_DebuggerEvent(*WebViewDebugger)
     
  EndSelect
  
  FreeJSON(Json)
  
  ; There is no 'Communication' object, so Debugger_ProcessIncomingCommands() doesn't free it
  ;
  If *WebViewDebugger\CommandData
    FreeMemory(*WebViewDebugger\CommandData)
    *WebViewDebugger\CommandData = 0
  EndIf
  
EndProcedure


; Processing a message can process events (CloseWindow(), activating a window, a requester...), which
; calls this callback again before the previous message is done. On Linux, a 'Debug' received while
; #COMMAND_Init was closing the previous debug window was added to its destroyed gadget and crashed the IDE.
; So the messages are queued, and processed one after the other, in order.
;
Procedure WebView_Callback(JsonParameters$)
  Static NewList Messages.WebViewMessage()
  Static IsProcessing
  Protected Message.WebViewMessage
  
  LastElement(Messages())
  AddElement(Messages())
  Messages()\JsonParameters$ = JsonParameters$
  Messages()\TimeStamp       = Date() ; when the message arrived, as it can wait in the queue
  
  If IsProcessing = #False
    IsProcessing = #True
    
    While FirstElement(Messages())
      Message = Messages()
      DeleteElement(Messages())
      WebView_ProcessMessage(Message\JsonParameters$, Message\TimeStamp)
    Wend
    
    IsProcessing = #False
  EndIf
  
  ProcedureReturn UTF8("")
EndProcedure



CompilerIf #SpiderBasic And #CompileWindows
Global WebView_TestServerID
Global WebView_TestRoot$
CompilerEndIf

CompilerIf #SpiderBasic And #CompileWindows
Procedure WebView_DiagnosticsCallback(JsonParameters$)
  Protected Json, Root, Online, Worker, CacheOK, ManifestOK, CacheCount
  Json = ParseJSON(#PB_Any, JsonParameters$)
  If Json
    Root = JSONValue(Json)
    If JSONType(Root) = #PB_JSON_Array And JSONArraySize(Root) > 0
      Root = GetJSONElement(Root, 0)
      Online = GetJSONBoolean(GetJSONMember(Root, "online"))
      Worker = GetJSONBoolean(GetJSONMember(Root, "worker"))
      CacheOK = GetJSONBoolean(GetJSONMember(Root, "cache"))
      ManifestOK = GetJSONBoolean(GetJSONMember(Root, "manifest"))
      CacheCount = GetJSONInteger(GetJSONMember(Root, "cacheCount"))
      If Online
        SetGadgetText(#GADGET_WebView_DiagOnline, "● Online")
        SetGadgetColor(#GADGET_WebView_DiagOnline, #PB_Gadget_FrontColor, RGB(0, 128, 0))
      Else
        SetGadgetText(#GADGET_WebView_DiagOnline, "● Offline")
        SetGadgetColor(#GADGET_WebView_DiagOnline, #PB_Gadget_FrontColor, RGB(190, 0, 0))
      EndIf
      If Worker
        SetGadgetText(#GADGET_WebView_DiagWorker, "● Service Worker: aktiv")
        SetGadgetColor(#GADGET_WebView_DiagWorker, #PB_Gadget_FrontColor, RGB(0, 128, 0))
      Else
        SetGadgetText(#GADGET_WebView_DiagWorker, "● Service Worker: nicht aktiv")
        SetGadgetColor(#GADGET_WebView_DiagWorker, #PB_Gadget_FrontColor, RGB(190, 0, 0))
      EndIf
      If CacheOK
        SetGadgetText(#GADGET_WebView_DiagCache, "● Cache Storage: " + Str(CacheCount) + " Einträge")
        SetGadgetColor(#GADGET_WebView_DiagCache, #PB_Gadget_FrontColor, RGB(0, 128, 0))
      Else
        SetGadgetText(#GADGET_WebView_DiagCache, "● Cache Storage: nicht verfügbar")
        SetGadgetColor(#GADGET_WebView_DiagCache, #PB_Gadget_FrontColor, RGB(190, 0, 0))
      EndIf
      If ManifestOK
        SetGadgetText(#GADGET_WebView_DiagManifest, "● Manifest: gefunden und lesbar")
        SetGadgetColor(#GADGET_WebView_DiagManifest, #PB_Gadget_FrontColor, RGB(0, 128, 0))
      Else
        SetGadgetText(#GADGET_WebView_DiagManifest, "● Manifest: fehlt oder fehlerhaft")
        SetGadgetColor(#GADGET_WebView_DiagManifest, #PB_Gadget_FrontColor, RGB(190, 0, 0))
      EndIf
    EndIf
    FreeJSON(Json)
  EndIf
  ProcedureReturn UTF8("")
EndProcedure
CompilerEndIf


Procedure WebView_CreateFunction(*Entry.ToolsPanelEntry)
  
  StringGadget(#GADGET_WebView_Url, 4, 4, 0, 25, "", #PB_String_ReadOnly)
  ButtonImageGadget(#GADGET_WebView_OpenBrowser, 0, 4, 25, 25, ImageID(#IMAGE_WebView_OpenBrowser))
  CompilerIf #SpiderBasic And #CompileWindows
    ButtonGadget(#GADGET_WebView_TestStart, 4, 33, 150, 25, Language("ToolsPanel", "PwaTestOpen"))
    ButtonGadget(#GADGET_WebView_Diagnose, 160, 33, 180, 25, Language("ToolsPanel", "PwaTestDiagnose"))
  CompilerEndIf
  
  TextGadget(#GADGET_WebView_Status, 4, 64, 400, 20, Language("ToolsPanel", "PwaTestServerStopped"))
  CompilerIf #SpiderBasic And #CompileWindows
    TextGadget(#GADGET_WebView_DiagOnline, 4, 86, 220, 18, Language("ToolsPanel", "PwaTestOnline"))
    TextGadget(#GADGET_WebView_DiagWorker, 230, 86, 250, 18, Language("ToolsPanel", "PwaTestWorker"))
    TextGadget(#GADGET_WebView_DiagCache, 490, 86, 220, 18, Language("ToolsPanel", "PwaTestCache"))
    TextGadget(#GADGET_WebView_DiagManifest, 720, 86, 240, 18, Language("ToolsPanel", "PwaTestManifest"))
  CompilerEndIf
  ; Create the WebView with a valid initial size. A zero-sized WebView can fail
  ; during native control creation before the resize handler gets a chance to run.
  If WebViewGadget(#GADGET_WebView_WebView, 0, 108, 1090, 620, #PB_WebView_Debug)
    BindWebViewCallback(#GADGET_WebView_WebView, "spiderDebug", @WebView_Callback())
    CompilerIf #SpiderBasic And #CompileWindows
      BindWebViewCallback(#GADGET_WebView_WebView, "pwaDiagnostics", @WebView_DiagnosticsCallback())
    CompilerEndIf
    WebViewOpen = #True
  Else
    WebViewOpen = #False
    SetGadgetText(#GADGET_WebView_Status, "WebView konnte nicht initialisiert werden.")
    MessageRequester(Language("Misc", "Error"), "Das WebView-Gadget konnte nicht erstellt werden. Bitte WebView2-Runtime und IDE-Build pruefen.", #FLAG_Error)
  EndIf
EndProcedure

Procedure WebView_DestroyFunction(*Entry.ToolsPanelEntry)
  
  CompilerIf #SpiderBasic And #CompileWindows
    If WebView_TestServerID
      sbWebServer::Stop(WebView_TestServerID)
      WebView_TestServerID = 0
      WebView_TestRoot$ = ""
    EndIf
  CompilerEndIf
  If IsGadget(#GADGET_WebView_WebView)
    UnbindWebViewCallback(#GADGET_WebView_WebView, "spiderDebug")
    CompilerIf #SpiderBasic And #CompileWindows
      UnbindWebViewCallback(#GADGET_WebView_WebView, "pwaDiagnostics")
    CompilerEndIf
  EndIf
  WebViewOpen = #False
EndProcedure


Procedure WebView_ResizeHandler(*Entry.ToolsPanelEntry, PanelWidth, PanelHeight)
  Protected UrlWidth, WebViewHeight
  
  If IsGadget(#GADGET_WebView_Url)
    UrlWidth = PanelWidth - 35
    If UrlWidth < 0 : UrlWidth = 0 : EndIf
    ResizeGadget(#GADGET_WebView_Url, #PB_Ignore, #PB_Ignore, UrlWidth, #PB_Ignore)
  EndIf
  
  If IsGadget(#GADGET_WebView_OpenBrowser)
    ResizeGadget(#GADGET_WebView_OpenBrowser, PanelWidth - 27, #PB_Ignore, #PB_Ignore, #PB_Ignore)
  EndIf
  
  CompilerIf #SpiderBasic And #CompileWindows
    If IsGadget(#GADGET_WebView_TestStart)
      ResizeGadget(#GADGET_WebView_TestStart, 4, 33, 150, #PB_Ignore)
      ResizeGadget(#GADGET_WebView_Diagnose, 160, 33, 180, #PB_Ignore)
      ResizeGadget(#GADGET_WebView_DiagOnline, 4, 86, PanelWidth / 4 - 8, #PB_Ignore)
      ResizeGadget(#GADGET_WebView_DiagWorker, PanelWidth / 4, 86, PanelWidth / 4 - 8, #PB_Ignore)
      ResizeGadget(#GADGET_WebView_DiagCache, PanelWidth / 2, 86, PanelWidth / 4 - 8, #PB_Ignore)
      ResizeGadget(#GADGET_WebView_DiagManifest, PanelWidth * 3 / 4, 86, PanelWidth / 4 - 8, #PB_Ignore)
    EndIf
  CompilerEndIf
  If IsGadget(#GADGET_WebView_WebView)
    If PanelWidth < 0 : PanelWidth = 0 : EndIf
    ResizeGadget(#GADGET_WebView_Status, 4, 64, PanelWidth - 8, 20)
    WebViewHeight = PanelHeight - GadgetY(#GADGET_WebView_WebView)
    If WebViewHeight < 0 : WebViewHeight = 0 : EndIf
    ResizeGadget(#GADGET_WebView_WebView, #PB_Ignore, #PB_Ignore, PanelWidth, WebViewHeight)
  EndIf
  
EndProcedure

Procedure WebView_EventHandler(*Entry.ToolsPanelEntry, EventGadgetID)
  CompilerIf #SpiderBasic And #CompileWindows
    Protected RootPath$, InitialPath$, SelectedFile$, RuntimePath$, ServerID
  CompilerEndIf
  Select EventGadgetID
    Case #GADGET_WebView_OpenBrowser
      If IsGadget(#GADGET_WebView_Url)
        OpenSpiderWebBrowser(GetGadgetText(#GADGET_WebView_Url))
      EndIf
    CompilerIf #SpiderBasic And #CompileWindows
    Case #GADGET_WebView_TestStart
      ; Prefer the directory of the currently loaded source file.
      If *ActiveSource And *ActiveSource\FileName$ <> ""
        InitialPath$ = GetPathPart(*ActiveSource\FileName$)
      ElseIf IsProject And ProjectFile$ <> ""
        InitialPath$ = GetPathPart(ProjectFile$)
      Else
        InitialPath$ = SourcePath$
      EndIf
      If InitialPath$ = "" Or FileSize(InitialPath$) <> -2
        InitialPath$ = GetCurrentDirectory()
      EndIf
      ; Select the actual HTML entry point. Keep the dialog title ASCII-only to
      ; avoid code-page conversion issues in the native Windows requester.
      SelectedFile$ = OpenFileRequester("Select PWA start page", InitialPath$ + "*.html", "HTML files (*.html;*.htm)|*.html;*.htm|All files (*.*)|*.*", 0)
      If SelectedFile$ <> ""
        RootPath$ = GetPathPart(SelectedFile$)
        If WebView_TestServerID
          sbWebServer::Stop(WebView_TestServerID)
          WebView_TestServerID = 0
        EndIf
        ; Map the generated SpiderBasic runtime to its reserved URL namespace.
        RuntimePath$ = RootPath$ + "spiderbasic\"
        If FileSize(RuntimePath$) <> -2
          RuntimePath$ = ""
        EndIf
        ServerID = sbWebServer::Start(RootPath$, 0, RuntimePath$)
        If ServerID
          WebView_TestServerID = ServerID
          WebView_TestRoot$ = RootPath$
          SetWebViewUrl(sbWebServer::GetURL(ServerID) + GetFilePart(SelectedFile$))
          SetGadgetText(#GADGET_WebView_Status, Language("ToolsPanel", "PwaTestServerRunning"))
          DisableGadget(#GADGET_WebView_TestStart, #True)
          SetGadgetText(#GADGET_WebView_DiagOnline, "● Diagnose: ausstehend")
          SetGadgetText(#GADGET_WebView_DiagWorker, "● Service Worker: ausstehend")
          SetGadgetText(#GADGET_WebView_DiagCache, "● Cache Storage: ausstehend")
          SetGadgetText(#GADGET_WebView_DiagManifest, "● Manifest: ausstehend")
        Else
          SetGadgetText(#GADGET_WebView_Status, Language("ToolsPanel", "PwaTestServerError"))
          MessageRequester(Language("Misc", "Error"), sbWebServer::GetLastError(0), #FLAG_Error)
        EndIf
      EndIf
    Case #GADGET_WebView_Diagnose
      If IsGadget(#GADGET_WebView_WebView) And WebView_TestServerID
        WebViewExecuteScript(#GADGET_WebView_WebView, ~"(async()=>{const out={online:navigator.onLine,worker:false,cache:false,cacheCount:0,manifest:false};try{if('serviceWorker' in navigator){const regs=await navigator.serviceWorker.getRegistrations();out.worker=!!navigator.serviceWorker.controller||regs.some(r=>!!r.active);}}catch(e){}try{if('caches' in window){const keys=await caches.keys();out.cache=true;for(const k of keys){const c=await caches.open(k);out.cacheCount+=(await c.keys()).length;}}}catch(e){out.cache=false;}try{const link=document.querySelector('link[rel=manifest]');if(link){const response=await fetch(link.href,{cache:'no-store'});if(response.ok){const m=await response.json();out.manifest=!!(m.name||m.short_name)&&!!m.start_url&&!!m.display;}}}catch(e){}window.pwaDiagnostics(out);})();")
      EndIf
    CompilerEndIf
  EndSelect

EndProcedure


Procedure WebView_PreferenceStart(*Entry.ToolsPanelEntry)
EndProcedure


Procedure WebView_PreferenceApply(*Entry.ToolsPanelEntry)
EndProcedure


Procedure WebView_PreferenceCreate(*Entry.ToolsPanelEntry)
EndProcedure


Procedure WebView_PreferenceDestroy(*Entry.ToolsPanelEntry)
EndProcedure


Procedure WebView_PreferenceEvents(*Entry.ToolsPanelEntry, EventGadgetID)
EndProcedure


Procedure WebView_PreferenceChanged(*Entry.ToolsPanelEntry, IsConfigOpen)
EndProcedure

Procedure SetWebViewUrl(Url$)
  If Url$ <> ""
    ActivateTool("WebView")
  ElseIf WebViewOpen = #False
    ProcedureReturn
  EndIf
  
  If IsGadget(#GADGET_WebView_Url)
    SetGadgetText(#GADGET_WebView_Url, Url$)
  EndIf
  
  If IsGadget(#GADGET_WebView_WebView)
    SetGadgetText(#GADGET_WebView_WebView, Url$)
    If Url$ <> ""
      SetActiveGadget(#GADGET_WebView_WebView)
    EndIf
  EndIf
EndProcedure


Procedure OpenSpiderWebBrowser(Url$)
  
  If Url$ = ""
    ProcedureReturn
  EndIf
  
  CompilerIf #CompileWindows
    If OptionWebBrowser$
      RunProgram(OptionWebBrowser$, Url$, "")
    Else
      RunProgram(Url$) ; Will launch the default browser
    EndIf
    
  CompilerElseIf #CompileLinux
    If OptionWebBrowser$
      RunProgram(OptionWebBrowser$, Url$, "")
    Else
      RunProgram("xdg-open", Url$, "") ; Will launch the default browser
    EndIf
    
  CompilerElseIf #CompileMac
    If OptionWebBrowser$
      RunProgram("open", "-a " + #DQUOTE$ + OptionWebBrowser$ + #DQUOTE$ + " " + #DQUOTE$ + Url$ + #DQUOTE$, "")
    Else
      RunProgram("open", #DQUOTE$ + Url$ + #DQUOTE$, "") ; Will launch the default browser
    EndIf
  CompilerEndIf
  
EndProcedure



;- Initialisation code
; This will make this Tool available to the editor
;
Define WebView_VT.ToolsPanelFunctions

WebView_VT\CreateFunction      = @WebView_CreateFunction()
WebView_VT\DestroyFunction     = @WebView_DestroyFunction()
WebView_VT\ResizeHandler       = @WebView_ResizeHandler()
WebView_VT\EventHandler        = @WebView_EventHandler()
WebView_VT\PreferenceStart     = @WebView_PreferenceStart()
WebView_VT\PreferenceApply     = @WebView_PreferenceApply()
WebView_VT\PreferenceCreate    = @WebView_PreferenceCreate()
WebView_VT\PreferenceDestroy   = @WebView_PreferenceDestroy()
WebView_VT\PreferenceEvents    = @WebView_PreferenceEvents()
WebView_VT\PreferenceChanged   = @WebView_PreferenceChanged()


AddElement(AvailablePanelTools())

AvailablePanelTools()\FunctionsVT          = @WebView_VT
AvailablePanelTools()\NeedPreferences      = 0 ; the one setting is stored in the global section
AvailablePanelTools()\NeedConfiguration    = 0
AvailablePanelTools()\PreferencesWidth     = 320
AvailablePanelTools()\PreferencesHeight    = 80
AvailablePanelTools()\NeedDestroyFunction  = 1
AvailablePanelTools()\ToolID$              = "WebView"
AvailablePanelTools()\PanelTitle$          = "WebViewShort"
AvailablePanelTools()\ToolName$            = "WebViewLong"
AvailablePanelTools()\PanelTabOrder        = 0 ; standalone PWA test window, not a ToolsPanel tab
AvailablePanelTools()\ToolWindowWidth      = 1100
AvailablePanelTools()\ToolWindowHeight     = 760
AvailablePanelTools()\ToolMinWindowWidth   = 640
AvailablePanelTools()\ToolMinWindowHeight  = 480

