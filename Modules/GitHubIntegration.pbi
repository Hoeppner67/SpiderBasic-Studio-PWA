; --------------------------------------------------------------------------------------------
; GitHub integration for the SpiderBasic Windows IDE.
; The IDE remains the owner of the local working copy. Git for Windows is invoked directly.
; Repository settings are stored in the .sbp project file; credentials remain with Git Credential Manager.
; --------------------------------------------------------------------------------------------

CompilerIf #SpiderBasic

Global GitHub_GitExe$
Global GitHub_GitVersion$
Global GitHub_ProjectFile$
Global GitHub_ProjectDir$
Global GitHub_RepoRoot$
Global GitHub_RepoRelative$
Global GitHub_Remote$
Global GitHub_Branch$ = "main"
Global GitHub_Initialized
Global GitHub_ManagerWindow
Global GitHub_RootGadget
Global GitHub_RemoteGadget
Global GitHub_BranchGadget
Global GitHub_StatusGadget
Global GitHub_BrowseButton
Global GitHub_SaveButton
Global GitHub_FetchButton
Global GitHub_PullButton
Global GitHub_PushButton
Global GitHub_CloseButton
Global GitHub_ManagerImage
Global GitHub_SyncImage

Declare GitHub_UpdateToolbarState()
Declare ToolBarEx_UpdateGitHubState()

Procedure.s GitHub_Quote(Value$)
  Value$ = ReplaceString(Value$, Chr(34), Chr(92) + Chr(34))
  ProcedureReturn Chr(34) + Value$ + Chr(34)
EndProcedure

