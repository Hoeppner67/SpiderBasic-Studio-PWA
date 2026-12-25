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
Global GitHub_RepositoryName$
Global GitHub_Remote$
Global GitHub_Branch$ = "main"
Global GitHub_ActiveBranch$
Global GitHub_LastSync$
Global GitHub_ConfigWarning$
Global GitHub_AssociationDisabled
Global GitHub_AssociationConfigured
Global GitHub_AssociationPending
Global GitHub_RepositoryValid
Global GitHub_BranchValid
Global GitHub_RemoteValid
Global GitHub_SyncEnabled
Global GitHub_OperationActive
Global GitHub_Initialized
Global GitHub_ManagerWindow
Global GitHub_RootGadget
Global GitHub_RepositoryGadget
Global GitHub_RemoteGadget
Global GitHub_BranchGadget
Global GitHub_StatusGadget
Global GitHub_StatusDetailsGadget
Global GitHub_CommitMessageGadget
Global GitHub_BrowseButton
Global GitHub_InitButton
Global GitHub_SaveButton
Global GitHub_RemoveButton
Global GitHub_SwitchBranchButton
Global GitHub_RefreshButton
Global GitHub_CommitButton
Global GitHub_FetchButton
Global GitHub_PullButton
Global GitHub_PushButton
Global GitHub_CloseButton
Declare GitHub_UpdateToolbarState()
Declare ToolBarEx_UpdateGitHubState()

Procedure.s GitHub_Quote(Value$)
  Protected i, Backslashes, Character$, Quoted$

  Quoted$ = Chr(34)
  For i = 1 To Len(Value$)
    Character$ = Mid(Value$, i, 1)
    If Character$ = Chr(92)
      Backslashes + 1
    Else
      While Backslashes > 0
        If Character$ = Chr(34)
          Quoted$ + Chr(92) + Chr(92)
        Else
          Quoted$ + Chr(92)
        EndIf
        Backslashes - 1
      Wend

      If Character$ = Chr(34)
        Quoted$ + Chr(92)
      EndIf
      Quoted$ + Character$
    EndIf
  Next i

  While Backslashes > 0
    Quoted$ + Chr(92) + Chr(92)
    Backslashes - 1
  Wend

  ProcedureReturn Quoted$ + Chr(34)
EndProcedure

