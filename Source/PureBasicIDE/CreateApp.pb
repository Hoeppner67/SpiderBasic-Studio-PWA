; --------------------------------------------------------------------------------------------
;  Copyright (c) Fantaisie Software. All rights reserved.
;  Dual licensed under the GPL and Fantaisie Software licenses.
;  See LICENSE and LICENSE-FANTAISIE in the project root for license information.
; --------------------------------------------------------------------------------------------


Global *CurrentAppTarget.CompileTarget, CurrentAppTab, CurrentAppIsProject


Procedure UpdateCreateAppWindow()
  Protected IsDisabled, IsDebugger
  
  IsDisabled = Bool(Not GetGadgetState(#GADGET_WebApp_EnableResourceDirectory))
  DisableGadget(#GADGET_WebApp_ResourceDirectory, IsDisabled)
  DisableGadget(#GADGET_WebApp_SelectResourceDirectory, IsDisabled)
  
  
EndProcedure




Procedure OpenCreateAppWindow(*Target.CompileTarget, IsProject)
  
  If IsWindow(#WINDOW_CreateApp) = 0
    
    ; Reuse the Options_CurrentBasePath$ from CompilerOption to have our path relative to the source or to the project file
    ;
    If *ActiveSource = *ProjectInfo Or *ActiveSource\ProjectFile
      Options_CurrentBasePath$ = GetPathPart(ProjectFile$)
    Else
      If *ActiveSource\Filename$ ; already saved
        Options_CurrentBasePath$ = GetPathPart(*ActiveSource\Filename$)
      Else
        Options_CurrentBasePath$ = "" ; use full paths then
      EndIf
    EndIf
    
    ; Default value if not set
    ;
      
    CreateAppWindowDialog = OpenDialog(?Dialog_CreateApp, WindowID(#WINDOW_Main), @CreateAppWindowPosition)
    If CreateAppWindowDialog
      EnsureWindowOnDesktop(#WINDOW_CreateApp)
      
      *CurrentAppTarget = *Target
      CurrentAppIsProject = IsProject
      
      SetGadgetText(#GADGET_WebApp_Name                   , *Target\WebAppName$)
      SetGadgetText(#GADGET_WebApp_Icon                   , *Target\WebAppIcon$)
      SetGadgetText(#GADGET_WebApp_HtmlFilename           , *Target\HtmlFilename$)
      SetGadgetText(#GADGET_WebApp_JavaScriptFilename     , *Target\JavaScriptFilename$)
      SetGadgetText(#GADGET_WebApp_JavaScriptPath         , *Target\JavaScriptPath$)
      SetGadgetState(#GADGET_WebApp_CopyJavaScriptLibrary , *Target\CopyJavaScriptLibrary)
      SetGadgetText(#GADGET_WebApp_ExportCommandLine      , *Target\ExportCommandLine$)
      SetGadgetText(#GADGET_WebApp_ExportArguments        , *Target\ExportArguments$)
      SetGadgetState(#GADGET_WebApp_EnableResourceDirectory, *Target\EnableResourceDirectory)
      SetGadgetText(#GADGET_WebApp_ResourceDirectory      , *Target\ResourceDirectory$)
      SetGadgetState(#GADGET_WebApp_EnableDebugger        , *Target\WebAppEnableDebugger)
      
      
      
      UpdateCreateAppWindow()
      
      SetGadgetState(#GADGET_App_Panel, CurrentAppTab)
      
      HideWindow(#WINDOW_CreateApp, #False)
    EndIf
    
  Else
    SetWindowForeground(#WINDOW_CreateApp)
  EndIf
  
  
EndProcedure


Procedure AppWindowChanged()
  Protected Changed
  
  If *CurrentAppTarget\WebAppName$            <> GetGadgetText(#GADGET_WebApp_Name) : Changed = #True : EndIf
  If *CurrentAppTarget\WebAppIcon$            <> GetGadgetText(#GADGET_WebApp_Icon) : Changed = #True : EndIf
  If *CurrentAppTarget\HtmlFilename$          <> GetGadgetText(#GADGET_WebApp_HtmlFilename) : Changed = #True : EndIf
  If *CurrentAppTarget\JavaScriptFilename$    <> GetGadgetText(#GADGET_WebApp_JavaScriptFilename) : Changed = #True : EndIf
  If *CurrentAppTarget\JavaScriptPath$        <> GetGadgetText(#GADGET_WebApp_JavaScriptPath) : Changed = #True : EndIf
  If *CurrentAppTarget\CopyJavaScriptLibrary  <> GetGadgetState(#GADGET_WebApp_CopyJavaScriptLibrary) : Changed = #True : EndIf
  If *CurrentAppTarget\ExportCommandLine$     <> GetGadgetText(#GADGET_WebApp_ExportCommandLine) : Changed = #True : EndIf
  If *CurrentAppTarget\ExportArguments$       <> GetGadgetText(#GADGET_WebApp_ExportArguments) : Changed = #True : EndIf
  If *CurrentAppTarget\EnableResourceDirectory<> GetGadgetState(#GADGET_WebApp_EnableResourceDirectory) : Changed = #True : EndIf
  If *CurrentAppTarget\ResourceDirectory$     <> GetGadgetText(#GADGET_WebApp_ResourceDirectory) : Changed = #True : EndIf
  If *CurrentAppTarget\WebAppEnableDebugger   <> GetGadgetState(#GADGET_WebApp_EnableDebugger) : Changed = #True : EndIf
  

  ProcedureReturn Changed
EndProcedure


Procedure RelativeFilenameRequester(Gadget, Title$, Filter$)
  Protected File$
  
  File$ = ResolveRelativePath(Options_CurrentBasePath$, GetGadgetText(Gadget))
  If Trim(File$) = ""
    File$ = Options_CurrentBasePath$
  EndIf
  
  File$ = OpenFileRequester(Title$, File$, Filter$, 0)
  If File$
    SetGadgetText(Gadget, CreateRelativePath(Options_CurrentBasePath$, File$))
  EndIf
EndProcedure



Procedure RelativePathRequester(Gadget, Title$)
  Protected File$
  
  File$ = ResolveRelativePath(Options_CurrentBasePath$, GetGadgetText(Gadget))
  If Trim(File$) = ""
    File$ = Options_CurrentBasePath$
  EndIf
  
  File$ = PathRequester(Title$, File$)
  If File$
    SetGadgetText(Gadget, CreateRelativePath(Options_CurrentBasePath$, File$))
  EndIf
EndProcedure


Procedure UpdateCreateAppSettings()
  
  If AppWindowChanged()
    UpdateSourceStatus(1) ; set the changed flag
  EndIf
  
  *CurrentAppTarget\WebAppName$            = GetGadgetText(#GADGET_WebApp_Name)
  *CurrentAppTarget\WebAppIcon$            = GetGadgetText(#GADGET_WebApp_Icon)
  *CurrentAppTarget\HtmlFilename$          = GetGadgetText(#GADGET_WebApp_HtmlFilename)
  *CurrentAppTarget\JavaScriptFilename$    = GetGadgetText(#GADGET_WebApp_JavaScriptFilename)
  *CurrentAppTarget\JavaScriptPath$        = GetGadgetText(#GADGET_WebApp_JavaScriptPath)
  *CurrentAppTarget\CopyJavaScriptLibrary  = GetGadgetState(#GADGET_WebApp_CopyJavaScriptLibrary)
  *CurrentAppTarget\ExportCommandLine$     = GetGadgetText(#GADGET_WebApp_ExportCommandLine)
  *CurrentAppTarget\ExportArguments$       = GetGadgetText(#GADGET_WebApp_ExportArguments)
  *CurrentAppTarget\EnableResourceDirectory= GetGadgetState(#GADGET_WebApp_EnableResourceDirectory)
  *CurrentAppTarget\ResourceDirectory$     = GetGadgetText(#GADGET_WebApp_ResourceDirectory)
  *CurrentAppTarget\WebAppEnableDebugger   = GetGadgetState(#GADGET_WebApp_EnableDebugger)
  

EndProcedure


Procedure CloseCreateAppWindow()
  
  If CreateAppWindowDialog
    CurrentAppTab = GetGadgetState(#GADGET_App_Panel)
    
    If MemorizeWindow
      CreateAppWindowDialog\Close(@CreateAppWindowPosition)
    Else
      CreateAppWindowDialog\Close()
    EndIf
  EndIf
  
EndProcedure



Procedure LaunchAppBuild(OutputFilename$)
  
  If CurrentAppIsProject
    ProcedureReturn CreateExecutableProject()
  Else
    ProcedureReturn StartInternalBuild(*CurrentAppTarget\FileName$, OutputFilename$)
  EndIf
  
EndProcedure



Procedure CreateAppWindowEvents(EventID)
  Protected GadgetID, Color
  
  If EventID = #PB_Event_Menu     ; Little wrapper to map the shortcut events (identified as menu)
    EventID  = #PB_Event_Gadget   ; to normal gadget events...
    GadgetID = EventMenu()
  Else
    GadgetID = EventGadget()
  EndIf
  
  Select EventID
      
    Case #PB_Event_CloseWindow
      CloseCreateAppWindow()
      
    Case #PB_Event_Gadget
      
      Select GadgetID
          
          ; Web
          ;
        Case #GADGET_WebApp_SelectIcon
          RelativeFilenameRequester(#GADGET_WebApp_Icon, Language("App", "SelectIcon"), "PNG images|*.png")
          
        Case #GADGET_WebApp_SelectHtmlFilename
          RelativeFilenameRequester(#GADGET_WebApp_HtmlFilename, Language("WebApp", "SelectHtmlFile"), "HTML files|*.html")
          
        Case #GADGET_WebApp_SelectResourceDirectory
          RelativePathRequester(#GADGET_WebApp_ResourceDirectory, Language("App", "SelectResourceDirectory"))
          

        Case #GADGET_WebApp_EnableResourceDirectory
          UpdateCreateAppWindow()
          

        Case #GADGET_App_OK
          UpdateCreateAppSettings()
          CloseCreateAppWindow()
          
        Case #GADGET_App_Create
          
          UpdateCreateAppSettings()
          
          Select GetGadgetState(#GADGET_App_Panel)
            Case 0 ; Web App
              
              *CurrentAppTarget\AppFormat = #AppFormatWeb
              
              If *CurrentAppTarget\HtmlFileName$
                
                CloseCreateAppWindow()
                
                If LaunchAppBuild(*CurrentAppTarget\HtmlFilename$)
                  ; *ActiveSource = *InitialActiveSource ; Restore the active source only if the compilation has succeeded
                  
                  Debugger_AddLog_BySource(*ActiveSource, LanguagePattern("Compiler", "ExportSuccess", "%target%", *CurrentAppTarget\HtmlFileName$), Date())
                  
                  If *CurrentAppTarget\ExportCommandLine$
                    If RunProgram(*CurrentAppTarget\ExportCommandLine$, *CurrentAppTarget\ExportArguments$, GetPathPart(*CurrentAppTarget\FileName$))
                      Debugger_AddLog_BySource(*ActiveSource, LanguagePattern("Compiler", "ExportCommandLineSuccess", "%commandline%", *CurrentAppTarget\ExportCommandLine$), Date())
                    Else
                      MessageRequester(#ProductName$, LanguagePattern("Compiler", "ExportCommandLineError", "%commandline%", *CurrentAppTarget\ExportCommandLine$), #FLAG_ERROR)
                    EndIf
                  EndIf
                EndIf
                
              Else
                MessageRequester(#ProductName$, Language("Compiler","ExportHtmlMissingError"), #FLAG_ERROR)
              EndIf
              

          EndSelect
          
          
        Case #GADGET_App_Cancel
          CloseCreateAppWindow()
          
      EndSelect
      
  EndSelect
  
EndProcedure


DataSection
  DialogXml_CreateApp:
  IncludeBinary "dialogs/CreateApp.xml"
  DialogXml_CreateApp_End:
EndDataSection
