; Tests for the ChatGPT toolbar command and ToolsPanel integration.

CompilerIf Subsystem("Gtk2") = 0
#SpiderBasic = 1
PureUnitOptions(MainCode, ThreadOnly)
XIncludeFile "TestEnvironment.pbi"

ProcedureUnit ChatGPTCompilerErrorsPrepareAndClearPrompt()
  Protected Window, Editor, Source.SourceFile, *PreviousSource = *ActiveSource, *Bytes
  Protected Version, Pixel, TopEdge, BottomEdge, OldOpen = ChatGPT_IsOpen
  Window = OpenWindow(#PB_Any, 0, 0, 400, 150, "", #PB_Window_Invisible)
  Assert(Window <> 0)
  Editor = ScintillaGadget(#PB_Any, 0, 30, 200, 80, 0)
  Assert(IsGadget(Editor))
  ChatGPT_DiagnosticGadget = StringGadget(#PB_Any, 0, 0, 200, 25, "")
  ChatGPT_DiagnosticButton = ButtonGadget(#PB_Any, 210, 0, 120, 25, "Analyze error")
  ChatGPT_DiagnosticAlertButton = CanvasGadget(#PB_Any, 210, 0, 120, 25, #PB_Canvas_Keyboard)
  ChatGPT_ErrorGadget = ButtonGadget(#PB_Any, 0, 120, 72, 25, "Error")
  ChatGPT_ErrorAlertGadget = CanvasGadget(#PB_Any, 0, 120, 72, 25, #PB_Canvas_Keyboard)
  Source\EditorGadget = Editor
  Source\Parser\Encoding = 1
  Source\FileName$ = UnitTestDirectory$ + "test.sb"
  *ActiveSource = @Source
  *Bytes = UTF8("source-content")
  ScintillaSendMessage(Editor, #SCI_SETCODEPAGE, #SC_CP_UTF8)
  ScintillaSendMessage(Editor, #SCI_SETTEXT, 0, *Bytes)
  FreeMemory(*Bytes)
  ChatGPT_CompilerPrompt$ = ""
  ChatGPT_IsOpen = #False
  ChatGPT_RecordCompilerError("closed-error", Source\FileName$)
  Assert(ChatGPT_CompilerPrompt$ = "", "A closed assistant captured a compiler error")
  ChatGPT_IsOpen = #True
  ChatGPT_RecordCompilerError("line 4: actual syntax error", Source\FileName$)
  Assert(FindString(ChatGPT_CompilerPrompt$, "line 4: actual syntax error") > 0)
  Assert(FindString(ChatGPT_CompilerPrompt$, "Compiler or diagnostic message:") = 0)
  Assert(FindString(ChatGPT_CompilerPrompt$, "'''text") = 0)
  Assert(FindString(ChatGPT_CompilerPrompt$, "source-content") > 0)
  Assert(FindString(ChatGPT_CompilerPrompt$, "Analyze the reported problem") > 0)
  Assert(GetGadgetText(ChatGPT_DiagnosticGadget) = "line 4: actual syntax error")
  Assert(GadgetType(ChatGPT_DiagnosticButton) = #PB_GadgetType_Button, "Normal control is not a native button")
  Assert(StartDrawing(CanvasOutput(ChatGPT_DiagnosticAlertButton)))
  Pixel = Point(5, 5)
  TopEdge = Point(6, 1)
  BottomEdge = Point(6, OutputHeight() - 2)
  StopDrawing()
  Assert(Pixel = RGB(180, 35, 35), "Compiler error button is not red")
  Assert(TopEdge = RGB(180, 35, 35) And BottomEdge = RGB(105, 20, 20), "Alert button does not have a raised lower edge")
  Assert(ChatGPT_ErrorAlert, "Error button did not record the alert")
  Assert(StartDrawing(CanvasOutput(ChatGPT_ErrorAlertGadget)))
  Pixel = Point(5, 5)
  StopDrawing()
  Assert(Pixel = RGB(180, 35, 35), "Error button does not use the diagnostic alert color")
  CompilerIf #CompileWindows
    Assert(GetWindowLongPtr_(GadgetID(ChatGPT_DiagnosticButton), #GWL_STYLE) & #WS_VISIBLE = 0)
    Assert(GetWindowLongPtr_(GadgetID(ChatGPT_DiagnosticAlertButton), #GWL_STYLE) & #WS_VISIBLE)
    Assert(GetWindowLongPtr_(GadgetID(ChatGPT_ErrorGadget), #GWL_STYLE) & #WS_VISIBLE = 0)
    Assert(GetWindowLongPtr_(GadgetID(ChatGPT_ErrorAlertGadget), #GWL_STYLE) & #WS_VISIBLE)
  CompilerEndIf
  Version = ChatGPT_CompilerPromptVersion
  ChatGPT_FinishCompilerPrompt(Version, -1)
  Assert(ChatGPT_CompilerPrompt$ <> "", "A dialog creation failure cleared the error")
  ChatGPT_RecordCompilerError("newer error", UnitTestDirectory$ + "other.sb")
  Assert(FindString(ChatGPT_CompilerPrompt$, "newer error") > 0)
  Assert(FindString(ChatGPT_CompilerPrompt$, "source-content") = 0, "Unrelated source was included")
  ChatGPT_FinishCompilerPrompt(Version, 0)
  Assert(ChatGPT_CompilerPrompt$ <> "", "An older dialog cleared a newer error")
  ChatGPT_FinishCompilerPrompt(ChatGPT_CompilerPromptVersion, 0)
  Assert(ChatGPT_CompilerPrompt$ = "", "Cancel did not clear the pending error")
  Assert(ChatGPT_ErrorAlert = #False, "Clearing the diagnostic did not clear the error alert")
  CompilerIf #CompileWindows
    Assert(GetWindowLongPtr_(GadgetID(ChatGPT_DiagnosticButton), #GWL_STYLE) & #WS_VISIBLE)
    Assert(GetWindowLongPtr_(GadgetID(ChatGPT_DiagnosticAlertButton), #GWL_STYLE) & #WS_VISIBLE = 0)
  CompilerEndIf
  ChatGPT_RecordCompilerError("another error", Source\FileName$)
  ChatGPT_FinishCompilerPrompt(ChatGPT_CompilerPromptVersion, 1)
  Assert(ChatGPT_CompilerPrompt$ = "", "Insertion did not clear the pending error")
  *ActiveSource = *PreviousSource
  ChatGPT_DiagnosticGadget = -1
  ChatGPT_DiagnosticButton = -1
  ChatGPT_DiagnosticAlertButton = -1
  ChatGPT_ErrorGadget = -1
  ChatGPT_ErrorAlertGadget = -1
  ChatGPT_IsOpen = OldOpen
  CloseWindow(Window)
EndProcedureUnit

ProcedureUnit ChatGPTPromptScriptPreservesSpecialCharacters()
  Protected Text$ = "quote " + Chr(34) + " slash \ CRLF" + #CRLF$ + "tab" + #TAB$ + " end"
  Protected Script$ = ChatGPT_InsertScript(Text$, 7), Start, Json, Value
  Start = FindString(Script$, "})(", 1)
  Assert(Start > 0, "Insertion script has no JSON argument")
  Json = ParseJSON(#PB_Any, Mid(Script$, Start + 3, Len(Script$) - Start - 4))
  Assert(Json <> 0, "Prompt is not a valid JSON string")
  Value = JSONValue(Json)
  Assert(JSONType(Value) = #PB_JSON_String)
  Assert(GetJSONString(Value) = Text$, "Prompt changed during JavaScript serialization")
  FreeJSON(Json)
  ChatGPT_InsertRequest = 7
  ChatGPT_InsertResult = 0
  ChatGPT_InsertCallback("[ " + Chr(34) + "inserted" + Chr(34) + ", 6 ]")
  Assert(ChatGPT_InsertResult = 0, "A stale insertion response was accepted")
  ChatGPT_InsertCallback("[ " + Chr(34) + "inserted" + Chr(34) + ", 7 ]")
  Assert(ChatGPT_InsertResult = 1)
  ChatGPT_InsertCallback("[ " + Chr(34) + "not-found" + Chr(34) + ", 7 ]")
  Assert(ChatGPT_InsertResult = -1)
  ChatGPT_InsertResult = 0
EndProcedureUnit

Global ChatGPTTestWebValue$, ChatGPTTestWebReady

Procedure ChatGPTTestWebCallback(Parameters$)
  Protected Json = ParseJSON(#PB_Any, Parameters$), Value
  If Json
    Value = JSONValue(Json)
    If JSONType(Value) = #PB_JSON_Array And JSONArraySize(Value) = 1
      ChatGPTTestWebValue$ = GetJSONString(GetJSONElement(Value, 0))
      ChatGPTTestWebReady = #True
    EndIf
    FreeJSON(Json)
  EndIf
  ProcedureReturn UTF8("")
EndProcedure

ProcedureUnit ChatGPTInsertsIntoWebViewOffline()
  Protected Window, Entry.ToolsPanelEntry, Deadline.q, File$, OldURL$ = ChatGPT_CurrentURL$
  Protected Prompt$ = "quote " + Chr(34) + " slash \ CRLF" + #CRLF$ + "tab" + #TAB$ + " end"
  File$ = WriteTestSource("<!doctype html><meta charset='utf-8'><textarea id='prompt-textarea'>beforeAFTER</textarea><script>window.onload=function(){window.spiderAIUnitResult('ready');}</script>", "chatgpt-insert-test.html")
  Window = OpenWindow(#PB_Any, 0, 0, 500, 300, "", #PB_Window_Invisible)
  Assert(Window <> 0)
  ChatGPT_CurrentURL$ = "about:blank"
  ChatGPT_CreateFunction(@Entry)
  Assert(ChatGPT_IsOpen)
  BindWebViewCallback(ChatGPT_WebView, "spiderAIUnitResult", @ChatGPTTestWebCallback())
  ChatGPTTestWebReady = #False
  SetGadgetText(ChatGPT_WebView, "file:///" + ReplaceString(ReplaceString(File$, "\", "/"), " ", "%20"))
  Deadline = ElapsedMilliseconds() + 10000
  While ChatGPTTestWebReady = #False And ElapsedMilliseconds() < Deadline
    WaitWindowEvent(50)
  Wend
  Assert(ChatGPTTestWebReady And ChatGPTTestWebValue$ = "ready", "Offline WebView page did not load")
  ChatGPT_RecordCompilerError("test compiler error", "test.sb")
  Assert(ChatGPT_ErrorAlert)
  PostEvent(#PB_Event_Gadget, Window, ChatGPT_ErrorAlertGadget, #PB_EventType_LeftClick)
  Deadline = ElapsedMilliseconds() + 5000
  Repeat
    WaitWindowEvent(50)
  Until EventGadget() = ChatGPT_ErrorAlertGadget Or ElapsedMilliseconds() >= Deadline
  Assert(EventGadget() = ChatGPT_ErrorAlertGadget, "Error button event was not delivered")
  ChatGPT_EventHandler(@Entry, ChatGPT_ErrorAlertGadget)
  Assert(ChatGPT_ErrorAlert = #False, "Click did not restore the normal error button")
  Assert(ChatGPT_InsertResult = 1, "The compiler error was not inserted")
  Assert(ChatGPT_CompilerPrompt$ <> "", "Error click cleared the diagnostic prompt")
  Assert(ChatGPT_CompilerError$ <> "", "Error click cleared the reusable compiler error")
  CompilerIf #CompileWindows
    Assert(GetWindowLongPtr_(GadgetID(ChatGPT_ErrorGadget), #GWL_STYLE) & #WS_VISIBLE)
    Assert(GetWindowLongPtr_(GadgetID(ChatGPT_ErrorAlertGadget), #GWL_STYLE) & #WS_VISIBLE = 0)
    Assert(GetWindowLongPtr_(GadgetID(ChatGPT_DiagnosticAlertButton), #GWL_STYLE) & #WS_VISIBLE)
  CompilerEndIf
  ChatGPT_RecordCompilerError("another compiler error", "test.sb")
  Assert(ChatGPT_ErrorAlert, "A new error did not restore the alert")
  WebViewExecuteScript(ChatGPT_WebView, "document.querySelector('textarea').value='beforeAFTER';")
  ChatGPT_InsertResult = 0
  ChatGPT_InsertRequest + 1
  ChatGPTTestWebReady = #False
  WebViewExecuteScript(ChatGPT_WebView, "var e=document.querySelector('textarea');e.focus();e.setSelectionRange(6,6);" + ChatGPT_InsertScript(Prompt$, ChatGPT_InsertRequest) + "window.spiderAIUnitResult(e.value);")
  Deadline = ElapsedMilliseconds() + 10000
  While (ChatGPT_InsertResult = 0 Or ChatGPTTestWebReady = #False) And ElapsedMilliseconds() < Deadline
    WaitWindowEvent(50)
  Wend
  Assert(ChatGPT_InsertResult = 1, "WebView did not confirm insertion")
  Assert(ChatGPTTestWebReady, "WebView did not return the input value")
  Assert(ChatGPTTestWebValue$ = "before" + ReplaceString(Prompt$, #CRLF$, #LF$) + "AFTER", "Prompt was not inserted at the caret")
  UnbindWebViewCallback(ChatGPT_WebView, "spiderAIUnitResult")
  ChatGPT_DestroyFunction(@Entry)
  CloseWindow(Window)
  ChatGPT_CurrentURL$ = OldURL$
  ChatGPT_InsertResult = 0
EndProcedureUnit

Procedure.i ChatGPTTestCountBluePixels(Gadget)
  Protected X, Y, Color, Count
  If StartDrawing(CanvasOutput(Gadget))
    For Y = 0 To OutputHeight() - 1
      For X = 0 To OutputWidth() - 1
        Color = Point(X, Y)
        If Blue(Color) > Red(Color) + 30 And Blue(Color) > Green(Color) + 15
          Count + 1
        EndIf
      Next
    Next
    StopDrawing()
  EndIf
  ProcedureReturn Count
EndProcedure

ProcedureUnit ChatGPTTablerIconsAndThemeFallback()
  Protected OldPath$ = PureBasicPath$, OldTheme$ = CurrentTheme$, OldURL$ = ChatGPT_CurrentURL$
  Protected ThemePath$ = #PB_Compiler_FilePath + ".." + #Separator + ".." + #Separator + ".." + #Separator + "Portable" + #Separator + "Themes" + #Separator + "TablerTheme.zip"
  Protected Window, Entry.ToolsPanelEntry, Image, Index, Size, Before, After, PreviousDelta, OldCount = ToolbarItemCount

  Assert(FileSize(ThemePath$) > 0, "Tabler theme archive is missing")
  Assert(CreateDirectory(UnitTestDirectory$ + #DEFAULT_ThemePath), "Could not create theme directory")
  Assert(CopyFile(ThemePath$, UnitTestDirectory$ + #DEFAULT_ThemePath + "TablerTheme.zip"), "Could not copy Tabler theme")
  PureBasicPath$ = UnitTestDirectory$
  CurrentTheme$ = "TablerTheme.zip"
  LoadTheme()
  Assert(CurrentTheme$ = "TablerTheme.zip", "Tabler theme was not loaded")
  For Image = #IMAGE_ChatGPT_Back To #IMAGE_ChatGPT_Home
    Assert(IsImage(Image), "ChatGPT navigation image is missing")
    Assert(ImageWidth(Image) = DesktopScaledX(16), "Unexpected navigation image width")
    Assert(ImageHeight(Image) = DesktopScaledY(16), "Unexpected navigation image height")
  Next
  Assert(IsImage(#IMAGE_WebView_OpenBrowser), "External browser image is missing")
  Assert(ImageWidth(#IMAGE_WebView_OpenBrowser) = DesktopScaledX(16))
  Assert(ImageHeight(#IMAGE_WebView_OpenBrowser) = DesktopScaledY(16))

  For Index = 1 To #NB_ToolbarMenuItems
    If ToolbarMenuID(Index) = #MENU_ChatGPT : Break : EndIf
  Next
  Assert(Index <= #NB_ToolbarMenuItems And ToolbarMenuIcon(Index), "AI toolbar image is missing")
  Window = OpenWindow(#PB_Any, 0, 0, 900, 200, "", #PB_Window_Invisible)
  Assert(Window <> 0, "Could not create theme test window")
  ToolbarItemCount = 0
  For Size = 16 To 32 Step 8
    Image = ToolbarMenuIcon(Index)
    ToolbarMenuIcon(Index) = 0
    Assert(ToolBarEx_Create(0, 0, 900, Window, Size))
    Before = ChatGPTTestCountBluePixels(ToolBarExGadget)
    ToolBarEx_Free()
    ToolbarMenuIcon(Index) = Image
    Assert(ToolBarEx_Create(0, 0, 900, Window, Size))
    After = ChatGPTTestCountBluePixels(ToolBarExGadget)
    Assert(After - Before > PreviousDelta, "The AI toolbar icon did not grow with the configured size")
    PreviousDelta = After - Before
    ToolBarEx_Free()
  Next
  ToolbarItemCount = OldCount

  ChatGPT_CurrentURL$ = "about:blank"
  ChatGPT_CreateFunction(@Entry)
  Assert(GadgetType(ChatGPT_BackGadget) = #PB_GadgetType_ButtonImage)
  Assert(GadgetType(ChatGPT_ForwardGadget) = #PB_GadgetType_ButtonImage)
  Assert(GadgetType(ChatGPT_ReloadGadget) = #PB_GadgetType_ButtonImage)
  Assert(GadgetType(ChatGPT_HomeGadget) = #PB_GadgetType_ButtonImage)
  Assert(GadgetType(ChatGPT_OpenBrowserGadget) = #PB_GadgetType_ButtonImage)
  ChatGPT_DestroyFunction(@Entry)
  CloseWindow(Window)

  CurrentTheme$ = ""
  LoadTheme()
  For Image = #IMAGE_ChatGPT_Back To #IMAGE_ChatGPT_Home
    Assert(IsImage(Image) = 0, "Previous theme's navigation icon remained loaded")
  Next
  Window = OpenWindow(#PB_Any, 0, 0, 400, 200, "", #PB_Window_Invisible)
  Assert(Window <> 0)
  ChatGPT_CreateFunction(@Entry)
  Assert(GadgetType(ChatGPT_BackGadget) = #PB_GadgetType_Button)
  Assert(GetGadgetText(ChatGPT_BackGadget) = "<")
  Assert(GetGadgetText(ChatGPT_ForwardGadget) = ">")
  Assert(GetGadgetText(ChatGPT_ReloadGadget) = "R")
  Assert(GetGadgetText(ChatGPT_HomeGadget) = "H")
  ChatGPT_DestroyFunction(@Entry)
  CloseWindow(Window)
  ChatGPT_CurrentURL$ = OldURL$
  PureBasicPath$ = OldPath$
  CurrentTheme$ = OldTheme$
  LoadTheme()
EndProcedureUnit

ProcedureUnit ChatGPTToolbarButtonIsAvailableOnce()
  Protected Window, Size, Index, PreviousCount = ToolbarItemCount

  Window = OpenWindow(#PB_Any, 0, 0, 900, 120, "", #PB_Window_Invisible)
  Assert(Window <> 0, "Could not create toolbar test window")
  Assert(ToolbarMenuName$(#NB_ToolbarMenuItems) = "Menu:About", "Toolbar command registry count is incorrect")

  For Size = 16 To 32 Step 8
    Assert(ToolBarEx_Create(0, 0, 900, Window, Size))
    Index = ToolBarEx_FindCommandIndex(#MENU_ChatGPT)
    Assert(Index >= 0, "ChatGPT button is missing")
    ToolBar::RemoveItem(ToolBarExGadget, Index)
    Assert(ToolBarEx_FindCommandIndex(#MENU_ChatGPT) < 0, "ChatGPT button was added twice")
    ToolBarEx_Free()
  Next

  ToolbarItemCount + 1
  Toolbar(ToolbarItemCount)\Name$ = "Menu:ChatGPT"
  Toolbar(ToolbarItemCount)\Action$ = "Menu:ChatGPT"
  Assert(ToolBarEx_Create(0, 0, 900, Window, 16))
  Index = ToolBarEx_FindCommandIndex(#MENU_ChatGPT)
  Assert(Index >= 0, "Configured ChatGPT button is missing")
  ToolBar::RemoveItem(ToolBarExGadget, Index)
  Assert(ToolBarEx_FindCommandIndex(#MENU_ChatGPT) < 0, "Configured ChatGPT button was added twice")
  ToolBarEx_Free()
  ToolbarItemCount = PreviousCount
  CloseWindow(Window)
EndProcedureUnit

ProcedureUnit ChatGPTMenuOpensSeparateWindowWithoutNetwork()
  Protected *Entry.ToolsPanelEntry, OldMode = ToolsPanelMode, Window, OldURL$ = ChatGPT_CurrentURL$

  ForEach AvailablePanelTools()
    If AvailablePanelTools()\ToolID$ = "ChatGPT"
      *Entry = @AvailablePanelTools()
      Break
    EndIf
  Next
  Assert(*Entry <> 0, "ChatGPT tool was not registered")
  ToolsPanelMode = 0
  ChatGPT_CurrentURL$ = "about:blank"
  MainMenuEvent(#MENU_ChatGPT)
  Window = *Entry\ToolWindowID
  Assert(*Entry\IsSeparateWindow And IsWindow(Window), "The command did not open a tool window")
  Assert(ChatGPT_IsOpen, "ChatGPT WebView was not created")
  MainMenuEvent(#MENU_ChatGPT)
  Assert(*Entry\ToolWindowID = Window, "Repeated activation created another window")

  ChatGPT_DestroyFunction(*Entry)
  CloseWindow(Window)
  *Entry\ToolWindowID = -1
  *Entry\IsSeparateWindow = 0
  ToolsPanelMode = OldMode
  ChatGPT_CurrentURL$ = OldURL$
EndProcedureUnit

ProcedureUnit ChatGPTMenuActivatesPanelWithoutNetwork()
  Protected Window, *Entry.ToolsPanelEntry, *Added, Index, OldMode = ToolsPanelMode
  Protected OldVisible = ToolsPanelVisible, OldAutoHide = ToolsPanelAutoHide, *OldTool = CurrentTool
  Protected OldURL$ = ChatGPT_CurrentURL$

  ForEach AvailablePanelTools()
    If AvailablePanelTools()\ToolID$ = "ChatGPT"
      *Entry = @AvailablePanelTools()
      Break
    EndIf
  Next
  Assert(*Entry <> 0, "ChatGPT tool was not registered")
  Assert(*Entry\PanelTabOrder = 0, "ChatGPT should not open on startup by default")
  Window = OpenWindow(#PB_Any, 0, 0, 400, 250, "", #PB_Window_Invisible)
  Assert(Window <> 0, "Could not create panel test window")
  Assert(PanelGadget(#GADGET_ToolsPanel, 0, 0, 350, 220))
  ForEach UsedPanelTools()
    AddGadgetItem(#GADGET_ToolsPanel, -1, "other")
  Next
  AddElement(UsedPanelTools())
  UsedPanelTools() = *Entry
  *Added = @UsedPanelTools()
  Index = ListIndex(UsedPanelTools())
  AddGadgetItem(#GADGET_ToolsPanel, -1, "AI")
  ChatGPT_CurrentURL$ = "about:blank"
  ChatGPT_CreateFunction(*Entry)
  CloseGadgetList()
  Assert(ChatGPT_IsOpen, "ChatGPT WebView was not created")
  ToolsPanelMode = 1
  ToolsPanelVisible = 0
  ToolsPanelAutoHide = 0
  CurrentTool = 0
  MainMenuEvent(#MENU_ChatGPT)
  Assert(GetGadgetState(#GADGET_ToolsPanel) = Index, "The command did not select the ChatGPT panel")
  Assert(CurrentTool = *Entry)

  ChatGPT_ResizeHandler(*Entry, 200, 200)
  Assert(GadgetY(ChatGPT_ProviderGadget) < GadgetY(ChatGPT_BackGadget))
  Assert(GadgetX(ChatGPT_OpenBrowserGadget) >= GadgetX(ChatGPT_HomeGadget) + GadgetWidth(ChatGPT_HomeGadget))
  Assert(GadgetY(ChatGPT_WebView) >= GadgetY(ChatGPT_BackGadget) + GadgetHeight(ChatGPT_BackGadget))
  ChatGPT_ResizeHandler(*Entry, 350, 200)
  Assert(GadgetY(ChatGPT_ProviderGadget) = GadgetY(ChatGPT_BackGadget))
  Assert(GadgetX(ChatGPT_OpenBrowserGadget) + GadgetWidth(ChatGPT_OpenBrowserGadget) <= 350)

  ChatGPT_DestroyFunction(*Entry)
  CloseWindow(Window)
  ChangeCurrentElement(UsedPanelTools(), *Added)
  DeleteElement(UsedPanelTools())
  ToolsPanelMode = OldMode
  ToolsPanelVisible = OldVisible
  ToolsPanelAutoHide = OldAutoHide
  CurrentTool = *OldTool
  ChatGPT_CurrentURL$ = OldURL$
EndProcedureUnit
CompilerEndIf