Procedure.i GitHub_RemoteIsSafe(Remote$)
  Protected Lower$, Rest$, Authority$, Path$, SeparatorPosition, AtPosition

  Remote$ = Trim(Remote$)
  Lower$ = LCase(Remote$)
  If Remote$ = "" Or FindString(Remote$, #NewLine) Or FindString(Remote$, Chr(13)) Or
     FindString(Remote$, " ") Or FindString(Remote$, "?") Or FindString(Remote$, "#")
    ProcedureReturn #False
  EndIf

  If Left(Lower$, 8) = "https://"
    Rest$ = Mid(Remote$, 9)
    SeparatorPosition = FindString(Rest$, "/")
    If SeparatorPosition < 2
      ProcedureReturn #False
    EndIf
    Authority$ = Left(Rest$, SeparatorPosition - 1)
    Path$ = Mid(Rest$, SeparatorPosition + 1)
    If FindString(Authority$, "@") Or Authority$ = ""
      ProcedureReturn #False
    EndIf
    If CountString(Path$, "/") < 1 Or StringField(Path$, CountString(Path$, "/") + 1, "/") = ""
      ProcedureReturn #False
    EndIf
    ProcedureReturn #True

  ElseIf Left(Lower$, 6) = "ssh://"
    Rest$ = Mid(Remote$, 7)
    SeparatorPosition = FindString(Rest$, "/")
    If SeparatorPosition < 2
      ProcedureReturn #False
    EndIf
    Authority$ = Left(Rest$, SeparatorPosition - 1)
    Path$ = Mid(Rest$, SeparatorPosition + 1)
    AtPosition = FindString(Authority$, "@")
    If AtPosition
      If Left(Authority$, AtPosition - 1) <> "git" Or FindString(Mid(Authority$, AtPosition + 1), "@")
        ProcedureReturn #False
      EndIf
      Authority$ = Mid(Authority$, AtPosition + 1)
    EndIf
    If Authority$ = ""
      ProcedureReturn #False
    EndIf
    If CountString(Path$, "/") < 1 Or StringField(Path$, CountString(Path$, "/") + 1, "/") = ""
      ProcedureReturn #False
    EndIf
    ProcedureReturn #True

  ElseIf Left(Lower$, 4) = "git@"
    SeparatorPosition = FindString(Remote$, ":")
    Path$ = Mid(Remote$, SeparatorPosition + 1)
    If SeparatorPosition < 6 Or FindString(Mid(Remote$, 5), "@") Or
       CountString(Path$, "/") < 1 Or StringField(Path$, CountString(Path$, "/") + 1, "/") = ""
      ProcedureReturn #False
    EndIf
    ProcedureReturn #True
  EndIf

  ProcedureReturn #False
EndProcedure

Procedure.s GitHub_RepositoryNameFromRemote(Remote$)
  Protected Path$, RepositoryName$, SeparatorPosition

  If Left(LCase(Remote$), 8) = "https://" Or Left(LCase(Remote$), 6) = "ssh://"
    Path$ = Mid(Remote$, FindString(Remote$, "://") + 3)
    SeparatorPosition = FindString(Path$, "/")
    If SeparatorPosition
      Path$ = Mid(Path$, SeparatorPosition + 1)
    EndIf
  Else
    SeparatorPosition = FindString(Remote$, ":")
    If SeparatorPosition
      Path$ = Mid(Remote$, SeparatorPosition + 1)
    EndIf
  EndIf

  If Path$ <> ""
    RepositoryName$ = StringField(Path$, CountString(Path$, "/") + 1, "/")
    If LCase(Right(RepositoryName$, 4)) = ".git"
      RepositoryName$ = Left(RepositoryName$, Len(RepositoryName$) - 4)
    EndIf
  EndIf

  ProcedureReturn RepositoryName$
EndProcedure

Procedure.i GitHub_RepositoryNameIsValid(RepositoryName$)
  RepositoryName$ = Trim(RepositoryName$)
  If RepositoryName$ = "" Or FindString(RepositoryName$, "/") Or FindString(RepositoryName$, "\") Or
     FindString(RepositoryName$, " ") Or FindString(RepositoryName$, Chr(9)) Or
     FindString(RepositoryName$, #NewLine) Or FindString(RepositoryName$, Chr(13))
    ProcedureReturn #False
  EndIf
  ProcedureReturn #True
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
    MessageRequester("GitHub-Integration",
                     "Die GitHub-Integration ist nur unter Windows verfügbar.",
                     #FLAG_Info)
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
  Protected Result

  If GitHub_GitExe$ = ""
    *Output\s = "Git for Windows ist nicht verfügbar."
    ProcedureReturn -1000
  EndIf
  If GitHub_OperationActive
    *Output\s = "Ein anderer Git-Vorgang wird bereits ausgeführt."
    ProcedureReturn -1003
  EndIf

  GitHub_OperationActive = #True
  Result = GitHub_RunProcess(GitHub_GitExe$, Parameters$, Directory$, *Output)
  GitHub_OperationActive = #False
  ProcedureReturn Result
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

Procedure.i GitHub_EnsureSourcesSaved()
  Protected HasUnsavedSources

  ForEach FileList()
    If @FileList() <> *ProjectInfo And GetSourceModified(@FileList())
      HasUnsavedSources = #True
      Break
    EndIf
  Next FileList()

  If HasUnsavedSources = #False
    ProcedureReturn #True
  EndIf

  If MessageRequester("GitHub-Integration",
                      "Es gibt ungespeicherte Änderungen in IDE-Editoren." + #NewLine + #NewLine +
                      "Sollen alle geänderten Quelltexte vor diesem Git-Vorgang gespeichert werden?",
                      #PB_MessageRequester_YesNo | #FLAG_Question) <> #PB_MessageRequester_Yes
    ProcedureReturn #False
  EndIf

  SaveAll()
  ForEach FileList()
    If @FileList() <> *ProjectInfo And GetSourceModified(@FileList())
      MessageRequester("GitHub-Integration",
                       "Mindestens eine IDE-Änderung konnte nicht gespeichert werden. Der Git-Vorgang wurde abgebrochen.",
                       #FLAG_Error)
      ProcedureReturn #False
    EndIf
  Next FileList()

  ProcedureReturn #True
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

Procedure GitHub_CloseManager()
  If GitHub_ManagerWindow And IsWindow(GitHub_ManagerWindow)
    CloseWindow(GitHub_ManagerWindow)
  EndIf

  GitHub_ManagerWindow = 0
  GitHub_RootGadget = 0
  GitHub_RepositoryGadget = 0
  GitHub_RemoteGadget = 0
  GitHub_BranchGadget = 0
  GitHub_StatusGadget = 0
  GitHub_StatusDetailsGadget = 0
  GitHub_CommitMessageGadget = 0
  GitHub_BrowseButton = 0
  GitHub_InitButton = 0
  GitHub_SaveButton = 0
  GitHub_RemoveButton = 0
  GitHub_SwitchBranchButton = 0
  GitHub_RefreshButton = 0
  GitHub_CommitButton = 0
  GitHub_FetchButton = 0
  GitHub_PullButton = 0
  GitHub_PushButton = 0
  GitHub_CloseButton = 0
EndProcedure

Procedure GitHub_UpdateManagerControls()
  If GitHub_ManagerWindow = 0 Or IsWindow(GitHub_ManagerWindow) = 0
    ProcedureReturn
  EndIf

  DisableGadget(GitHub_InitButton, GitHub_RepositoryValid)
  DisableGadget(GitHub_SaveButton, Bool(GitHub_RepositoryValid = #False))
  DisableGadget(GitHub_RemoveButton, Bool(GitHub_Remote$ = "" And GitHub_AssociationDisabled))
  DisableGadget(GitHub_SwitchBranchButton, Bool(GitHub_RepositoryValid = #False))
  DisableGadget(GitHub_RefreshButton, Bool(GitHub_RepositoryValid = #False))
  DisableGadget(GitHub_CommitButton, Bool(GitHub_RepositoryValid = #False))
  DisableGadget(GitHub_FetchButton, Bool(GitHub_RemoteValid = #False))
  DisableGadget(GitHub_PullButton, Bool(GitHub_SyncEnabled = #False))
  DisableGadget(GitHub_PushButton, Bool(GitHub_SyncEnabled = #False))
EndProcedure

Procedure GitHub_RefreshStatus()
  Protected Output.String, Details$, Result

  GitHub_UpdateToolbarState()

  If GitHub_RepositoryValid
    Result = GitHub_RunGit("status --short --branch", GitHub_RepoRoot$, @Output)
    If Result = 0
      Details$ = Trim(Output\s)
      If Details$ = ""
        Details$ = "Arbeitsverzeichnis sauber."
      EndIf
    Else
      Details$ = "Git-Status konnte nicht gelesen werden:" + #NewLine + Trim(Output\s)
    EndIf
  Else
    Details$ = "Kein lokales Git-Repository verfügbar."
  EndIf

  Details$ = "Aktiver Branch: " + GitHub_ActiveBranch$ + #NewLine +
             "Zuordnungsbranch: " + GitHub_Branch$ + #NewLine +
             "Änderungen:" + #NewLine + Details$
  If GitHub_LastSync$ <> ""
    Details$ + #NewLine + #NewLine + "Letzter Synchronisierungsstatus: " + GitHub_LastSync$
  Else
    Details$ + #NewLine + #NewLine + "Letzter Synchronisierungsstatus: noch keine Aktion in dieser Sitzung."
  EndIf

  If GitHub_StatusDetailsGadget And IsGadget(GitHub_StatusDetailsGadget)
    SetGadgetText(GitHub_StatusDetailsGadget, Details$)
  EndIf

  If GitHub_ConfigWarning$ <> ""
    GitHub_ManagerStatus(GitHub_ConfigWarning$, #True)
  ElseIf GitHub_AssociationPending
    GitHub_ManagerStatus("Ein anderer lokaler Repository-Ordner ist ausgewählt. Speichere die Zuordnung, bevor du synchronisierst.", #True)
  ElseIf GitHub_RepositoryValid = #False
    GitHub_ManagerStatus("Kein lokales Git-Repository erkannt. Ein Repository kann im Projektordner initialisiert werden.", #True)
  ElseIf GitHub_Remote$ = ""
    GitHub_ManagerStatus("Lokales Repository erkannt; es ist kein GitHub-Remote zugeordnet.", #True)
  ElseIf GitHub_RepositoryNameIsValid(GitHub_RepositoryName$) = #False
    GitHub_ManagerStatus("Der Repository-Name fehlt oder ist ungültig.", #True)
  ElseIf GitHub_BranchValid = #False
    GitHub_ManagerStatus("Der bevorzugte Branchname ist ungültig.", #True)
  ElseIf GitHub_ActiveBranch$ <> GitHub_Branch$
    GitHub_ManagerStatus("Repository erkannt, aber der aktive Branch weicht vom Zuordnungsbranch ab.", #True)
  ElseIf GitHub_SyncEnabled
    GitHub_ManagerStatus("Repository und Remote sind synchronisierbar.")
  Else
    GitHub_ManagerStatus("Das lokale origin-Remote stimmt nicht mit der gespeicherten Projektzuordnung überein.", #True)
  EndIf

  GitHub_UpdateManagerControls()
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

Procedure.i GitHub_OriginMatches(*Output.String)
  Protected Result

  If GitHub_Remote$ = "" Or GitHub_RemoteIsSafe(GitHub_Remote$) = #False
    *Output\s = "Eine gültige, zugangsdatensichere Remote-URL ist nicht zugeordnet."
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("remote get-url origin", GitHub_RepoRoot$, *Output)
  If Result <> 0
    *Output\s = "Im lokalen Repository ist kein origin-Remote konfiguriert."
    ProcedureReturn #False
  EndIf

  If Trim(*Output\s) <> GitHub_Remote$
    *Output\s = "Das lokale origin-Remote stimmt nicht mit der Projektzuordnung überein. Bitte Zuordnung prüfen und speichern."
    ProcedureReturn #False
  EndIf

  *Output\s = ""
  ProcedureReturn #True
EndProcedure

Procedure GitHub_ProjectLoad(*Main, Filename$)
  Protected *Section, *Repository, Output.String, Result, HasSavedBranch, HasSavedAssociation

  GitHub_ProjectFile$ = Filename$
  GitHub_ProjectDir$ = GetPathPart(Filename$)
  GitHub_RepoRoot$ = GitHub_ProjectDir$
  GitHub_RepoRelative$ = ""
  GitHub_RepositoryName$ = ""
  GitHub_Remote$ = ""
  GitHub_Branch$ = "main"
  GitHub_ActiveBranch$ = ""
  GitHub_ConfigWarning$ = ""
  GitHub_AssociationDisabled = #False
  GitHub_AssociationConfigured = #False
  GitHub_AssociationPending = #False
  GitHub_RepositoryValid = #False
  GitHub_BranchValid = #False
  GitHub_RemoteValid = #False
  GitHub_SyncEnabled = #False
  GitHub_LastSync$ = ""

  *Section = GetSection(*Main, "github")
  If *Section
    *Repository = XMLNodeFromPath(*Section, "repository")
    If *Repository
      HasSavedAssociation = #True
      GitHub_AssociationDisabled = Bool(GetXMLAttribute(*Repository, "disabled") = "1")
      GitHub_AssociationConfigured = Bool(GitHub_AssociationDisabled = #False)
      GitHub_RepositoryName$ = GetXMLAttribute(*Repository, "name")
      GitHub_Remote$ = GetXMLAttribute(*Repository, "remote")
      GitHub_Branch$ = GetXMLAttribute(*Repository, "branch")
      If GitHub_Branch$ <> ""
        HasSavedBranch = #True
      EndIf
      GitHub_RepoRelative$ = GetXMLAttribute(*Repository, "localroot")
      If GitHub_Branch$ = ""
        GitHub_Branch$ = "main"
      EndIf

      If GitHub_AssociationDisabled
        GitHub_Remote$ = ""
        GitHub_RepositoryName$ = ""
      ElseIf GitHub_Remote$ <> "" And GitHub_RemoteIsSafe(GitHub_Remote$) = #False
        GitHub_ConfigWarning$ = "Die gespeicherte Remote-URL enthält möglicherweise Zugangsdaten und wird nicht verwendet. Bitte ordne eine URL ohne eingebettete Zugangsdaten zu."
        GitHub_Remote$ = ""
        GitHub_RepositoryName$ = ""
        GitHub_AssociationDisabled = #True
        GitHub_AssociationConfigured = #False
      ElseIf GitHub_RepositoryName$ = "" And GitHub_Remote$ <> ""
        GitHub_RepositoryName$ = GitHub_RepositoryNameFromRemote(GitHub_Remote$)
      EndIf
      If GitHub_AssociationDisabled = #False And GitHub_Remote$ <> "" And
         GitHub_RepositoryNameIsValid(GitHub_RepositoryName$) = #False
        GitHub_ConfigWarning$ = "Der gespeicherten GitHub-Zuordnung fehlt ein gültiger Repository-Name."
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
      GitHub_RepositoryValid = #True
      GitHub_ActiveBranch$ = GitHub_CurrentBranch()

      If HasSavedAssociation = #False And GitHub_AssociationDisabled = #False
        If GitHub_RunGit("remote get-url origin", GitHub_RepoRoot$, @Output) = 0
          If GitHub_RemoteIsSafe(Trim(Output\s))
            GitHub_Remote$ = Trim(Output\s)
            GitHub_RepositoryName$ = GitHub_RepositoryNameFromRemote(GitHub_Remote$)
            GitHub_AssociationConfigured = #True
          ElseIf Trim(Output\s) <> ""
            GitHub_ConfigWarning$ = "Das vorhandene origin-Remote enthält möglicherweise Zugangsdaten und wird nicht übernommen. Verwende Git Credential Manager oder SSH."
            GitHub_AssociationDisabled = #True
            GitHub_AssociationConfigured = #False
          EndIf
        EndIf
      EndIf

      If HasSavedBranch = #False
        If GitHub_ActiveBranch$ <> ""
          GitHub_Branch$ = GitHub_ActiveBranch$
        EndIf
      EndIf
    EndIf
  EndIf

  GitHub_UpdateToolbarState()
EndProcedure

Procedure GitHub_ProjectSave(*Main)
  Protected *Section, *Repository

  If GitHub_AssociationDisabled Or (GitHub_Remote$ <> "" And GitHub_RemoteIsSafe(GitHub_Remote$) = #False)
    *Section = NewSection(*Main, "github")
    *Repository = AppendNode(*Section, "repository")
    SetXMLAttribute(*Repository, "disabled", "1")
    If GitHub_RepoRelative$ <> ""
      SetXMLAttribute(*Repository, "localroot", GitHub_RepoRelative$)
    EndIf
  ElseIf GitHub_AssociationConfigured
    *Section = NewSection(*Main, "github")
    *Repository = AppendNode(*Section, "repository")
    SetXMLAttribute(*Repository, "name", GitHub_RepositoryName$)
    SetXMLAttribute(*Repository, "remote", GitHub_Remote$)
    SetXMLAttribute(*Repository, "branch", GitHub_Branch$)
    SetXMLAttribute(*Repository, "localroot", GitHub_RepoRelative$)
  EndIf
EndProcedure

Procedure GitHub_ProjectClosed()
  GitHub_CloseManager()
  
  GitHub_ProjectFile$ = ""
  GitHub_ProjectDir$ = ""
  GitHub_RepoRoot$ = ""
  GitHub_RepoRelative$ = ""
  GitHub_RepositoryName$ = ""
  GitHub_Remote$ = ""
  GitHub_Branch$ = "main"
  GitHub_ActiveBranch$ = ""
  GitHub_ConfigWarning$ = ""
  GitHub_AssociationDisabled = #False
  GitHub_AssociationConfigured = #False
  GitHub_AssociationPending = #False
  GitHub_RepositoryValid = #False
  GitHub_BranchValid = #False
  GitHub_RemoteValid = #False
  GitHub_SyncEnabled = #False
  GitHub_LastSync$ = ""
  GitHub_UpdateToolbarState()
EndProcedure

Procedure GitHub_UpdateToolbarState()
  Protected Output.String

  GitHub_RepositoryValid = #False
  GitHub_BranchValid = #False
  GitHub_RemoteValid = #False
  GitHub_SyncEnabled = #False
  GitHub_ActiveBranch$ = ""

  If GitHub_IsSupported() And IsProject And ProjectFile$ <> ""
    GitHub_Initialize()
    If GitHub_GitExe$ <> "" And GitHub_CheckRepository()
      GitHub_RepositoryValid = #True
      GitHub_ActiveBranch$ = GitHub_CurrentBranch()
      If GitHub_Branch$ <> "" And
         GitHub_RunGit("check-ref-format --branch " + GitHub_Quote(GitHub_Branch$), GitHub_RepoRoot$, @Output) = 0
        GitHub_BranchValid = #True
      EndIf
      If GitHub_AssociationDisabled = #False And GitHub_AssociationPending = #False And
         GitHub_Remote$ <> "" And GitHub_BranchValid And
         GitHub_RepositoryNameIsValid(GitHub_RepositoryName$) And GitHub_ConfigWarning$ = ""
        If GitHub_OriginMatches(@Output)
          GitHub_RemoteValid = #True
          If GitHub_ActiveBranch$ = GitHub_Branch$
            GitHub_SyncEnabled = #True
          EndIf
        EndIf
      EndIf
    EndIf
  EndIf

  ToolBarEx_UpdateGitHubState()
EndProcedure

Procedure GitHub_OpenManager()
  If IsProject = 0 Or ProjectFile$ = ""
    MessageRequester("GitHub-Integration", "Bitte zuerst ein SpiderBasic-Projekt öffnen.", #FLAG_Info)
    ProcedureReturn
  EndIf

  If GitHub_RequireGit() = #False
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

  GitHub_ManagerWindow = OpenWindow(#PB_Any, 0, 0, 760, 430, "GitHub – " + ProjectName(ProjectFile$),
                                    #PB_Window_SystemMenu | #PB_Window_ScreenCentered)
  If GitHub_ManagerWindow = 0
    ProcedureReturn
  EndIf

  TextGadget(#PB_Any, 12, 12, 108, 22, "Repository:")
  GitHub_RepositoryGadget = StringGadget(#PB_Any, 126, 8, 300, 26, GitHub_RepositoryName$)
  TextGadget(#PB_Any, 12, 46, 108, 22, "Lokaler Ordner:")
  GitHub_RootGadget = StringGadget(#PB_Any, 126, 42, 540, 26, GitHub_RepoRoot$)
  GitHub_BrowseButton = ButtonGadget(#PB_Any, 674, 42, 74, 26, "Ordner...")

  TextGadget(#PB_Any, 12, 80, 108, 22, "GitHub-Remote:")
  GitHub_RemoteGadget = StringGadget(#PB_Any, 126, 76, 622, 26, GitHub_Remote$)

  TextGadget(#PB_Any, 12, 114, 108, 22, "Branch:")
  GitHub_BranchGadget = StringGadget(#PB_Any, 126, 110, 190, 26, GitHub_Branch$)
  GitHub_SwitchBranchButton = ButtonGadget(#PB_Any, 326, 110, 144, 26, "Branch wechseln")
  TextGadget(#PB_Any, 484, 114, 264, 22, "Git " + GitHub_GitVersion$)

  GitHub_StatusGadget = TextGadget(#PB_Any, 12, 146, 736, 22, "")
  GitHub_StatusDetailsGadget = EditorGadget(#PB_Any, 12, 170, 736, 116, #PB_Editor_ReadOnly)

  GitHub_InitButton = ButtonGadget(#PB_Any, 12, 296, 112, 30, "Repository init.")
  GitHub_SaveButton = ButtonGadget(#PB_Any, 132, 296, 142, 30, "Zuordnung speichern")
  GitHub_RemoveButton = ButtonGadget(#PB_Any, 282, 296, 138, 30, "Zuordnung entfernen")
  GitHub_RefreshButton = ButtonGadget(#PB_Any, 428, 296, 120, 30, "Status aktualisieren")
  GitHub_FetchButton = ButtonGadget(#PB_Any, 556, 296, 58, 30, "Fetch")
  GitHub_PullButton = ButtonGadget(#PB_Any, 620, 296, 58, 30, "Pull")
  GitHub_PushButton = ButtonGadget(#PB_Any, 684, 296, 64, 30, "Push")

  TextGadget(#PB_Any, 12, 342, 108, 22, "Commit-Nachricht:")
  GitHub_CommitMessageGadget = StringGadget(#PB_Any, 126, 338, 496, 26, "")
  GitHub_CommitButton = ButtonGadget(#PB_Any, 632, 338, 116, 30, "Commit erstellen")
  GitHub_CloseButton = ButtonGadget(#PB_Any, 658, 384, 90, 28, "Schließen")

  GitHub_RefreshStatus()
EndProcedure

Procedure.i GitHub_SaveAssociation()
  Protected Output.String, Result, RemoteOutput.String
  Protected SelectedRoot$, Remote$, Branch$, RepositoryName$, ExistingRemote$
  Protected RemoteAdded, RemoteChanged
  Protected OldRoot$, OldRelative$, OldRepositoryName$, OldRemote$, OldBranch$, OldWarning$
  Protected OldDisabled, OldAssociationConfigured, OldAssociationPending

  SelectedRoot$ = Trim(GetGadgetText(GitHub_RootGadget))
  RepositoryName$ = Trim(GetGadgetText(GitHub_RepositoryGadget))
  Remote$ = Trim(GetGadgetText(GitHub_RemoteGadget))
  Branch$ = Trim(GetGadgetText(GitHub_BranchGadget))
  OldRoot$ = GitHub_RepoRoot$
  OldRelative$ = GitHub_RepoRelative$
  OldRepositoryName$ = GitHub_RepositoryName$
  OldRemote$ = GitHub_Remote$
  OldBranch$ = GitHub_Branch$
  OldWarning$ = GitHub_ConfigWarning$
  OldDisabled = GitHub_AssociationDisabled
  OldAssociationConfigured = GitHub_AssociationConfigured
  OldAssociationPending = GitHub_AssociationPending

  If SelectedRoot$ = "" Or Remote$ = "" Or Branch$ = ""
    GitHub_ManagerStatus("Lokaler Ordner, Remote und Branch müssen angegeben werden.", #True)
    ProcedureReturn #False
  EndIf

  If GitHub_RemoteIsSafe(Remote$) = #False
    GitHub_ManagerStatus("Remote-URL ungültig oder enthält möglicherweise Zugangsdaten. Verwende HTTPS ohne Benutzerinfo oder SSH mit dem Benutzer git.", #True)
    ProcedureReturn #False
  EndIf

  If RepositoryName$ = ""
    RepositoryName$ = GitHub_RepositoryNameFromRemote(Remote$)
  EndIf
  If GitHub_RepositoryNameIsValid(RepositoryName$) = #False
    GitHub_ManagerStatus("Ein gültiger Repository-Name muss angegeben werden.", #True)
    ProcedureReturn #False
  EndIf

  If FileSize(SelectedRoot$) <> -2
    GitHub_ManagerStatus("Das lokale Repository-Verzeichnis existiert nicht.", #True)
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("rev-parse --show-toplevel", SelectedRoot$, @Output)
  If Result <> 0 Or Trim(Output\s) = ""
    GitHub_ManagerStatus("Der ausgewählte Ordner ist kein vorhandenes Git-Repository.", #True)
    ProcedureReturn #False
  EndIf
  SelectedRoot$ = Trim(Output\s)

  Result = GitHub_RunGit("check-ref-format --branch " + GitHub_Quote(Branch$), SelectedRoot$, @Output)
  If Result <> 0
    GitHub_ManagerStatus("Der angegebene Branchname ist ungültig.", #True)
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("remote get-url origin", SelectedRoot$, @RemoteOutput)
  If Result = 0
    ExistingRemote$ = Trim(RemoteOutput\s)
    If ExistingRemote$ <> Remote$
      If MessageRequester("GitHub-Integration",
                          "Im lokalen Repository ist bereits ein anderes origin-Remote konfiguriert." + #NewLine + #NewLine +
                          "Soll das bestehende origin-Remote durch die angegebene Remote-URL ersetzt werden?",
                          #PB_MessageRequester_YesNo | #FLAG_Question) <> #PB_MessageRequester_Yes
        GitHub_ManagerStatus("Zuordnung nicht gespeichert; das bestehende origin-Remote blieb unverändert.")
        ProcedureReturn #False
      EndIf
      Result = GitHub_RunGit("remote set-url origin " + GitHub_Quote(Remote$), SelectedRoot$, @Output)
      RemoteChanged = Bool(Result = 0)
    EndIf
  Else
    Result = GitHub_RunGit("remote add origin " + GitHub_Quote(Remote$), SelectedRoot$, @Output)
    RemoteChanged = Bool(Result = 0)
    RemoteAdded = Bool(Result = 0)
  EndIf

  If Result <> 0
    GitHub_ManagerStatus("Git-Remote konnte nicht gespeichert werden: " + Trim(Output\s), #True)
    ProcedureReturn #False
  EndIf

  GitHub_RepoRoot$ = SelectedRoot$
  GitHub_RepositoryName$ = RepositoryName$
  GitHub_Remote$ = Remote$
  GitHub_Branch$ = Branch$
  GitHub_AssociationDisabled = #False
  GitHub_ConfigWarning$ = ""
  GitHub_AssociationConfigured = #True
  GitHub_AssociationPending = #False
  GitHub_ProjectDir$ = GetPathPart(ProjectFile$)
  GitHub_RepoRelative$ = CreateRelativePath(GitHub_ProjectDir$, GitHub_RepoRoot$)

  If SaveProject(#True)
    SetGadgetText(GitHub_RepositoryGadget, GitHub_RepositoryName$)
    GitHub_RefreshStatus()
    GitHub_UpdateToolbarState()
    ProcedureReturn #True
  EndIf

  If RemoteChanged
    If RemoteAdded
      GitHub_RunGit("remote remove origin", SelectedRoot$, @Output)
    Else
      GitHub_RunGit("remote set-url origin " + GitHub_Quote(ExistingRemote$), SelectedRoot$, @Output)
    EndIf
  EndIf

  GitHub_RepoRoot$ = OldRoot$
  GitHub_RepoRelative$ = OldRelative$
  GitHub_RepositoryName$ = OldRepositoryName$
  GitHub_Remote$ = OldRemote$
  GitHub_Branch$ = OldBranch$
  GitHub_ConfigWarning$ = OldWarning$
  GitHub_AssociationDisabled = OldDisabled
  GitHub_AssociationConfigured = OldAssociationConfigured
  GitHub_AssociationPending = OldAssociationPending
  GitHub_UpdateToolbarState()
  GitHub_ManagerStatus("Die SpiderBasic-Projektdatei konnte nicht gespeichert werden.", #True)
  ProcedureReturn #False
EndProcedure

Procedure.i GitHub_RemoveAssociation()
  Protected OldName$, OldRemote$, OldRelative$, OldWarning$, OldBranch$, OldDisabled, OldAssociationConfigured

  OldName$ = GitHub_RepositoryName$
  OldRemote$ = GitHub_Remote$
  OldRelative$ = GitHub_RepoRelative$
  OldWarning$ = GitHub_ConfigWarning$
  OldBranch$ = GitHub_Branch$
  OldDisabled = GitHub_AssociationDisabled
  OldAssociationConfigured = GitHub_AssociationConfigured

  GitHub_RepositoryName$ = ""
  GitHub_Remote$ = ""
  GitHub_ConfigWarning$ = ""
  GitHub_AssociationDisabled = #True
  GitHub_AssociationConfigured = #False
  GitHub_AssociationPending = #False
  SetGadgetText(GitHub_RepositoryGadget, "")
  SetGadgetText(GitHub_RemoteGadget, "")

  If SaveProject(#True)
    GitHub_UpdateToolbarState()
    GitHub_RefreshStatus()
    GitHub_ManagerStatus("IDE-Zuordnung entfernt. Das lokale Repository und dessen Git-Remote wurden nicht verändert.")
    ProcedureReturn #True
  EndIf

  GitHub_RepositoryName$ = OldName$
  GitHub_Remote$ = OldRemote$
  GitHub_RepoRelative$ = OldRelative$
  GitHub_ConfigWarning$ = OldWarning$
  GitHub_Branch$ = OldBranch$
  GitHub_AssociationDisabled = OldDisabled
  GitHub_AssociationConfigured = OldAssociationConfigured
  SetGadgetText(GitHub_RepositoryGadget, OldName$)
  SetGadgetText(GitHub_RemoteGadget, OldRemote$)
  GitHub_RefreshStatus()
  GitHub_ManagerStatus("Die Zuordnung konnte nicht aus der Projektdatei entfernt werden.", #True)
  ProcedureReturn #False
EndProcedure

Procedure.i GitHub_DoInitialize(*Output.String)
  Protected SelectedRoot$, Branch$, Result

  SelectedRoot$ = Trim(GetGadgetText(GitHub_RootGadget))
  Branch$ = Trim(GetGadgetText(GitHub_BranchGadget))
  If SelectedRoot$ = "" Or FileSize(SelectedRoot$) <> -2
    *Output\s = "Der lokale Projektordner existiert nicht."
    ProcedureReturn #False
  EndIf

  If Branch$ = ""
    Branch$ = "main"
  EndIf
  Result = GitHub_RunGit("check-ref-format --branch " + GitHub_Quote(Branch$), SelectedRoot$, *Output)
  If Result <> 0
    *Output\s = "Der angegebene Branchname ist ungültig."
    ProcedureReturn #False
  EndIf

  If GitHub_RunGit("rev-parse --show-toplevel", SelectedRoot$, *Output) = 0
    *Output\s = "Der ausgewählte Ordner gehört bereits zu einem Git-Repository."
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("init", SelectedRoot$, *Output)
  If Result <> 0
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("symbolic-ref HEAD " + GitHub_Quote("refs/heads/" + Branch$), SelectedRoot$, *Output)
  If Result <> 0
    *Output\s = "Repository wurde initialisiert, aber der gewünschte Branch konnte nicht gesetzt werden: " + Trim(*Output\s)
    ProcedureReturn #False
  EndIf

  GitHub_RepoRoot$ = SelectedRoot$
  If GitHub_AssociationPending = #False
    GitHub_Branch$ = Branch$
  EndIf
  GitHub_RepositoryValid = #True
  GitHub_ActiveBranch$ = Branch$
  SetGadgetText(GitHub_BranchGadget, Branch$)
  *Output\s = "Lokales Repository wurde initialisiert."
  ProcedureReturn #True
EndProcedure

Procedure.i GitHub_DoSwitchBranch(*Output.String)
  Protected Branch$, Details.String, Result, CurrentBranch$

  Branch$ = Trim(GetGadgetText(GitHub_BranchGadget))
  If Branch$ = ""
    *Output\s = "Ein Branchname muss angegeben werden."
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("check-ref-format --branch " + GitHub_Quote(Branch$), GitHub_RepoRoot$, *Output)
  If Result <> 0
    *Output\s = "Der angegebene Branchname ist ungültig."
    ProcedureReturn #False
  EndIf

  If GitHub_EnsureSourcesSaved() = #False
    *Output\s = "Branchwechsel wegen ungespeicherter IDE-Änderungen abgebrochen."
    ProcedureReturn #False
  EndIf

  If GitHub_WorktreeClean(@Details) = #False
    *Output\s = "Ungesicherte Änderungen müssen vor einem Branchwechsel committet oder anderweitig gesichert werden:" + #NewLine + Details\s
    ProcedureReturn #False
  EndIf

  CurrentBranch$ = GitHub_CurrentBranch()
  If CurrentBranch$ = Branch$
    Result = 0
  ElseIf GitHub_RunGit("show-ref --verify --quiet " + GitHub_Quote("refs/heads/" + Branch$), GitHub_RepoRoot$, @Details) = 0
    Result = GitHub_RunGit("switch --no-guess " + GitHub_Quote(Branch$), GitHub_RepoRoot$, *Output)
  ElseIf GitHub_AssociationPending = #False And GitHub_RemoteValid And GitHub_OriginMatches(@Details)
    Result = GitHub_RunGit("fetch origin " + GitHub_Quote(Branch$), GitHub_RepoRoot$, *Output)
    If Result = 0
      Result = GitHub_RunGit("switch --track -c " + GitHub_Quote(Branch$) + " " +
                             GitHub_Quote("origin/" + Branch$), GitHub_RepoRoot$, *Output)
    EndIf
  Else
    *Output\s = "Der Branch existiert nicht lokal. Speichere zuerst eine gültige Remote-Zuordnung oder verwende einen lokalen Branch."
    ProcedureReturn #False
  EndIf
  If Result <> 0
    ProcedureReturn #False
  EndIf

  If GitHub_AssociationPending = #False
    GitHub_Branch$ = Branch$
    If GitHub_Remote$ <> "" And SaveProject(#True) = #False
      *Output\s = "Branch wurde gewechselt, aber die Projektdatei konnte nicht gespeichert werden."
      GitHub_UpdateToolbarState()
      ProcedureReturn #False
    EndIf
  EndIf

  GitHub_UpdateToolbarState()
  *Output\s = "Aktiver Branch wurde auf '" + Branch$ + "' gewechselt."
  ProcedureReturn #True
EndProcedure

Procedure.i GitHub_DoCommit(*Output.String)
  Protected Message$, Details.String, Result, CurrentBranch$

  If GitHub_CheckRepository() = #False
    *Output\s = "Das lokale Repository ist nicht verfügbar."
    ProcedureReturn -1
  EndIf

  CurrentBranch$ = GitHub_CurrentBranch()
  If GitHub_Branch$ <> "" And CurrentBranch$ <> GitHub_Branch$
    *Output\s = "Der aktive Branch weicht vom bevorzugten Branch ab. Wechsle zuerst den Branch oder passe die Zuordnung an."
    ProcedureReturn -2
  EndIf

  Message$ = Trim(GetGadgetText(GitHub_CommitMessageGadget))
  If Message$ = ""
    *Output\s = "Eine Commit-Nachricht muss angegeben werden."
    ProcedureReturn -3
  EndIf

  Result = GitHub_RunGit("status --porcelain", GitHub_RepoRoot$, @Details)
  If Result <> 0
    *Output\s = "Repository-Status konnte nicht gelesen werden: " + Trim(Details\s)
    ProcedureReturn Result
  EndIf
  If Trim(Details\s) = ""
    *Output\s = "Es gibt keine Änderungen zu committen."
    ProcedureReturn -4
  EndIf

  Result = GitHub_RunGit("add --all", GitHub_RepoRoot$, *Output)
  If Result <> 0
    ProcedureReturn Result
  EndIf

  Result = GitHub_RunGit("commit -m " + GitHub_Quote(Message$), GitHub_RepoRoot$, *Output)
  If Result = 0
    SetGadgetText(GitHub_CommitMessageGadget, "")
    GitHub_RefreshStatus()
  EndIf
  ProcedureReturn Result
EndProcedure

Procedure.i GitHub_DoFetch(*Output.String)
  If GitHub_Remote$ = "" Or GitHub_Branch$ = "" Or GitHub_CheckRepository() = #False
    *Output\s = "Repository-Zuordnung fehlt oder das lokale Repository ist nicht verfügbar."
    ProcedureReturn -1
  EndIf
  If GitHub_OriginMatches(*Output) = #False
    ProcedureReturn -2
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

  If GitHub_EnsureSourcesSaved() = #False
    *Output\s = "Pull wegen ungespeicherter IDE-Änderungen abgebrochen."
    ProcedureReturn -3
  EndIf

  If GitHub_OriginMatches(*Output) = #False
    ProcedureReturn -4
  EndIf

  If GitHub_WorktreeClean(@Details) = #False
    *Output\s = "Lokale Änderungen vorhanden. Pull wurde zum Schutz der Dateien abgebrochen:" + #NewLine + Details\s
    ProcedureReturn -5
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

  If GitHub_OriginMatches(*Output) = #False
    ProcedureReturn -3
  EndIf

  If GitHub_WorktreeClean(@Details) = #False
    *Output\s = "Lokale Änderungen müssen zuerst gezielt committet werden:" + #NewLine + Details\s
    ProcedureReturn -4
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
    GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + " – " + Action$ + ": erfolgreich"
  Else
    GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + " – " + Action$ + ": fehlgeschlagen"
  EndIf

  If Trim(Output\s) = ""
    If Result = 0
      Output\s = "Git-Vorgang wurde erfolgreich beendet."
    Else
      Output\s = "Git konnte den Vorgang nicht erfolgreich ausführen. Fehlercode: " + Str(Result)
    EndIf
  EndIf

  GitHub_RefreshStatus()
  If Result = 0
    GitHub_ManagerStatus(Action$ + " erfolgreich. " + Trim(Output\s))
  Else
    GitHub_ManagerStatus(Action$ + " fehlgeschlagen: " + Trim(Output\s), #True)
  EndIf
EndProcedure

Procedure GitHub_Synchronize()
  Protected Output.String, Details.String, Result

  If IsProject = 0 Or ProjectFile$ = ""
    MessageRequester("GitHub", "Bitte zuerst ein SpiderBasic-Projekt öffnen.", #FLAG_Info)
    ProcedureReturn
  EndIf

  If GitHub_RequireGit() = #False
    ProcedureReturn
  EndIf

  If GitHub_Remote$ = "" Or GitHub_RepoRoot$ = ""
    GitHub_OpenManager()
    ProcedureReturn
  EndIf

  GitHub_UpdateToolbarState()
  If GitHub_SyncEnabled = #False
    GitHub_ShowActionError("GitHub", "Synchronisation", "Repository, Remote oder Branchzuordnung ist nicht synchronisierbar. Bitte die Verwaltung prüfen.")
    ProcedureReturn
  EndIf

  If GitHub_EnsureSourcesSaved() = #False
    GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + " – Synchronisation wegen ungespeicherter IDE-Änderungen abgebrochen"
    If GitHub_ManagerWindow And IsWindow(GitHub_ManagerWindow)
      GitHub_RefreshStatus()
      GitHub_ManagerStatus("Synchronisation wegen ungespeicherter IDE-Änderungen abgebrochen.", #True)
    EndIf
    ProcedureReturn
  EndIf

  If GitHub_WorktreeClean(@Details) = #False
    GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + " – Synchronisation abgebrochen: lokale Änderungen"
    GitHub_ShowActionError("GitHub", "Synchronisation", "Lokale Änderungen müssen vor dem Synchronisieren gesichert oder committet werden:" + #NewLine + Details\s)
    If GitHub_ManagerWindow And IsWindow(GitHub_ManagerWindow)
      GitHub_RefreshStatus()
      GitHub_ManagerStatus("Synchronisation wegen lokaler Änderungen abgebrochen.", #True)
    EndIf
    ProcedureReturn
  EndIf

  Result = GitHub_DoFetch(@Output)
  If Result <> 0
    GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + " – Fetch fehlgeschlagen"
    GitHub_RefreshStatus()
    GitHub_ShowActionError("GitHub", "Fetch", Output\s)
    ProcedureReturn
  EndIf

  Result = GitHub_DoPull(@Output)
  If Result <> 0
    GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + " – Synchronisation fehlgeschlagen"
    GitHub_RefreshStatus()
    GitHub_ShowActionError("GitHub", "Synchronisation", Output\s)
    ProcedureReturn
  EndIf

  Result = GitHub_DoPush(@Output)
  If Result <> 0
    GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + " – Pull erfolgreich, Push fehlgeschlagen"
    GitHub_RefreshStatus()
    If GitHub_ManagerWindow And IsWindow(GitHub_ManagerWindow)
      GitHub_ManagerStatus("Pull erfolgreich, Push fehlgeschlagen: " + Trim(Output\s), #True)
    EndIf
    GitHub_ShowActionError("GitHub", "Push", Output\s)
    ProcedureReturn
  EndIf

  GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + " – Synchronisation erfolgreich"
  GitHub_RefreshStatus()
  MessageRequester("GitHub", "Synchronisation erfolgreich.", #FLAG_Info)
EndProcedure

Procedure GitHub_OpenManagerFolder()
  Protected Selected$, SavedRoot$, Output.String, Result, IsRepository

  Selected$ = PathRequester("Lokales Git-Arbeitsverzeichnis auswählen", GetGadgetText(GitHub_RootGadget))
  If Selected$ <> ""
    SavedRoot$ = GitHub_ProjectDir$
    If GitHub_RepoRelative$ <> ""
      If Mid(GitHub_RepoRelative$, 2, 1) = ":" Or Left(GitHub_RepoRelative$, 2) = "\\" Or Left(GitHub_RepoRelative$, 1) = "/"
        SavedRoot$ = GitHub_RepoRelative$
      Else
        SavedRoot$ + GitHub_RepoRelative$
      EndIf
    EndIf
    If FileSize(SavedRoot$) = -2 And
       GitHub_RunGit("rev-parse --show-toplevel", SavedRoot$, @Output) = 0 And Trim(Output\s) <> ""
      SavedRoot$ = Trim(Output\s)
    EndIf

    SetGadgetText(GitHub_RootGadget, Selected$)
    GitHub_RepoRoot$ = Selected$
    GitHub_ConfigWarning$ = ""

    Result = GitHub_RunGit("rev-parse --show-toplevel", Selected$, @Output)
    If Result = 0 And Trim(Output\s) <> ""
      IsRepository = #True
      GitHub_RepoRoot$ = Trim(Output\s)
      SetGadgetText(GitHub_RootGadget, GitHub_RepoRoot$)
      GitHub_AssociationPending = Bool(LCase(SavedRoot$) <> LCase(GitHub_RepoRoot$))
      If GitHub_AssociationPending
        SetGadgetText(GitHub_RemoteGadget, "")
        SetGadgetText(GitHub_RepositoryGadget, "")
      EndIf

      GitHub_ActiveBranch$ = GitHub_CurrentBranch()
      If GitHub_ActiveBranch$ <> ""
        SetGadgetText(GitHub_BranchGadget, GitHub_ActiveBranch$)
      EndIf

      If GitHub_RunGit("remote get-url origin", GitHub_RepoRoot$, @Output) = 0
        If GitHub_RemoteIsSafe(Trim(Output\s))
          SetGadgetText(GitHub_RemoteGadget, Trim(Output\s))
          SetGadgetText(GitHub_RepositoryGadget, GitHub_RepositoryNameFromRemote(Trim(Output\s)))
        Else
          GitHub_ConfigWarning$ = "Das origin-Remote enthält möglicherweise Zugangsdaten und wurde nicht übernommen."
          SetGadgetText(GitHub_RemoteGadget, "")
          SetGadgetText(GitHub_RepositoryGadget, "")
        EndIf
      EndIf

      GitHub_ManagerStatus("Lokales Repository erkannt.")
    Else
      GitHub_AssociationPending = Bool(LCase(SavedRoot$) <> LCase(Selected$))
      If GitHub_AssociationPending
        SetGadgetText(GitHub_RemoteGadget, "")
        SetGadgetText(GitHub_RepositoryGadget, "")
      EndIf
    EndIf

    GitHub_RefreshStatus()
    If IsRepository = #False
      GitHub_ManagerStatus("Der ausgewählte Ordner ist kein Git-Repository.", #True)
    EndIf
  EndIf
EndProcedure

Procedure.i GitHub_HandleEvent(EventID)
  Protected Output.String, Result

  If GitHub_ManagerWindow = 0 Or IsWindow(GitHub_ManagerWindow) = 0 Or EventWindow() <> GitHub_ManagerWindow
    ProcedureReturn #False
  EndIf

  Select EventID
    Case #PB_Event_CloseWindow
      GitHub_CloseManager()
      ProcedureReturn #True

    Case #PB_Event_Gadget
      Select EventGadget()
        Case GitHub_BrowseButton
          GitHub_OpenManagerFolder()
        Case GitHub_InitButton
          Result = GitHub_DoInitialize(@Output)
          GitHub_RefreshStatus()
          If Result = #True
            GitHub_ManagerStatus(Trim(Output\s))
          Else
            If Trim(Output\s) = ""
              Output\s = "Repository konnte nicht initialisiert werden."
            EndIf
            GitHub_ManagerStatus(Trim(Output\s), #True)
          EndIf
        Case GitHub_SaveButton
          GitHub_SaveAssociation()
        Case GitHub_RemoveButton
          GitHub_RemoveAssociation()
        Case GitHub_SwitchBranchButton
          Result = GitHub_DoSwitchBranch(@Output)
          GitHub_RefreshStatus()
          If Result = #True
            GitHub_ManagerStatus(Trim(Output\s))
          Else
            If Trim(Output\s) = ""
              Output\s = "Branch konnte nicht gewechselt werden."
            EndIf
            GitHub_ManagerStatus(Trim(Output\s), #True)
          EndIf
        Case GitHub_RefreshButton
          GitHub_RefreshStatus()
        Case GitHub_CommitButton
          Result = GitHub_DoCommit(@Output)
          GitHub_RefreshStatus()
          If Result = 0
            GitHub_ManagerStatus("Commit erfolgreich. " + Trim(Output\s))
          Else
            If Trim(Output\s) = ""
              Output\s = "Git konnte den Commit nicht erstellen. Fehlercode: " + Str(Result)
            EndIf
            GitHub_ManagerStatus("Commit fehlgeschlagen: " + Trim(Output\s), #True)
          EndIf
        Case GitHub_FetchButton
          GitHub_ManagerAction("Fetch")
        Case GitHub_PullButton
          GitHub_ManagerAction("Pull")
        Case GitHub_PushButton
          GitHub_ManagerAction("Push")
        Case GitHub_CloseButton
          GitHub_CloseManager()
      EndSelect
      ProcedureReturn #True
  EndSelect

  ProcedureReturn #False
EndProcedure

CompilerEndIf