Procedure.i GitHub_RunProcess(Executable$, Parameters$, Directory$, *Output.String)
  Protected Program, Result, Line$
  *Output\s = ""

  CompilerIf #CompileWindows
    Program = RunProgram(Executable$, Parameters$, Directory$,
                         #PB_Program_Open | #PB_Program_Read | #PB_Program_Error | #PB_Program_Hide)
    If Program = 0
      ProcedureReturn -1001
    EndIf

    While ProgramRunning(Program)
      While AvailableProgramOutput(Program)
        Line$ = ReadProgramString(Program)
        If Line$ <> ""
          *Output\s + Line$ + #NewLine
        EndIf
      Wend
      Line$ = ReadProgramError(Program)
      If Line$ <> ""
        *Output\s + Line$ + #NewLine
      EndIf
      Delay(10)
    Wend

    While AvailableProgramOutput(Program)
      Line$ = ReadProgramString(Program)
      If Line$ <> ""
        *Output\s + Line$ + #NewLine
      EndIf
    Wend
    Repeat
      Line$ = ReadProgramError(Program)
      If Line$ <> ""
        *Output\s + Line$ + #NewLine
      EndIf
    Until Line$ = ""

    Result = ProgramExitCode(Program)
    CloseProgram(Program)
    ProcedureReturn Result
  CompilerElse
    ProcedureReturn -1002
  CompilerEndIf
EndProcedure

Procedure GitHub_FindGit()
  Protected Candidate$, Output.String, Result

  GitHub_GitExe$ = ""

  CompilerIf #CompileWindows
    Candidate$ = GetEnvironmentVariable("ProgramFiles") + "\Git\cmd\git.exe"
    If FileSize(Candidate$) >= 0
      GitHub_GitExe$ = Candidate$
    EndIf

    If GitHub_GitExe$ = ""
      Candidate$ = GetEnvironmentVariable("ProgramFiles") + "\Git\bin\git.exe"
      If FileSize(Candidate$) >= 0
        GitHub_GitExe$ = Candidate$
      EndIf
    EndIf

    If GitHub_GitExe$ = ""
      Candidate$ = GetEnvironmentVariable("ProgramFiles(x86)") + "\Git\cmd\git.exe"
      If FileSize(Candidate$) >= 0
        GitHub_GitExe$ = Candidate$
      EndIf
    EndIf

    If GitHub_GitExe$ = ""
      Candidate$ = GetEnvironmentVariable("LOCALAPPDATA") + "\Programs\Git\cmd\git.exe"
      If FileSize(Candidate$) >= 0
        GitHub_GitExe$ = Candidate$
      EndIf
    EndIf

    If GitHub_GitExe$ = ""
      Result = GitHub_RunProcess("where.exe", "git.exe", GetCurrentDirectory(), @Output)
      If Result = 0 And Trim(Output\s) <> ""
        GitHub_GitExe$ = Trim(StringField(Output\s, 1, #NewLine))
      EndIf
    EndIf
  CompilerEndIf
EndProcedure

Procedure GitHub_Initialize()
  Protected Output.String

  If GitHub_Initialized And GitHub_GitExe$ <> ""
    ProcedureReturn
  EndIf

  GitHub_Initialized = #True
  GitHub_FindGit()

  If GitHub_GitExe$ <> ""
    If GitHub_RunProcess(GitHub_GitExe$, "--version", GetCurrentDirectory(), @Output) = 0
      GitHub_GitVersion$ = Trim(Output\s)
    Else
      GitHub_GitExe$ = ""
      GitHub_GitVersion$ = ""
    EndIf
  EndIf
EndProcedure

Procedure.i GitHub_IsSupported()
  CompilerIf #CompileWindows
    ProcedureReturn #True
  CompilerElse
    ProcedureReturn #False
  CompilerEndIf
EndProcedure

Procedure.i GitHub_RequireGit()
  If GitHub_IsSupported() = #False
    ProcedureReturn #False
  EndIf

  GitHub_Initialize()
  If GitHub_GitExe$ = ""
    If MessageRequester("GitHub-Integration",
                        "Git für Windows wurde nicht gefunden." + #NewLine + #NewLine +
                        "Bitte installiere Git for Windows:" + #NewLine +
                        "https://git-scm.com/download/win" + #NewLine + #NewLine +
                        "Soll die Downloadseite jetzt geöffnet werden?",
                        #PB_MessageRequester_YesNo | #FLAG_Info) = #PB_MessageRequester_Yes
      CompilerIf #CompileWindows
        RunProgram("cmd.exe", "/c start " + Chr(34) + Chr(34) + " " +
                   Chr(34) + "https://git-scm.com/download/win" + Chr(34), "", #PB_Program_Hide)
      CompilerEndIf
    EndIf
    ProcedureReturn #False
  EndIf

  ProcedureReturn #True
EndProcedure

Procedure.i GitHub_RunGit(Parameters$, Directory$, *Output.String)
  If GitHub_GitExe$ = ""
    *Output\s = "Git for Windows ist nicht verfügbar."
    ProcedureReturn -1000
  EndIf
  ProcedureReturn GitHub_RunProcess(GitHub_GitExe$, Parameters$, Directory$, *Output)
EndProcedure

Procedure.s GitHub_CurrentBranch()
  Protected Output.String
  If GitHub_RunGit("branch --show-current", GitHub_RepoRoot$, @Output) = 0
    ProcedureReturn Trim(Output\s)
  EndIf
  ProcedureReturn ""
EndProcedure

Procedure.i GitHub_WorktreeClean(*Details.String)
  Protected Result
  Result = GitHub_RunGit("status --porcelain", GitHub_RepoRoot$, *Details)
  If Result <> 0
    ProcedureReturn #False
  EndIf
  ProcedureReturn Bool(Trim(*Details\s) = "")
EndProcedure

Procedure GitHub_ShowActionError(Title$, Action$, Output$)
  If Trim(Output$) = ""
    Output$ = "Git konnte den Vorgang nicht erfolgreich ausführen."
  EndIf
  MessageRequester(Title$, Action$ + " fehlgeschlagen:" + #NewLine + #NewLine + Trim(Output$), #FLAG_Error)
EndProcedure

Procedure GitHub_ManagerStatus(Message$, IsError = #False)
  If GitHub_StatusGadget And IsGadget(GitHub_StatusGadget)
    SetGadgetText(GitHub_StatusGadget, Message$)
    If IsError
      SetGadgetColor(GitHub_StatusGadget, #PB_Gadget_FrontColor, RGB(190, 35, 35))
    Else
      SetGadgetColor(GitHub_StatusGadget, #PB_Gadget_FrontColor, RGB(35, 125, 55))
    EndIf
  EndIf
EndProcedure

Procedure.i GitHub_CheckRepository()
  Protected Output.String, Result

  If GitHub_RepoRoot$ = "" Or FileSize(GitHub_RepoRoot$) <> -2
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("rev-parse --show-toplevel", GitHub_RepoRoot$, @Output)
  If Result <> 0 Or Trim(Output\s) = ""
    ProcedureReturn #False
  EndIf

  GitHub_RepoRoot$ = Trim(Output\s)
  ProcedureReturn #True
EndProcedure

Procedure GitHub_ProjectLoad(*Main, Filename$)
  Protected *Section, *Repository, Output.String, Result, HasSavedBranch

  GitHub_ProjectFile$ = Filename$
  GitHub_ProjectDir$ = GetPathPart(Filename$)
  GitHub_RepoRoot$ = GitHub_ProjectDir$
  GitHub_RepoRelative$ = ""
  GitHub_Remote$ = ""
  GitHub_Branch$ = "main"

  *Section = GetSection(*Main, "github")
  If *Section
    *Repository = XMLNodeFromPath(*Section, "repository")
    If *Repository
      GitHub_Remote$ = GetXMLAttribute(*Repository, "remote")
      GitHub_Branch$ = GetXMLAttribute(*Repository, "branch")
      If GitHub_Branch$ <> ""
        HasSavedBranch = #True
      EndIf
      GitHub_RepoRelative$ = GetXMLAttribute(*Repository, "localroot")
      If GitHub_Branch$ = ""
        GitHub_Branch$ = "main"
      EndIf
    EndIf
  EndIf

  If GitHub_RepoRelative$ <> ""
    If Mid(GitHub_RepoRelative$, 2, 1) = ":" Or Left(GitHub_RepoRelative$, 2) = "\\" Or Left(GitHub_RepoRelative$, 1) = "/"
      GitHub_RepoRoot$ = GitHub_RepoRelative$
    Else
      GitHub_RepoRoot$ = GitHub_ProjectDir$ + GitHub_RepoRelative$
    EndIf
  EndIf

  GitHub_Initialize()
  If GitHub_GitExe$ <> "" And FileSize(GitHub_RepoRoot$) = -2
    Result = GitHub_RunGit("rev-parse --show-toplevel", GitHub_RepoRoot$, @Output)
    If Result = 0 And Trim(Output\s) <> ""
      GitHub_RepoRoot$ = Trim(Output\s)
      GitHub_RepoRelative$ = CreateRelativePath(GitHub_ProjectDir$, GitHub_RepoRoot$)

      If GitHub_Remote$ = ""
        If GitHub_RunGit("remote get-url origin", GitHub_RepoRoot$, @Output) = 0
          GitHub_Remote$ = Trim(Output\s)
        EndIf
      EndIf

      If HasSavedBranch = #False
        If GitHub_CurrentBranch() <> ""
          GitHub_Branch$ = GitHub_CurrentBranch()
        EndIf
      EndIf
    EndIf
  EndIf

  GitHub_UpdateToolbarState()
EndProcedure

Procedure GitHub_ProjectSave(*Main)
  Protected *Section, *Repository

  If GitHub_Remote$ <> "" And GitHub_RepoRoot$ <> ""
    *Section = NewSection(*Main, "github")
    *Repository = AppendNode(*Section, "repository")
    SetXMLAttribute(*Repository, "remote", GitHub_Remote$)
    SetXMLAttribute(*Repository, "branch", GitHub_Branch$)
    SetXMLAttribute(*Repository, "localroot", GitHub_RepoRelative$)
  EndIf
EndProcedure

Procedure GitHub_ProjectClosed()
  If GitHub_ManagerWindow And IsWindow(GitHub_ManagerWindow)
    CloseWindow(GitHub_ManagerWindow)
  EndIf
  GitHub_ManagerWindow = 0
  
  GitHub_ProjectFile$ = ""
  GitHub_ProjectDir$ = ""
  GitHub_RepoRoot$ = ""
  GitHub_RepoRelative$ = ""
  GitHub_Remote$ = ""
  GitHub_Branch$ = "main"
  GitHub_UpdateToolbarState()
EndProcedure

Procedure GitHub_LoadToolbarImages()
  ; These images belong to the active theme and are recreated whenever the toolbar is built.
  If IsImage(GitHub_ManagerImage)
    FreeImage(GitHub_ManagerImage)
  EndIf
  If IsImage(GitHub_SyncImage)
    FreeImage(GitHub_SyncImage)
  EndIf
  GitHub_ManagerImage = Theme_LoadImage(#PB_Any, "Menu:GitHubManager")
  GitHub_SyncImage    = Theme_LoadImage(#PB_Any, "Menu:GitHubSync")

  ; Keep diagnostics until both icons have been confirmed in the packaged theme.
  Debug "GitHub toolbar theme images:"
  Debug "  Manager handle=" + Str(GitHub_ManagerImage) + ", valid=" + Str(Bool(IsImage(GitHub_ManagerImage)))
  Debug "  Sync handle=" + Str(GitHub_SyncImage) + ", valid=" + Str(Bool(IsImage(GitHub_SyncImage)))
EndProcedure

Procedure GitHub_UpdateToolbarState()
  ToolBarEx_UpdateGitHubState()
  If IsToolBar(#TOOLBAR)
    CompilerIf #CompileWindows
      DisableToolBarButton(#TOOLBAR, #MENU_GitHubManager, Bool(IsProject = 0))
      DisableToolBarButton(#TOOLBAR, #MENU_GitHubSync, Bool(IsProject = 0 Or GitHub_Remote$ = ""))
    CompilerElse
      DisableToolBarButton(#TOOLBAR, #MENU_GitHubManager, #True)
      DisableToolBarButton(#TOOLBAR, #MENU_GitHubSync, #True)
    CompilerEndIf
  EndIf
EndProcedure

Procedure GitHub_AddToolbarButtons()
  GitHub_LoadToolbarImages()
  ToolBarSeparator()
  If GitHub_ManagerImage
    ToolBarImageButton(#MENU_GitHubManager, ImageID(GitHub_ManagerImage))
  Else
    ToolBarImageButton(#MENU_GitHubManager, ImageID(#IMAGE_ToolBar_Missing))
  EndIf
  ToolBarToolTip(#TOOLBAR, #MENU_GitHubManager, "GitHub-Verwaltung")

  If GitHub_SyncImage
    ToolBarImageButton(#MENU_GitHubSync, ImageID(GitHub_SyncImage))
  Else
    ToolBarImageButton(#MENU_GitHubSync, ImageID(#IMAGE_ToolBar_Missing))
  EndIf
  ToolBarToolTip(#TOOLBAR, #MENU_GitHubSync, "GitHub synchronisieren")

  GitHub_UpdateToolbarState()
EndProcedure

Procedure GitHub_OpenManager()
  If GitHub_RequireGit() = #False
    ProcedureReturn
  EndIf

  If IsProject = 0 Or ProjectFile$ = ""
    MessageRequester("GitHub-Integration", "Bitte zuerst ein SpiderBasic-Projekt öffnen.", #FLAG_Info)
    ProcedureReturn
  EndIf

  If GitHub_ManagerWindow And IsWindow(GitHub_ManagerWindow)
    SetActiveWindow(GitHub_ManagerWindow)
    ProcedureReturn
  EndIf

  If GitHub_ProjectFile$ <> ProjectFile$ Or GitHub_ProjectDir$ = ""
    GitHub_ProjectFile$ = ProjectFile$
    GitHub_ProjectDir$ = GetPathPart(ProjectFile$)
  EndIf
  
  If GitHub_RepoRoot$ = ""
    GitHub_RepoRoot$ = GitHub_ProjectDir$
  EndIf

  GitHub_ManagerWindow = OpenWindow(#PB_Any, 0, 0, 670, 270, "GitHub – " + ProjectName(ProjectFile$),
                                    #PB_Window_SystemMenu | #PB_Window_ScreenCentered)
  If GitHub_ManagerWindow = 0
    ProcedureReturn
  EndIf

  TextGadget(#PB_Any, 12, 14, 120, 22, "Lokales Repository:")
  GitHub_RootGadget = StringGadget(#PB_Any, 136, 10, 440, 26, GitHub_RepoRoot$)
  GitHub_BrowseButton = ButtonGadget(#PB_Any, 584, 10, 72, 26, "Ordner...")

  TextGadget(#PB_Any, 12, 54, 120, 22, "GitHub-Remote:")
  GitHub_RemoteGadget = StringGadget(#PB_Any, 136, 50, 520, 26, GitHub_Remote$)

  TextGadget(#PB_Any, 12, 94, 120, 22, "Branch:")
  GitHub_BranchGadget = StringGadget(#PB_Any, 136, 90, 180, 26, GitHub_Branch$)

  GitHub_StatusGadget = TextGadget(#PB_Any, 12, 132, 644, 36, "Git " + GitHub_GitVersion$ + " – Zuordnung prüfen oder speichern.")

  GitHub_SaveButton = ButtonGadget(#PB_Any, 12, 190, 130, 32, "Zuordnung speichern")
  GitHub_FetchButton = ButtonGadget(#PB_Any, 152, 190, 90, 32, "Fetch")
  GitHub_PullButton = ButtonGadget(#PB_Any, 250, 190, 90, 32, "Pull")
  GitHub_PushButton = ButtonGadget(#PB_Any, 348, 190, 90, 32, "Push")
  GitHub_CloseButton = ButtonGadget(#PB_Any, 566, 230, 90, 28, "Schließen")

  If GitHub_CheckRepository()
    SetGadgetText(GitHub_RootGadget, GitHub_RepoRoot$)
    GitHub_ManagerStatus("Lokales Git-Repository erkannt.")
  Else
    GitHub_ManagerStatus("Kein Git-Repository erkannt. Bitte ein vorhandenes lokales Repository auswählen.", #True)
  EndIf

  If GitHub_Remote$ = ""
    DisableGadget(GitHub_FetchButton, #True)
    DisableGadget(GitHub_PullButton, #True)
    DisableGadget(GitHub_PushButton, #True)
  EndIf
EndProcedure

Procedure.i GitHub_SaveAssociation()
  Protected Output.String, Result, RemoteOutput.String, Branch$

  GitHub_RepoRoot$ = Trim(GetGadgetText(GitHub_RootGadget))
  GitHub_Remote$ = Trim(GetGadgetText(GitHub_RemoteGadget))
  GitHub_Branch$ = Trim(GetGadgetText(GitHub_BranchGadget))

  If GitHub_RepoRoot$ = "" Or GitHub_Remote$ = "" Or GitHub_Branch$ = ""
    GitHub_ManagerStatus("Repository, Remote und Branch müssen angegeben werden.", #True)
    ProcedureReturn #False
  EndIf

  If FileSize(GitHub_RepoRoot$) <> -2
    GitHub_ManagerStatus("Das lokale Repository-Verzeichnis existiert nicht.", #True)
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("rev-parse --show-toplevel", GitHub_RepoRoot$, @Output)
  If Result <> 0 Or Trim(Output\s) = ""
    GitHub_ManagerStatus("Der ausgewählte Ordner ist kein vorhandenes Git-Repository.", #True)
    ProcedureReturn #False
  EndIf
  GitHub_RepoRoot$ = Trim(Output\s)

  Result = GitHub_RunGit("check-ref-format --branch " + GitHub_Quote(GitHub_Branch$), GitHub_RepoRoot$, @Output)
  If Result <> 0
    GitHub_ManagerStatus("Der angegebene Branchname ist ungültig.", #True)
    ProcedureReturn #False
  EndIf

  If GitHub_CurrentBranch() <> GitHub_Branch$
    GitHub_ManagerStatus("Der lokale Branch muss zuerst auf den konfigurierten Branch gewechselt werden. Aktuell: " + GitHub_CurrentBranch(), #True)
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("remote get-url origin", GitHub_RepoRoot$, @RemoteOutput)
  If Result = 0
    If Trim(RemoteOutput\s) <> GitHub_Remote$
      Result = GitHub_RunGit("remote set-url origin " + GitHub_Quote(GitHub_Remote$), GitHub_RepoRoot$, @Output)
    EndIf
  Else
    Result = GitHub_RunGit("remote add origin " + GitHub_Quote(GitHub_Remote$), GitHub_RepoRoot$, @Output)
  EndIf

  If Result <> 0
    GitHub_ManagerStatus("Git-Remote konnte nicht gespeichert werden: " + Trim(Output\s), #True)
    ProcedureReturn #False
  EndIf

  GitHub_ProjectDir$ = GetPathPart(ProjectFile$)
  GitHub_RepoRelative$ = CreateRelativePath(GitHub_ProjectDir$, GitHub_RepoRoot$)

  If SaveProject(#True)
    GitHub_ManagerStatus("Repository-Zuordnung wurde in der Projektdatei gespeichert.")
    DisableGadget(GitHub_FetchButton, #False)
    DisableGadget(GitHub_PullButton, #False)
    DisableGadget(GitHub_PushButton, #False)
    GitHub_UpdateToolbarState()
    ProcedureReturn #True
  EndIf

  GitHub_ManagerStatus("Die SpiderBasic-Projektdatei konnte nicht gespeichert werden.", #True)
  ProcedureReturn #False
EndProcedure

Procedure.i GitHub_DoFetch(*Output.String)
  If GitHub_Remote$ = "" Or GitHub_Branch$ = "" Or GitHub_CheckRepository() = #False
    *Output\s = "Repository-Zuordnung fehlt oder das lokale Repository ist nicht verfügbar."
    ProcedureReturn -1
  EndIf
  ProcedureReturn GitHub_RunGit("fetch --prune origin " + GitHub_Quote(GitHub_Branch$), GitHub_RepoRoot$, *Output)
EndProcedure

Procedure.i GitHub_DoPull(*Output.String)
  Protected CurrentBranch$, Details.String, Result

  If GitHub_Remote$ = "" Or GitHub_Branch$ = "" Or GitHub_CheckRepository() = #False
    *Output\s = "Repository-Zuordnung fehlt oder das lokale Repository ist nicht verfügbar."
    ProcedureReturn -1
  EndIf

  CurrentBranch$ = GitHub_CurrentBranch()
  If CurrentBranch$ <> GitHub_Branch$
    *Output\s = "Der lokale Branch '" + CurrentBranch$ + "' stimmt nicht mit dem zugeordneten Branch '" + GitHub_Branch$ + "' überein."
    ProcedureReturn -2
  EndIf

  If GitHub_WorktreeClean(@Details) = #False
    *Output\s = "Lokale Änderungen vorhanden. Pull wurde zum Schutz der Dateien abgebrochen:" + #NewLine + Details\s
    ProcedureReturn -3
  EndIf

  Result = GitHub_RunGit("pull --ff-only origin " + GitHub_Quote(GitHub_Branch$), GitHub_RepoRoot$, *Output)
  ProcedureReturn Result
EndProcedure

Procedure.i GitHub_DoPush(*Output.String)
  Protected CurrentBranch$, Details.String

  If GitHub_Remote$ = "" Or GitHub_Branch$ = "" Or GitHub_CheckRepository() = #False
    *Output\s = "Repository-Zuordnung fehlt oder das lokale Repository ist nicht verfügbar."
    ProcedureReturn -1
  EndIf

  CurrentBranch$ = GitHub_CurrentBranch()
  If CurrentBranch$ <> GitHub_Branch$
    *Output\s = "Der lokale Branch '" + CurrentBranch$ + "' stimmt nicht mit dem zugeordneten Branch '" + GitHub_Branch$ + "' überein."
    ProcedureReturn -2
  EndIf

  If GitHub_WorktreeClean(@Details) = #False
    *Output\s = "Lokale Änderungen müssen zuerst gezielt committet werden:" + #NewLine + Details\s
    ProcedureReturn -3
  EndIf

  ProcedureReturn GitHub_RunGit("push origin " + GitHub_Quote(GitHub_Branch$), GitHub_RepoRoot$, *Output)
EndProcedure

Procedure GitHub_ManagerAction(Action$)
  Protected Output.String, Result

  Select Action$
    Case "Fetch"
      Result = GitHub_DoFetch(@Output)
    Case "Pull"
      Result = GitHub_DoPull(@Output)
    Case "Push"
      Result = GitHub_DoPush(@Output)
  EndSelect

  If Result = 0
    GitHub_ManagerStatus(Action$ + " erfolgreich. " + Trim(Output\s))
  Else
    GitHub_ManagerStatus(Action$ + " fehlgeschlagen: " + Trim(Output\s), #True)
  EndIf
EndProcedure

Procedure GitHub_Synchronize()
  Protected Output.String, Result

  If GitHub_RequireGit() = #False
    ProcedureReturn
  EndIf

  If IsProject = 0 Or ProjectFile$ = ""
    MessageRequester("GitHub", "Bitte zuerst ein SpiderBasic-Projekt öffnen.", #FLAG_Info)
    ProcedureReturn
  EndIf

  If GitHub_Remote$ = "" Or GitHub_RepoRoot$ = ""
    GitHub_OpenManager()
    ProcedureReturn
  EndIf

  Result = GitHub_DoFetch(@Output)
  If Result <> 0
    GitHub_ShowActionError("GitHub", "Fetch", Output\s)
    ProcedureReturn
  EndIf

  Result = GitHub_DoPull(@Output)
  If Result <> 0
    GitHub_ShowActionError("GitHub", "Synchronisation", Output\s)
    ProcedureReturn
  EndIf

  MessageRequester("GitHub", "Synchronisation erfolgreich.", #FLAG_Info)
EndProcedure

Procedure GitHub_OpenManagerFolder()
  Protected Selected$, Output.String, Result

  Selected$ = PathRequester("Lokales Git-Arbeitsverzeichnis auswählen", GetGadgetText(GitHub_RootGadget))
  If Selected$ <> ""
    SetGadgetText(GitHub_RootGadget, Selected$)

    Result = GitHub_RunGit("rev-parse --show-toplevel", Selected$, @Output)
    If Result = 0 And Trim(Output\s) <> ""
      GitHub_RepoRoot$ = Trim(Output\s)
      SetGadgetText(GitHub_RootGadget, GitHub_RepoRoot$)

      If GitHub_CurrentBranch() <> ""
        GitHub_Branch$ = GitHub_CurrentBranch()
        SetGadgetText(GitHub_BranchGadget, GitHub_Branch$)
      EndIf

      If Trim(GetGadgetText(GitHub_RemoteGadget)) = ""
        If GitHub_RunGit("remote get-url origin", GitHub_RepoRoot$, @Output) = 0
          GitHub_Remote$ = Trim(Output\s)
          SetGadgetText(GitHub_RemoteGadget, GitHub_Remote$)
        EndIf
      EndIf

      GitHub_ManagerStatus("Lokales Repository erkannt; Branch und Remote wurden übernommen.")
    Else
      GitHub_ManagerStatus("Der ausgewählte Ordner ist kein Git-Repository.", #True)
    EndIf
  EndIf
EndProcedure

Procedure.i GitHub_HandleEvent(EventID)
  If GitHub_ManagerWindow = 0 Or IsWindow(GitHub_ManagerWindow) = 0 Or EventWindow() <> GitHub_ManagerWindow
    ProcedureReturn #False
  EndIf

  Select EventID
    Case #PB_Event_CloseWindow
      CloseWindow(GitHub_ManagerWindow)
      GitHub_ManagerWindow = 0
      ProcedureReturn #True

    Case #PB_Event_Gadget
      Select EventGadget()
        Case GitHub_BrowseButton
          GitHub_OpenManagerFolder()
        Case GitHub_SaveButton
          GitHub_SaveAssociation()
        Case GitHub_FetchButton
          GitHub_ManagerAction("Fetch")
        Case GitHub_PullButton
          GitHub_ManagerAction("Pull")
        Case GitHub_PushButton
          GitHub_ManagerAction("Push")
        Case GitHub_CloseButton
          CloseWindow(GitHub_ManagerWindow)
          GitHub_ManagerWindow = 0
      EndSelect
      ProcedureReturn #True
  EndSelect

  ProcedureReturn #False
EndProcedure

CompilerEndIf
