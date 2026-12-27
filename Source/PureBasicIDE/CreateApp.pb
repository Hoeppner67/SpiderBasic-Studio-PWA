; --------------------------------------------------------------------------------------------
;  Copyright (c) Fantaisie Software. All rights reserved.
;  Dual licensed under the GPL and Fantaisie Software licenses.
;  See LICENSE and LICENSE-FANTAISIE in the project root for license information.
; --------------------------------------------------------------------------------------------


Global *CurrentAppTarget.CompileTarget, CurrentAppTab, CurrentAppIsProject


Procedure UpdatePWAStartURLFromHtmlFilename()
  Protected StartURL$

  StartURL$ = ReplaceString(Trim(GetGadgetText(#GADGET_WebApp_HtmlFilename)), Chr(92), "/")
  If StartURL$ <> ""
    If Left(StartURL$, 1) <> "/" And Left(StartURL$, 2) <> "./" And Left(StartURL$, 3) <> "../"
      StartURL$ = "./" + StartURL$
    EndIf
  Else
    StartURL$ = "./"
  EndIf

  SetGadgetText(#GADGET_PWA_StartURL, StartURL$)
EndProcedure


Procedure UpdateCreateAppWindow()
  Protected IsDisabled, IsDebugger
  
  IsDisabled = Bool(Not GetGadgetState(#GADGET_WebApp_EnableResourceDirectory))
  DisableGadget(#GADGET_WebApp_ResourceDirectory, IsDisabled)
  DisableGadget(#GADGET_WebApp_SelectResourceDirectory, IsDisabled)

  IsDisabled = Bool(Not GetGadgetState(#GADGET_PWA_Enabled))
  DisableGadget(#GADGET_PWA_ShortName, IsDisabled)
  DisableGadget(#GADGET_PWA_ManifestFilename, IsDisabled)
  DisableGadget(#GADGET_PWA_StartURL, #True) ; Derived from the Web tab HTML filename
  DisableGadget(#GADGET_PWA_DisplayMode, IsDisabled)
  DisableGadget(#GADGET_PWA_ThemeColor, IsDisabled)
  DisableGadget(#GADGET_PWA_BackgroundColor, IsDisabled)
  DisableGadget(#GADGET_PWA_Icon192, IsDisabled)
  DisableGadget(#GADGET_PWA_SelectIcon192, IsDisabled)
  DisableGadget(#GADGET_PWA_Icon512, IsDisabled)
  DisableGadget(#GADGET_PWA_SelectIcon512, IsDisabled)
  
  
EndProcedure




Procedure OpenCreateAppWindow(*Target.CompileTarget, IsProject)
  Protected DefaultsChanged
  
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
      
      ; Apply sensible defaults for new or older source files without PWA settings.
      ; PWA remains disabled until the user explicitly enables it.
      If *CurrentAppTarget\PWAManifestFilename$ = ""
        *CurrentAppTarget\PWAManifestFilename$ = "manifest.webmanifest"
        DefaultsChanged = #True
        If *CurrentAppTarget\PWAStartURL$ = "" And *CurrentAppTarget\PWAShortName$ = ""
          *CurrentAppTarget\PWADisplayMode = 1
          DefaultsChanged = #True
        EndIf
      EndIf
      If *CurrentAppTarget\PWAStartURL$ = ""
        *CurrentAppTarget\PWAStartURL$ = "./"
        DefaultsChanged = #True
      EndIf
      If *CurrentAppTarget\PWADisplayMode < 0 Or *CurrentAppTarget\PWADisplayMode > 3
        *CurrentAppTarget\PWADisplayMode = 1
        DefaultsChanged = #True
      EndIf
      If *CurrentAppTarget\PWAThemeColor$ = ""
        *CurrentAppTarget\PWAThemeColor$ = "#ffffff"
        DefaultsChanged = #True
      EndIf
      If *CurrentAppTarget\PWABackgroundColor$ = ""
        *CurrentAppTarget\PWABackgroundColor$ = "#ffffff"
        DefaultsChanged = #True
      EndIf
      
      ; Defaults are written directly to the target above. Mark the source as
      ; modified so SaveProjectSettings() persists them even when the user
      ; accepts the dialog without changing any gadget.
      If DefaultsChanged And IsProject = #False And *ActiveSource <> *ProjectInfo
        UpdateSourceStatus(1)
      EndIf
      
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
      SetGadgetState(#GADGET_PWA_Enabled                  , *Target\PWAEnabled)
      SetGadgetText(#GADGET_PWA_ShortName                   , *Target\PWAShortName$)
      SetGadgetText(#GADGET_PWA_ManifestFilename            , *Target\PWAManifestFilename$)
      UpdatePWAStartURLFromHtmlFilename()
      SetGadgetText(#GADGET_PWA_DisplayMode                 , Str(*Target\PWADisplayMode))
      SetGadgetText(#GADGET_PWA_ThemeColor                  , *Target\PWAThemeColor$)
      SetGadgetText(#GADGET_PWA_BackgroundColor             , *Target\PWABackgroundColor$)
      SetGadgetText(#GADGET_PWA_Icon192                      , *Target\PWAIcon192$)
      SetGadgetText(#GADGET_PWA_Icon512                      , *Target\PWAIcon512$)
      
      
      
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
  If *CurrentAppTarget\PWAEnabled             <> GetGadgetState(#GADGET_PWA_Enabled) : Changed = #True : EndIf
  If *CurrentAppTarget\PWAShortName$          <> GetGadgetText(#GADGET_PWA_ShortName) : Changed = #True : EndIf
  If *CurrentAppTarget\PWAManifestFilename$   <> GetGadgetText(#GADGET_PWA_ManifestFilename) : Changed = #True : EndIf
  If *CurrentAppTarget\PWAStartURL$           <> GetGadgetText(#GADGET_PWA_StartURL) : Changed = #True : EndIf
  If *CurrentAppTarget\PWADisplayMode         <> Val(GetGadgetText(#GADGET_PWA_DisplayMode)) : Changed = #True : EndIf
  If *CurrentAppTarget\PWAThemeColor$         <> GetGadgetText(#GADGET_PWA_ThemeColor) : Changed = #True : EndIf
  If *CurrentAppTarget\PWABackgroundColor$    <> GetGadgetText(#GADGET_PWA_BackgroundColor) : Changed = #True : EndIf
  If *CurrentAppTarget\PWAIcon192$            <> GetGadgetText(#GADGET_PWA_Icon192) : Changed = #True : EndIf
  If *CurrentAppTarget\PWAIcon512$            <> GetGadgetText(#GADGET_PWA_Icon512) : Changed = #True : EndIf
  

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
  *CurrentAppTarget\PWAEnabled             = GetGadgetState(#GADGET_PWA_Enabled)
  *CurrentAppTarget\PWAShortName$          = GetGadgetText(#GADGET_PWA_ShortName)
  *CurrentAppTarget\PWAManifestFilename$   = GetGadgetText(#GADGET_PWA_ManifestFilename)
  UpdatePWAStartURLFromHtmlFilename()
  *CurrentAppTarget\PWAStartURL$           = GetGadgetText(#GADGET_PWA_StartURL)
  *CurrentAppTarget\PWADisplayMode         = Val(GetGadgetText(#GADGET_PWA_DisplayMode))
  *CurrentAppTarget\PWAThemeColor$         = GetGadgetText(#GADGET_PWA_ThemeColor)
  *CurrentAppTarget\PWABackgroundColor$    = GetGadgetText(#GADGET_PWA_BackgroundColor)
  *CurrentAppTarget\PWAIcon192$            = GetGadgetText(#GADGET_PWA_Icon192)
  *CurrentAppTarget\PWAIcon512$            = GetGadgetText(#GADGET_PWA_Icon512)
  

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



Procedure.s PWAJsonString(Value$)
  Value$ = ReplaceString(Value$, Chr(92), Chr(92) + Chr(92))
  Value$ = ReplaceString(Value$, Chr(34), Chr(92) + Chr(34))
  Value$ = ReplaceString(Value$, #CR$, Chr(92) + "r")
  Value$ = ReplaceString(Value$, #LF$, Chr(92) + "n")
  ProcedureReturn Chr(34) + Value$ + Chr(34)
EndProcedure


; Replace existing manifest links while preserving a recoverable HTML backup.
Procedure UpdatePWAHtmlManifestLink(HtmlFilename$, ManifestHref$)
  Protected InputFile, OutputFile, Html$, LowerHtml$, LinkStart, LinkEnd, HeadEnd, Position, Tag$, TempFilename$, BackupFilename$
  
  InputFile = ReadFile(#PB_Any, HtmlFilename$)
  If InputFile = 0
    ProcedureReturn #False
  EndIf
  Html$ = ReadString(InputFile, #PB_UTF8 | #PB_File_IgnoreEOL)
  CloseFile(InputFile)
  
  LowerHtml$ = LCase(Html$)
  Position = 1
  Repeat
    LinkStart = FindString(LowerHtml$, "<link", Position)
    If LinkStart = 0
      Break
    EndIf
    LinkEnd = FindString(LowerHtml$, ">", LinkStart)
    If LinkEnd = 0
      Break
    EndIf
    Tag$ = Mid(LowerHtml$, LinkStart, LinkEnd - LinkStart + 1)
    If FindString(Tag$, "rel") And FindString(Tag$, "manifest")
      Html$ = Left(Html$, LinkStart - 1) + Mid(Html$, LinkEnd + 1)
      LowerHtml$ = LCase(Html$)
      Position = LinkStart
    Else
      Position = LinkEnd + 1
    EndIf
  ForEver
  
  HeadEnd = FindString(LCase(Html$), "</head>")
  If HeadEnd = 0
    ProcedureReturn #False
  EndIf
  
  Html$ = Left(Html$, HeadEnd - 1) + "  <link rel=" + Chr(34) + "manifest" + Chr(34) + " href=" + Chr(34) + ManifestHref$ + Chr(34) + ">" + #CRLF$ + Mid(Html$, HeadEnd)
  
  TempFilename$ = HtmlFilename$ + ".pwa.tmp"
  BackupFilename$ = HtmlFilename$ + ".pwa.bak"
  If FileSize(BackupFilename$) >= 0
    ProcedureReturn #False
  EndIf
  
  OutputFile = CreateFile(#PB_Any, TempFilename$)
  If OutputFile = 0
    ProcedureReturn #False
  EndIf
  WriteString(OutputFile, Html$, #PB_UTF8)
  CloseFile(OutputFile)
  
  If FileSize(TempFilename$) < 0
    DeleteFile(TempFilename$)
    ProcedureReturn #False
  EndIf
  
  ; Keep the original file recoverable until the replacement is in place.
  If RenameFile(HtmlFilename$, BackupFilename$) = 0
    DeleteFile(TempFilename$)
    ProcedureReturn #False
  EndIf
  
  If RenameFile(TempFilename$, HtmlFilename$) = 0
    RenameFile(BackupFilename$, HtmlFilename$)
    DeleteFile(TempFilename$)
    ProcedureReturn #False
  EndIf
  
  DeleteFile(BackupFilename$)
  ProcedureReturn #True
EndProcedure


Procedure UpdatePWAHtmlServiceWorkerRegistration(HtmlFilename$)
  Protected InputFile, OutputFile, Html$, LowerHtml$, BodyEnd, TempFilename$, BackupFilename$
  Protected Registration$, BlockStart, BlockEnd
  
  InputFile = ReadFile(#PB_Any, HtmlFilename$)
  If InputFile = 0
    ProcedureReturn #False
  EndIf
  Html$ = ReadString(InputFile, #PB_UTF8 | #PB_File_IgnoreEOL)
  CloseFile(InputFile)
  
  LowerHtml$ = LCase(Html$)
  Registration$ = "<!-- SB-PWA-SW-START -->" + #CRLF$ +
                  "<script>" + #CRLF$ +
                  "if ('serviceWorker' in navigator) {" + #CRLF$ +
                  "  window.addEventListener('load', function() {" + #CRLF$ +
                  "    navigator.serviceWorker.register('./service-worker.js').catch(function(error) {" + #CRLF$ +
                  "      console.error('PWA service worker registration failed:', error);" + #CRLF$ +
                  "    });" + #CRLF$ +
                  "  });" + #CRLF$ +
                  "}" + #CRLF$ +
                  "</script>" + #CRLF$ +
                  "<!-- SB-PWA-SW-END -->" + #CRLF$
  
  ; Remove a previous registration block generated by this IDE.
  BlockStart = FindString(LowerHtml$, "<!-- sb-pwa-sw-start -->")
  If BlockStart
    BlockEnd = FindString(LowerHtml$, "<!-- sb-pwa-sw-end -->", BlockStart)
    If BlockEnd = 0
      ProcedureReturn #False
    EndIf
    BlockEnd = FindString(Html$, ">", BlockEnd) + 1
    If BlockEnd < 2
      ProcedureReturn #False
    EndIf
    Html$ = Left(Html$, BlockStart - 1) + Mid(Html$, BlockEnd + 1)
    LowerHtml$ = LCase(Html$)
  EndIf
  
  BodyEnd = FindString(LowerHtml$, "</body>")
  If BodyEnd = 0
    ProcedureReturn #False
  EndIf
  Html$ = Left(Html$, BodyEnd - 1) + Registration$ + Mid(Html$, BodyEnd)
  
  TempFilename$ = HtmlFilename$ + ".pwa.tmp"
  BackupFilename$ = HtmlFilename$ + ".pwa.bak"
  If FileSize(BackupFilename$) >= 0
    ProcedureReturn #False
  EndIf
  OutputFile = CreateFile(#PB_Any, TempFilename$)
  If OutputFile = 0
    ProcedureReturn #False
  EndIf
  WriteString(OutputFile, Html$, #PB_UTF8)
  CloseFile(OutputFile)
  If FileSize(TempFilename$) < 0
    DeleteFile(TempFilename$)
    ProcedureReturn #False
  EndIf
  If RenameFile(HtmlFilename$, BackupFilename$) = 0
    DeleteFile(TempFilename$)
    ProcedureReturn #False
  EndIf
  If RenameFile(TempFilename$, HtmlFilename$) = 0
    RenameFile(BackupFilename$, HtmlFilename$)
    DeleteFile(TempFilename$)
    ProcedureReturn #False
  EndIf
  DeleteFile(BackupFilename$)
  ProcedureReturn #True
EndProcedure


Procedure CreatePWAServiceWorker(OutputDirectory$, CacheName$)
  Protected Worker$, WorkerFile, WorkerPath$
  
  WorkerPath$ = OutputDirectory$ + "service-worker.js"
  ; Scope-specific prefix prevents this PWA from touching caches owned by
  ; another application on the same origin. The build token makes each
  ; generated worker use a fresh cache version.
  Worker$ = "const CACHE_PREFIX = 'sb-pwa-' + encodeURIComponent(self.registration.scope) + '-';" + #CRLF$
  Worker$ + "const CACHE_NAME = CACHE_PREFIX + " + PWAJsonString(CacheName$) + ";" + #CRLF$
  Worker$ + "self.addEventListener('install', event => {" + #CRLF$
  Worker$ + "  self.skipWaiting();" + #CRLF$
  Worker$ + "});" + #CRLF$
  Worker$ + "self.addEventListener('activate', event => {" + #CRLF$
  Worker$ + "  event.waitUntil((async () => {" + #CRLF$
  Worker$ + "    await self.clients.claim();" + #CRLF$
  Worker$ + "    const keys = await caches.keys();" + #CRLF$
  Worker$ + "    await Promise.all(keys.filter(name => name.startsWith(CACHE_PREFIX) && name !== CACHE_NAME).map(name => caches.delete(name)));" + #CRLF$
  Worker$ + "  })());" + #CRLF$
  Worker$ + "});" + #CRLF$
  Worker$ + "self.addEventListener('fetch', event => {" + #CRLF$
  Worker$ + "  const request = event.request;" + #CRLF$
  Worker$ + "  if (request.method !== 'GET' || new URL(request.url).origin !== self.location.origin) return;" + #CRLF$
  Worker$ + "  event.respondWith((async () => {" + #CRLF$
  Worker$ + "    const cache = await caches.open(CACHE_NAME);" + #CRLF$
  Worker$ + "    try {" + #CRLF$
  Worker$ + "      const response = await fetch(request);" + #CRLF$
  Worker$ + "      if (response && response.ok) {" + #CRLF$
  Worker$ + "        await cache.put(request, response.clone());" + #CRLF$
  Worker$ + "        if (request.mode === 'navigate') {" + #CRLF$
  Worker$ + "          await cache.put(new URL('./', self.registration.scope), response.clone());" + #CRLF$
  Worker$ + "        }" + #CRLF$
  Worker$ + "      }" + #CRLF$
  Worker$ + "      return response;" + #CRLF$
  Worker$ + "    } catch (error) {" + #CRLF$
  Worker$ + "      const cached = await cache.match(request);" + #CRLF$
  Worker$ + "      if (cached) return cached;" + #CRLF$
  Worker$ + "      if (request.mode === 'navigate') {" + #CRLF$
  Worker$ + "        const fallback = await cache.match(new URL('./', self.registration.scope));" + #CRLF$
  Worker$ + "        if (fallback) return fallback;" + #CRLF$
  Worker$ + "      }" + #CRLF$
  Worker$ + "      throw error;" + #CRLF$
  Worker$ + "    }" + #CRLF$
  Worker$ + "  })());" + #CRLF$
  Worker$ + "});" + #CRLF$
  
  WorkerFile = CreateFile(#PB_Any, WorkerPath$)
  If WorkerFile = 0
    ProcedureReturn #False
  EndIf
  WriteString(WorkerFile, Worker$, #PB_UTF8)
  CloseFile(WorkerFile)
  ProcedureReturn #True
EndProcedure


Procedure CreatePWAFiles()
  Protected OutputHtml$, OutputDirectory$, ManifestName$, ManifestPath$
  Protected IconDirectory$, Icon192Source$, Icon512Source$, Icon192Target$, Icon512Target$
  Protected ShortName$, StartURL$, DisplayMode$, Manifest$, ManifestHref$, CacheName$, File
  
  OutputHtml$ = ResolveRelativePath(Options_CurrentBasePath$, *CurrentAppTarget\HtmlFilename$)
  OutputDirectory$ = GetPathPart(OutputHtml$)
  
  ManifestName$ = Trim(*CurrentAppTarget\PWAManifestFilename$)
  If ManifestName$ = ""
    ManifestName$ = "manifest.webmanifest"
  EndIf
  ; Normalize user-entered separators before filesystem path operations.
  ManifestName$ = ReplaceString(ManifestName$, "/", #PS$)
  ManifestName$ = ReplaceString(ManifestName$, Chr(92), #PS$)
  ManifestPath$ = OutputDirectory$ + ManifestName$
  ManifestHref$ = ReplaceString(ManifestName$, #PS$, "/")
  If GetPathPart(ManifestPath$) <> "" And FileSize(GetPathPart(ManifestPath$)) <> -2
    If CreateDirectory(GetPathPart(ManifestPath$)) = 0 And FileSize(GetPathPart(ManifestPath$)) <> -2
      MessageRequester(#ProductName$, "The PWA manifest directory could not be created:" + #CRLF$ + GetPathPart(ManifestPath$), #FLAG_Error)
      ProcedureReturn #False
    EndIf
  EndIf
  
  ShortName$ = *CurrentAppTarget\PWAShortName$
  If Trim(ShortName$) = ""
    ShortName$ = *CurrentAppTarget\WebAppName$
  EndIf
  StartURL$ = *CurrentAppTarget\PWAStartURL$
  If Trim(StartURL$) = ""
    StartURL$ = "./"
  EndIf
  
  Select *CurrentAppTarget\PWADisplayMode
    Case 0 : DisplayMode$ = "browser"
    Case 1 : DisplayMode$ = "standalone"
    Case 2 : DisplayMode$ = "minimal-ui"
    Case 3 : DisplayMode$ = "fullscreen"
    Default : DisplayMode$ = "standalone"
  EndSelect
  
  Manifest$ = "{" + #CRLF$
  Manifest$ + "  " + PWAJsonString("name") + ": " + PWAJsonString(*CurrentAppTarget\WebAppName$) + "," + #CRLF$
  Manifest$ + "  " + PWAJsonString("short_name") + ": " + PWAJsonString(ShortName$) + "," + #CRLF$
  Manifest$ + "  " + PWAJsonString("start_url") + ": " + PWAJsonString(StartURL$) + "," + #CRLF$
  Manifest$ + "  " + PWAJsonString("display") + ": " + PWAJsonString(DisplayMode$)
  If Trim(*CurrentAppTarget\PWAThemeColor$) <> ""
    Manifest$ + "," + #CRLF$ + "  " + PWAJsonString("theme_color") + ": " + PWAJsonString(*CurrentAppTarget\PWAThemeColor$)
  EndIf
  If Trim(*CurrentAppTarget\PWABackgroundColor$) <> ""
    Manifest$ + "," + #CRLF$ + "  " + PWAJsonString("background_color") + ": " + PWAJsonString(*CurrentAppTarget\PWABackgroundColor$)
  EndIf
  
  ; Icons are stored beside the manifest because manifest icon URLs are
  ; resolved relative to the manifest file, not relative to the HTML file.
  IconDirectory$ = GetPathPart(ManifestPath$) + "icons" + #PS$
  If FileSize(IconDirectory$) <> -2
    If CreateDirectory(IconDirectory$) = 0 And FileSize(IconDirectory$) <> -2
      MessageRequester(#ProductName$, "The PWA icon directory could not be created:" + #CRLF$ + IconDirectory$, #FLAG_Error)
      ProcedureReturn #False
    EndIf
  EndIf
  Icon192Source$ = ResolveRelativePath(Options_CurrentBasePath$, *CurrentAppTarget\PWAIcon192$)
  Icon512Source$ = ResolveRelativePath(Options_CurrentBasePath$, *CurrentAppTarget\PWAIcon512$)
  Icon192Target$ = IconDirectory$ + "icon-192.png"
  Icon512Target$ = IconDirectory$ + "icon-512.png"
  
  If *CurrentAppTarget\PWAIcon192$ <> "" And FileSize(Icon192Source$) >= 0 And CopyFile(Icon192Source$, Icon192Target$)
    Manifest$ + "," + #CRLF$ + "  " + PWAJsonString("icons") + ": [" + #CRLF$
    Manifest$ + "    {" + PWAJsonString("src") + ": " + PWAJsonString("icons/icon-192.png") + ", " + PWAJsonString("sizes") + ": " + PWAJsonString("192x192") + ", " + PWAJsonString("type") + ": " + PWAJsonString("image/png") + "}"
    If *CurrentAppTarget\PWAIcon512$ <> "" And FileSize(Icon512Source$) >= 0 And CopyFile(Icon512Source$, Icon512Target$)
      Manifest$ + "," + #CRLF$ + "    {" + PWAJsonString("src") + ": " + PWAJsonString("icons/icon-512.png") + ", " + PWAJsonString("sizes") + ": " + PWAJsonString("512x512") + ", " + PWAJsonString("type") + ": " + PWAJsonString("image/png") + "}"
    EndIf
    Manifest$ + #CRLF$ + "  ]"
  ElseIf *CurrentAppTarget\PWAIcon512$ <> "" And FileSize(Icon512Source$) >= 0 And CopyFile(Icon512Source$, Icon512Target$)
    Manifest$ + "," + #CRLF$ + "  " + PWAJsonString("icons") + ": [" + #CRLF$
    Manifest$ + "    {" + PWAJsonString("src") + ": " + PWAJsonString("icons/icon-512.png") + ", " + PWAJsonString("sizes") + ": " + PWAJsonString("512x512") + ", " + PWAJsonString("type") + ": " + PWAJsonString("image/png") + "}" + #CRLF$ + "  ]"
  EndIf
  
  Manifest$ + #CRLF$ + "}" + #CRLF$
  File = CreateFile(#PB_Any, ManifestPath$)
  If File
    WriteString(File, Manifest$, #PB_UTF8)
    CloseFile(File)
    If UpdatePWAHtmlManifestLink(OutputHtml$, ManifestHref$) = #False
      MessageRequester(#ProductName$, "The PWA manifest link could not be added to the HTML file:" + #CRLF$ + OutputHtml$, #FLAG_Error)
      ProcedureReturn #False
    EndIf
    ; A fresh token on every generation triggers controlled cache replacement
    ; when the new service worker activates.
    CacheName$ = "v" + Str(Date()) + "-" + Str(ElapsedMilliseconds())
    If CreatePWAServiceWorker(OutputDirectory$, CacheName$) = #False
      MessageRequester(#ProductName$, "The PWA service worker could not be created:" + #CRLF$ + OutputDirectory$ + "service-worker.js", #FLAG_Error)
      ProcedureReturn #False
    EndIf
    If UpdatePWAHtmlServiceWorkerRegistration(OutputHtml$) = #False
      MessageRequester(#ProductName$, "The PWA service worker registration could not be added to the HTML file:" + #CRLF$ + OutputHtml$, #FLAG_Error)
      ProcedureReturn #False
    EndIf
    ProcedureReturn #True
  EndIf
  MessageRequester(#ProductName$, "The PWA manifest could not be created:" + #CRLF$ + ManifestPath$, #FLAG_Error)
  ProcedureReturn #False
EndProcedure


Procedure LaunchAppBuild(OutputFilename$)
  
  If CurrentAppIsProject
    ProcedureReturn CreateExecutableProject()
  Else
    ProcedureReturn StartInternalBuild(*CurrentAppTarget\FileName$, OutputFilename$)
  EndIf
  
EndProcedure



Procedure CreateAppWindowEvents(EventID)
  Protected GadgetID, Color, IsPWA
  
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
          UpdatePWAStartURLFromHtmlFilename()
          
        Case #GADGET_WebApp_SelectResourceDirectory
          RelativePathRequester(#GADGET_WebApp_ResourceDirectory, Language("App", "SelectResourceDirectory"))
          

        Case #GADGET_WebApp_HtmlFilename
          UpdatePWAStartURLFromHtmlFilename()

        Case #GADGET_WebApp_EnableResourceDirectory
          UpdateCreateAppWindow()

        Case #GADGET_PWA_Enabled
          UpdateCreateAppWindow()

        Case #GADGET_PWA_SelectIcon192
          RelativeFilenameRequester(#GADGET_PWA_Icon192, "Select PWA icon 192 x 192", "PNG images|*.png")

        Case #GADGET_PWA_SelectIcon512
          RelativeFilenameRequester(#GADGET_PWA_Icon512, "Select PWA icon 512 x 512", "PNG images|*.png")
          

        Case #GADGET_App_OK
          UpdateCreateAppSettings()
          CloseCreateAppWindow()
          
        Case #GADGET_App_Create
          
          UpdateCreateAppSettings()
          
          Select GetGadgetState(#GADGET_App_Panel)
            Case 0, 1 ; Web App or PWA (PWA uses the existing WebApp build as its base)
              
              If GetGadgetState(#GADGET_App_Panel) = 1 And *CurrentAppTarget\PWAEnabled = #False
                MessageRequester(#ProductName$, "Please enable PWA before creating a PWA.", #FLAG_Info)
                ProcedureReturn
              EndIf
              
              *CurrentAppTarget\AppFormat = #AppFormatWeb
              
              If *CurrentAppTarget\HtmlFileName$
                
                ; Capture the selected tab before closing the dialog. The gadget
                ; state is no longer available after CloseCreateAppWindow().
                IsPWA = Bool(GetGadgetState(#GADGET_App_Panel) = 1)
                CloseCreateAppWindow()
                
                If LaunchAppBuild(*CurrentAppTarget\HtmlFilename$)
                  If IsPWA
                    If CreatePWAFiles() = #False
                      ProcedureReturn
                    EndIf
                  EndIf
                  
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
