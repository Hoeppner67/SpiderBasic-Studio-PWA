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
Global NewList GitHub_ActivityLog.s()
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
Global GitHub_AccountGadget
Global GitHub_AccountSaveButton
Global GitHub_RemoteGadget
Global GitHub_BranchGadget
Global GitHub_StatusGadget
Global GitHub_StatusDetailsGadget
Global GitHub_ChangedFilesGadget
Global GitHub_IgnoreButton
Global GitHub_DiffGadget
Global GitHub_FileListError$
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
Global GitHub_FetchRecommendedButton
Global GitHub_PullRecommendedButton
Global GitHub_PushRecommendedButton
Global GitHub_FetchedCommit$
Global GitHub_FetchedRoot$
Global GitHub_FetchedRemote$
Global GitHub_FetchedBranch$
Global GitHub_Ahead
Global GitHub_Behind
Global GitHub_ComparisonError$
Global GitHub_CloseButton
Structure GitHub_ChangedFile
  Status.s
  Path.s
  OriginalPath.s
EndStructure
Structure GitHub_RawOutput
  *Data
  Size.i
EndStructure
Global NewList GitHub_ChangedFiles.GitHub_ChangedFile()
#GitHub_DiffStyleRemoved = 5
#GitHub_DiffStyleAdded = 6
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

Procedure.s GitHub_NormalizePath(Path$)
  Protected PreviousLength

  Repeat
    PreviousLength = Len(Path$)
    Path$ = Trim(Trim(Trim(Trim(Path$), Chr(9)), Chr(10)), Chr(13))
  Until Len(Path$) = PreviousLength
  CompilerIf #CompileWindows
    Path$ = ReplaceString(Path$, "/", Chr(92))
  CompilerEndIf
  ProcedureReturn Path$
EndProcedure

Procedure.s GitHub_RelativeRoot(ProjectDir$, RepoRoot$)
  ProcedureReturn GitHub_NormalizePath(CreateRelativePath(ProjectDir$, RepoRoot$ + #Separator))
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

Procedure.s GitHub_UpdateRepositoryName()
  Protected Remote$, RepositoryName$

  Remote$ = Trim(GetGadgetText(GitHub_RemoteGadget))
  If GitHub_RemoteIsSafe(Remote$)
    RepositoryName$ = GitHub_RepositoryNameFromRemote(Remote$)
    If GitHub_RepositoryNameIsValid(RepositoryName$)
      SetGadgetText(GitHub_RepositoryGadget, RepositoryName$)
      ProcedureReturn RepositoryName$
    EndIf
  EndIf
  ProcedureReturn ""
EndProcedure

; Collect Git output and errors while retaining the process exit code.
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

    If Right(*Output\s, Len(#NewLine)) = #NewLine
      *Output\s = Left(*Output\s, Len(*Output\s) - Len(#NewLine))
    EndIf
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

  If GitHub_Initialized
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
    MessageRequester(Language("GitHub", "Title"),
                     Language("GitHub", "WindowsOnly"),
                     #FLAG_Info)
    ProcedureReturn #False
  EndIf

  GitHub_Initialize()
  If GitHub_GitExe$ = ""
    If MessageRequester(Language("GitHub", "Title"),
                        Language("GitHub", "GitNotFoundPrompt"),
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
    *Output\s = Language("GitHub", "GitUnavailable")
    ProcedureReturn -1000
  EndIf
  If GitHub_OperationActive
    *Output\s = Language("GitHub", "OperationInProgress")
    ProcedureReturn -1003
  EndIf

  GitHub_OperationActive = #True
  Result = GitHub_RunProcess(GitHub_GitExe$, Parameters$, Directory$, *Output)
  GitHub_OperationActive = #False
  ProcedureReturn Result
EndProcedure

Procedure.i GitHub_AccountIsValid(Account$)
  Protected Index, Code
  If Account$ = "" : ProcedureReturn #True : EndIf
  If Len(Account$) > 39 Or Left(Account$, 1) = "-" Or Right(Account$, 1) = "-" Or FindString(Account$, "--")
    ProcedureReturn #False
  EndIf
  For Index = 1 To Len(Account$)
    Code = Asc(Mid(Account$, Index, 1))
    If Not ((Code >= 65 And Code <= 90) Or (Code >= 97 And Code <= 122) Or
            (Code >= 48 And Code <= 57) Or Code = 45)
      ProcedureReturn #False
    EndIf
  Next
  ProcedureReturn #True
EndProcedure

Procedure.i GitHub_ReadAccount(Directory$, *Output.String)
  Protected Result
  Result = GitHub_RunGit("config --local --get credential.https://github.com.username", Directory$, *Output)
  If Result = 1 And Trim(*Output\s) = ""
    *Output\s = ""
    ProcedureReturn 0
  EndIf
  ProcedureReturn Result
EndProcedure

Procedure.i GitHub_WriteAccount(Directory$, Account$, *Output.String)
  Protected Result
  If GitHub_AccountIsValid(Account$) = #False
    *Output\s = Language("GitHub", "AccountInvalid")
    ProcedureReturn -1
  EndIf
  If Account$ <> ""
    ProcedureReturn GitHub_RunGit("config --local --replace-all credential.https://github.com.username " +
                                  GitHub_Quote(Account$), Directory$, *Output)
  EndIf
  Result = GitHub_RunGit("config --local --unset-all credential.https://github.com.username", Directory$, *Output)
  If Result = 5 And Trim(*Output\s) = ""
    ProcedureReturn 0
  EndIf
  ProcedureReturn Result
EndProcedure

; Git's NUL-delimited status output must be read as bytes, not text lines.
Procedure.i GitHub_RunGitRaw(Parameters$, *Output.GitHub_RawOutput, *Error.String)
  Protected Program, Result, Available, Count, Line$, *Chunk, SizeLimit = 8 * 1024 * 1024
  *Output\Data = 0
  *Output\Size = 0
  *Error\s = ""
  If GitHub_GitExe$ = "" Or GitHub_OperationActive
    *Error\s = Language("GitHub", "GitUnavailable")
    ProcedureReturn -1000
  EndIf
  *Output\Data = AllocateMemory(SizeLimit + 1)
  *Chunk = AllocateMemory(8192)
  If *Output\Data = 0 Or *Chunk = 0
    If *Output\Data : FreeMemory(*Output\Data) : *Output\Data = 0 : EndIf
    If *Chunk : FreeMemory(*Chunk) : EndIf
    *Error\s = Language("GitHub", "PreviewMemoryError")
    ProcedureReturn -1004
  EndIf

  GitHub_OperationActive = #True
  Program = RunProgram(GitHub_GitExe$, "--no-pager " + Parameters$, GitHub_RepoRoot$,
                       #PB_Program_Open | #PB_Program_Read | #PB_Program_Error | #PB_Program_Hide | #PB_Program_UTF8)
  If Program = 0
    *Error\s = Language("GitHub", "GenericGitFailure")
    Result = -1001
  Else
    While ProgramRunning(Program) Or AvailableProgramOutput(Program)
      Available = AvailableProgramOutput(Program)
      While Available > 0
        Count = ReadProgramData(Program, *Chunk, Min(Available, 8192))
        If Count <= 0 : Break : EndIf
        If *Output\Size + Count > SizeLimit
          *Error\s = Language("GitHub", "PreviewTooLarge")
          KillProgram(Program)
          Result = -1005
          Break
        EndIf
        CopyMemory(*Chunk, *Output\Data + *Output\Size, Count)
        *Output\Size + Count
        Available = AvailableProgramOutput(Program)
      Wend
      If Result = -1005 : Break : EndIf
      Line$ = ReadProgramError(Program)
      If Line$ <> "" : *Error\s + Line$ + #NewLine : EndIf
      Delay(10)
    Wend
    If Result <> -1005
      Repeat
        Line$ = ReadProgramError(Program)
        If Line$ <> "" : *Error\s + Line$ + #NewLine : EndIf
      Until Line$ = ""
      Result = ProgramExitCode(Program)
    EndIf
    CloseProgram(Program)
  EndIf
  GitHub_OperationActive = #False
  FreeMemory(*Chunk)
  If Result < 0
    FreeMemory(*Output\Data)
    *Output\Data = 0
    *Output\Size = 0
  EndIf
  ProcedureReturn Result
EndProcedure

Procedure.s GitHub_DisplayPath(Path$)
  Path$ = ReplaceString(Path$, #TAB$, "\t")
  Path$ = ReplaceString(Path$, #CR$, "\r")
  ProcedureReturn ReplaceString(Path$, #LF$, "\n")
EndProcedure

Procedure.s GitHub_IgnorePattern(Path$)
  Protected Index, Character$, Pattern$ = "/"
  If Path$ = "" Or Left(Path$, 1) = "/" Or FindString(Path$, Chr(10)) Or
     FindString(Path$, Chr(13)) Or FindString(Path$, "\")
    ProcedureReturn ""
  EndIf
  For Index = 1 To Len(Path$)
    Character$ = Mid(Path$, Index, 1)
    If FindString("*?[] ", Character$)
      Pattern$ + "\"
    EndIf
    Pattern$ + Character$
  Next
  ProcedureReturn Pattern$
EndProcedure

Declare FindSourceFile(FileName$)

Procedure.i GitHub_AppendIgnore(Directory$, Path$, *Output.String)
  Protected Pattern$, File$, File, Length.q, LastByte, PreviousByte, Byte, Prefix$, Text$, NewLine$ = #LF$
  Pattern$ = GitHub_IgnorePattern(Path$)
  If Pattern$ = ""
    *Output\s = Language("GitHub", "IgnoreInvalidPath")
    ProcedureReturn #False
  EndIf
  File$ = Directory$ + #Separator + ".gitignore"
  If FindSourceFile(File$)
    *Output\s = Language("GitHub", "IgnoreCloseEditor")
    ProcedureReturn #False
  EndIf
  CompilerIf #CompileWindows
    If FileSize(File$) <> -1 And (GetFileAttributes_(File$) & #FILE_ATTRIBUTE_REPARSE_POINT)
      *Output\s = Language("GitHub", "IgnoreWriteFailed")
      ProcedureReturn #False
    EndIf
  CompilerEndIf
  File = OpenFile(#PB_Any, File$, #PB_UTF8 | #PB_File_NoBuffering)
  If File = 0
    *Output\s = Language("GitHub", "IgnoreWriteFailed")
    ProcedureReturn #False
  EndIf
  Length = Lof(File)
  If Length >= 2
    If (ReadByte(File) & $FF) = $FF And (ReadByte(File) & $FF) = $FE
      CloseFile(File)
      *Output\s = Language("GitHub", "IgnoreEncoding")
      ProcedureReturn #False
    EndIf
    FileSeek(File, 0)
    If (ReadByte(File) & $FF) = $FE And (ReadByte(File) & $FF) = $FF
      CloseFile(File)
      *Output\s = Language("GitHub", "IgnoreEncoding")
      ProcedureReturn #False
    EndIf
  EndIf
  FileSeek(File, 0)
  If Length >= 3 And (ReadByte(File) & $FF) = $EF And (ReadByte(File) & $FF) = $BB And (ReadByte(File) & $FF) = $BF
    FileSeek(File, 3)
  Else
    FileSeek(File, 0)
  EndIf
  While Eof(File) = 0
    If ReadString(File, #PB_UTF8) = Pattern$
      CloseFile(File)
      *Output\s = ""
      ProcedureReturn 2
    EndIf
  Wend
  If Length > 0
    FileSeek(File, 0)
    While Loc(File) < Length
      Byte = ReadByte(File) & $FF
      If Byte = 10
        If PreviousByte = 13 : NewLine$ = #CRLF$ : EndIf
        Break
      EndIf
      PreviousByte = Byte
    Wend
    FileSeek(File, Length - 1)
    LastByte = ReadByte(File) & $FF
    If LastByte <> 10 : Prefix$ = NewLine$ : EndIf
  EndIf
  FileSeek(File, Length)
  Text$ = Prefix$ + Pattern$ + NewLine$
  If WriteString(File, Text$, #PB_UTF8) = 0
    CloseFile(File)
    *Output\s = Language("GitHub", "IgnoreWriteFailed")
    ProcedureReturn #False
  EndIf
  CloseFile(File)
  *Output\s = ""
  ProcedureReturn #True
EndProcedure

Procedure.i GitHub_ParseChangedFiles(*Raw.GitHub_RawOutput)
  Protected Offset, Start, Record$, Original$
  ClearList(GitHub_ChangedFiles())
  While Offset < *Raw\Size
    Start = Offset
    While Offset < *Raw\Size And PeekA(*Raw\Data + Offset) <> 0 : Offset + 1 : Wend
    If Offset >= *Raw\Size : ClearList(GitHub_ChangedFiles()) : ProcedureReturn #False : EndIf
    Record$ = PeekS(*Raw\Data + Start, -1, #PB_UTF8)
    Offset + 1
    If Len(Record$) < 4 Or Mid(Record$, 3, 1) <> " "
      ClearList(GitHub_ChangedFiles())
      ProcedureReturn #False
    EndIf
    Original$ = ""
    If FindString(Left(Record$, 2), "R") Or FindString(Left(Record$, 2), "C")
      Start = Offset
      While Offset < *Raw\Size And PeekA(*Raw\Data + Offset) <> 0 : Offset + 1 : Wend
      If Offset >= *Raw\Size : ClearList(GitHub_ChangedFiles()) : ProcedureReturn #False : EndIf
      Original$ = PeekS(*Raw\Data + Start, -1, #PB_UTF8)
      Offset + 1
    EndIf
    AddElement(GitHub_ChangedFiles())
    GitHub_ChangedFiles()\Status = Left(Record$, 2)
    GitHub_ChangedFiles()\Path = Mid(Record$, 4)
    GitHub_ChangedFiles()\OriginalPath = Original$
  Wend
  ProcedureReturn #True
EndProcedure

Procedure.i GitHub_BuildDiffPreview(*Entry.GitHub_ChangedFile, *Output.String)
  Protected Raw.GitHub_RawOutput, Error.String
  Protected Params$, Text$, Result, Part, PathArgs$
  *Output\s = ""
  PathArgs$ = GitHub_Quote(*Entry\Path)
  If *Entry\OriginalPath <> "" : PathArgs$ + " " + GitHub_Quote(*Entry\OriginalPath) : EndIf

  For Part = 0 To 1
    If *Entry\Status = "??"
      If Part = 1 : Break : EndIf
      Params$ = "diff --no-index --no-ext-diff --no-textconv --no-color -- " + GitHub_Quote("/dev/null") + " " + GitHub_Quote(*Entry\Path)
    ElseIf Part = 0
      Params$ = "--literal-pathspecs diff --cached --no-ext-diff --no-textconv --no-color -- " + PathArgs$
    Else
      Params$ = "--literal-pathspecs diff --no-ext-diff --no-textconv --no-color -- " + PathArgs$
    EndIf
    Result = GitHub_RunGitRaw(Params$, @Raw, @Error)
    If Result <> 0 And Not (*Entry\Status = "??" And Result = 1)
      If Raw\Data : FreeMemory(Raw\Data) : EndIf
      If Trim(Error\s) = "" : Error\s = Language("GitHub", "GenericGitFailure") : EndIf
      *Output\s = LanguagePattern("GitHub", "DiffReadFailed", "%OUTPUT%", Trim(Error\s))
      ProcedureReturn #False
    EndIf
    If Raw\Size > 0
      If Part = 0 And *Entry\Status <> "??"
        Text$ + Language("GitHub", "StagedDiff") + #NewLine
      Else
        Text$ + Language("GitHub", "WorkingDiff") + #NewLine
      EndIf
      Text$ + PeekS(Raw\Data, -1, #PB_UTF8) + #NewLine
    EndIf
    If Raw\Data : FreeMemory(Raw\Data) : EndIf
  Next
  If Text$ = "" : Text$ = Language("GitHub", "NoDiffAvailable") : EndIf
  *Output\s = Text$
  ProcedureReturn #True
EndProcedure

Procedure GitHub_ConfigureDiffPreview()
  Protected Background, AddedForeground, AddedBackground, RemovedForeground, RemovedBackground

  Background = Colors(#COLOR_GlobalBackground)\DisplayValue
  If Red(Background) + Green(Background) + Blue(Background) > 382
    AddedForeground = RGB(0, 120, 0)
    AddedBackground = RGB(230, 248, 230)
    RemovedForeground = RGB(180, 0, 0)
    RemovedBackground = RGB(255, 235, 235)
  Else
    AddedForeground = RGB(110, 220, 130)
    AddedBackground = RGB(25, 65, 35)
    RemovedForeground = RGB(255, 120, 120)
    RemovedBackground = RGB(75, 35, 35)
  EndIf

  ScintillaSendMessage(GitHub_DiffGadget, #SCI_STYLESETFONT, #STYLE_DEFAULT, ToAscii(EditorFontName$))
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_STYLESETSIZE, #STYLE_DEFAULT, EditorFontSize)
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_STYLESETBACK, #STYLE_DEFAULT, Background)
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_STYLESETFORE, #STYLE_DEFAULT, Colors(#COLOR_NormalText)\DisplayValue)
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_STYLECLEARALL, 0, 0)
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_STYLESETFORE, #GitHub_DiffStyleAdded, AddedForeground)
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_STYLESETBACK, #GitHub_DiffStyleAdded, AddedBackground)
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_STYLESETEOLFILLED, #GitHub_DiffStyleAdded, #True)
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_STYLESETFORE, #GitHub_DiffStyleRemoved, RemovedForeground)
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_STYLESETBACK, #GitHub_DiffStyleRemoved, RemovedBackground)
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_STYLESETEOLFILLED, #GitHub_DiffStyleRemoved, #True)
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_SETWRAPMODE, 1, 0)
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_SETREADONLY, 1, 0)
EndProcedure

; ScintillaGadget does not support SetGadgetText(): pass UTF-8 directly and style the lines here.
Procedure GitHub_SetDiffText(Text$)
  Protected *Buffer, Line, LineCount, Position, Character, Style, InHunk

  *Buffer = UTF8(Text$)
  If *Buffer = 0 : ProcedureReturn : EndIf
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_SETREADONLY, 0, 0)
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_SETTEXT, 0, *Buffer)
  FreeMemory(*Buffer)

  LineCount = ScintillaSendMessage(GitHub_DiffGadget, #SCI_GETLINECOUNT, 0, 0)
  For Line = 0 To LineCount - 1
    Position = ScintillaSendMessage(GitHub_DiffGadget, #SCI_POSITIONFROMLINE, Line, 0)
    Character = ScintillaSendMessage(GitHub_DiffGadget, #SCI_GETCHARAT, Position, 0)
    Style = 0
    ; Only lines inside a hunk are changes; "+++" and "---" file headers precede the first "@@".
    Select Character
      Case '@'
        InHunk = #True
      Case 'd'
        InHunk = #False
      Case '+'
        If InHunk : Style = #GitHub_DiffStyleAdded : EndIf
      Case '-'
        If InHunk : Style = #GitHub_DiffStyleRemoved : EndIf
    EndSelect
    ScintillaSendMessage(GitHub_DiffGadget, #SCI_STARTSTYLING, Position, $FF)
    ScintillaSendMessage(GitHub_DiffGadget, #SCI_SETSTYLING,
                         ScintillaSendMessage(GitHub_DiffGadget, #SCI_LINELENGTH, Line, 0), Style)
  Next
  ScintillaSendMessage(GitHub_DiffGadget, #SCI_SETREADONLY, 1, 0)
EndProcedure

Procedure GitHub_UpdateDiffPreview()
  Protected Item, *Entry.GitHub_ChangedFile, Output.String
  If IsGadget(GitHub_ChangedFilesGadget) = 0 Or IsGadget(GitHub_DiffGadget) = 0 : ProcedureReturn : EndIf
  Item = GetGadgetState(GitHub_ChangedFilesGadget)
  If Item < 0 : GitHub_SetDiffText("") : ProcedureReturn : EndIf
  *Entry = GetGadgetItemData(GitHub_ChangedFilesGadget, Item)
  If *Entry = 0 : GitHub_SetDiffText("") : ProcedureReturn : EndIf
  GitHub_BuildDiffPreview(*Entry, @Output)
  GitHub_SetDiffText(Output\s)
EndProcedure

Procedure GitHub_RefreshChangedFiles()
  Protected Raw.GitHub_RawOutput, Error.String, Result, Index, Display$
  Protected *Entry.GitHub_ChangedFile
  NewList UncheckedFiles.GitHub_ChangedFile()
  If IsGadget(GitHub_ChangedFilesGadget) = 0 : ProcedureReturn : EndIf
  For Index = 0 To CountGadgetItems(GitHub_ChangedFilesGadget) - 1
    If (GetGadgetItemState(GitHub_ChangedFilesGadget, Index) & #PB_ListIcon_Checked) = 0
      *Entry = GetGadgetItemData(GitHub_ChangedFilesGadget, Index)
      If *Entry
        AddElement(UncheckedFiles())
        UncheckedFiles()\Path = *Entry\Path
        UncheckedFiles()\OriginalPath = *Entry\OriginalPath
      EndIf
    EndIf
  Next
  ClearGadgetItems(GitHub_ChangedFilesGadget)
  ClearList(GitHub_ChangedFiles())
  GitHub_FileListError$ = ""
  GitHub_SetDiffText("")
  If GitHub_RepositoryValid = #False : ProcedureReturn : EndIf
  Result = GitHub_RunGitRaw("--no-optional-locks -c core.quotepath=false status --porcelain=v1 -z --untracked-files=all", @Raw, @Error)
  If Result = 0 And GitHub_ParseChangedFiles(@Raw) = #False
    Error\s = Language("GitHub", "InvalidStatusOutput")
    Result = -1
  EndIf
  If Raw\Data : FreeMemory(Raw\Data) : EndIf
  If Result <> 0
    If Trim(Error\s) = "" : Error\s = Language("GitHub", "GenericGitFailure") : EndIf
    GitHub_FileListError$ = LanguagePattern("GitHub", "StatusReadFailed", "%OUTPUT%", Trim(Error\s))
    GitHub_SetDiffText(GitHub_FileListError$)
    ProcedureReturn
  EndIf
  Index = 0
  ForEach GitHub_ChangedFiles()
    Display$ = GitHub_DisplayPath(GitHub_ChangedFiles()\Path)
    If GitHub_ChangedFiles()\OriginalPath <> ""
      Display$ = GitHub_DisplayPath(GitHub_ChangedFiles()\OriginalPath) + " -> " + Display$
    EndIf
    AddGadgetItem(GitHub_ChangedFilesGadget, -1, GitHub_ChangedFiles()\Status + #LF$ + Display$)
    SetGadgetItemData(GitHub_ChangedFilesGadget, Index, @GitHub_ChangedFiles())
    SetGadgetItemState(GitHub_ChangedFilesGadget, Index, #PB_ListIcon_Checked)
    ForEach UncheckedFiles()
      If GitHub_ChangedFiles()\Path = UncheckedFiles()\Path And
         GitHub_ChangedFiles()\OriginalPath = UncheckedFiles()\OriginalPath
        SetGadgetItemState(GitHub_ChangedFilesGadget, Index, 0)
        Break
      EndIf
    Next
    Index + 1
  Next
  If Index > 0
    SetGadgetState(GitHub_ChangedFilesGadget, 0)
    GitHub_UpdateDiffPreview()
  Else
    GitHub_SetDiffText(Language("GitHub", "WorkingTreeClean"))
  EndIf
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

  If MessageRequester(Language("GitHub", "Title"),
                      Language("GitHub", "SaveSourcesPrompt"),
                      #PB_MessageRequester_YesNo | #FLAG_Question) <> #PB_MessageRequester_Yes
    ProcedureReturn #False
  EndIf

  SaveAll()
  ForEach FileList()
    If @FileList() <> *ProjectInfo And GetSourceModified(@FileList())
      MessageRequester(Language("GitHub", "Title"),
                       Language("GitHub", "SaveSourcesFailed"),
                       #FLAG_Error)
      ProcedureReturn #False
    EndIf
  Next FileList()

  ProcedureReturn #True
EndProcedure

Procedure GitHub_ShowActionError(Title$, Action$, Output$)
  If Trim(Output$) = ""
    Output$ = Language("GitHub", "GenericGitFailure")
  EndIf
  MessageRequester(Title$,
                   LanguagePattern("GitHub", "ActionFailed", "%ACTION%", Action$) + #NewLine + #NewLine + Trim(Output$),
                   #FLAG_Error)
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

Procedure GitHub_LoadAccount()
  Protected Output.String, Result
  If IsGadget(GitHub_AccountGadget) = 0 : ProcedureReturn : EndIf
  SetGadgetText(GitHub_AccountGadget, "")
  If GitHub_RepositoryValid = #False : ProcedureReturn : EndIf
  Result = GitHub_ReadAccount(GitHub_RepoRoot$, @Output)
  If Result = 0
    SetGadgetText(GitHub_AccountGadget, Trim(Output\s))
  Else
    If Trim(Output\s) = "" : Output\s = LanguagePattern("GitHub", "GitOperationFailedCode", "%CODE%", Str(Result)) : EndIf
    GitHub_ManagerStatus(LanguagePattern("GitHub", "AccountReadFailed", "%OUTPUT%", Trim(Output\s)), #True)
  EndIf
EndProcedure

Procedure GitHub_SaveAccount()
  Protected Output.String, Result, Directory$, Account$
  Directory$ = GitHub_NormalizePath(GetGadgetText(GitHub_RootGadget))
  If GitHub_RepositoryValid = #False Or Directory$ = "" Or FileSize(Directory$) <> -2
    GitHub_ManagerStatus(Language("GitHub", "AccountRepositoryRequired"), #True)
    ProcedureReturn
  EndIf
  Result = GitHub_RunGit("rev-parse --show-toplevel", Directory$, @Output)
  If Result <> 0 Or LCase(GitHub_NormalizePath(Output\s)) <> LCase(GitHub_NormalizePath(GitHub_RepoRoot$))
    GitHub_ManagerStatus(Language("GitHub", "AccountRepositoryRequired"), #True)
    ProcedureReturn
  EndIf
  Account$ = Trim(GetGadgetText(GitHub_AccountGadget))
  If GitHub_AccountIsValid(Account$) = #False
    GitHub_ManagerStatus(Language("GitHub", "AccountInvalid"), #True)
    ProcedureReturn
  EndIf
  Result = GitHub_WriteAccount(GitHub_RepoRoot$, Account$, @Output)
  If Result <> 0
    If Trim(Output\s) = "" : Output\s = LanguagePattern("GitHub", "GitOperationFailedCode", "%CODE%", Str(Result)) : EndIf
    GitHub_ManagerStatus(LanguagePattern("GitHub", "AccountSaveFailed", "%OUTPUT%", Trim(Output\s)), #True)
  Else
    SetGadgetText(GitHub_AccountGadget, Account$)
    GitHub_ManagerStatus(Language("GitHub", "AccountSaved"))
  EndIf
EndProcedure

Procedure GitHub_RecordActivity(Action$, Result, Output$)
  Protected Entry$

  Entry$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date())
  If Result = 0
    Entry$ + LanguagePattern("GitHub", "LastActionSuccess", "%ACTION%", Action$)
  Else
    Entry$ + LanguagePattern("GitHub", "LastActionFailed", "%ACTION%", Action$)
  EndIf
  Output$ = Trim(Output$)
  If Output$ = ""
    If Result = 0
      Output$ = Language("GitHub", "GitOperationSucceeded")
    Else
      Output$ = LanguagePattern("GitHub", "GitOperationFailedCode", "%CODE%", Str(Result))
    EndIf
  EndIf

  LastElement(GitHub_ActivityLog())
  AddElement(GitHub_ActivityLog())
  GitHub_ActivityLog() = Entry$ + #NewLine + Output$
  If ListSize(GitHub_ActivityLog()) > 100
    FirstElement(GitHub_ActivityLog())
    DeleteElement(GitHub_ActivityLog())
  EndIf
EndProcedure

Procedure.s GitHub_ActivityText()
  Protected Text$

  If LastElement(GitHub_ActivityLog())
    Repeat
      Text$ + GitHub_ActivityLog() + #NewLine + #NewLine
    Until PreviousElement(GitHub_ActivityLog()) = 0
  EndIf
  ProcedureReturn Text$
EndProcedure

Procedure GitHub_ResetFetchState()
  GitHub_FetchedCommit$ = ""
  GitHub_FetchedRoot$ = ""
  GitHub_FetchedRemote$ = ""
  GitHub_FetchedBranch$ = ""
  GitHub_Ahead = 0
  GitHub_Behind = 0
  GitHub_ComparisonError$ = ""
EndProcedure

Procedure GitHub_UpdateComparison()
  Protected Output.String, Result, Counts$, Ahead$, Behind$

  GitHub_Ahead = 0
  GitHub_Behind = 0
  GitHub_ComparisonError$ = ""
  If GitHub_FetchedCommit$ = ""
    ProcedureReturn
  EndIf
  If GitHub_SyncEnabled = #False Or GitHub_RepoRoot$ <> GitHub_FetchedRoot$ Or
     GitHub_Remote$ <> GitHub_FetchedRemote$ Or GitHub_Branch$ <> GitHub_FetchedBranch$
    GitHub_ResetFetchState()
    ProcedureReturn
  EndIf

  Result = GitHub_RunGit("rev-list --left-right --count HEAD..." + GitHub_FetchedCommit$, GitHub_RepoRoot$, @Output)
  Counts$ = ReplaceString(Trim(Output\s), #TAB$, " ")
  Ahead$ = StringField(Counts$, 1, " ")
  Behind$ = StringField(Counts$, 2, " ")
  If Result <> 0 Or Ahead$ = "" Or Behind$ = "" Or StringField(Counts$, 3, " ") <> ""
    GitHub_ComparisonError$ = Trim(Output\s)
    If GitHub_ComparisonError$ = "" : GitHub_ComparisonError$ = Language("GitHub", "GenericGitFailure") : EndIf
    ProcedureReturn
  EndIf
  For Result = 1 To Len(Ahead$)
    If Asc(Mid(Ahead$, Result, 1)) < '0' Or Asc(Mid(Ahead$, Result, 1)) > '9'
      GitHub_ComparisonError$ = Counts$
      ProcedureReturn
    EndIf
  Next
  For Result = 1 To Len(Behind$)
    If Asc(Mid(Behind$, Result, 1)) < '0' Or Asc(Mid(Behind$, Result, 1)) > '9'
      GitHub_ComparisonError$ = Counts$
      ProcedureReturn
    EndIf
  Next
  GitHub_Ahead = Val(Ahead$)
  GitHub_Behind = Val(Behind$)
EndProcedure

Procedure GitHub_ShowRecommendedButton(Button, Highlight, Recommended, Label$)
  Protected Focused, Width, Height
  If IsGadget(Button) = 0 Or IsGadget(Highlight) = 0 : ProcedureReturn : EndIf
  Focused = GetActiveGadget()
  HideGadget(Button, Recommended)
  HideGadget(Highlight, Bool(Not Recommended))
  If Recommended And Focused = Button
    SetActiveGadget(Highlight)
  ElseIf Not Recommended And Focused = Highlight
    SetActiveGadget(Button)
  EndIf
  If Recommended And StartDrawing(CanvasOutput(Highlight))
    Width = OutputWidth()
    Height = OutputHeight()
    Box(0, 0, Width, Height, RGB(25, 100, 45))
    Box(1, 1, Width - 2, Height - 3, RGB(35, 145, 65))
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawingFont(GetGadgetFont(Highlight))
    DrawText((Width - TextWidth(Label$)) / 2, (Height - TextHeight(Label$)) / 2, Label$, RGB(255, 255, 255))
    StopDrawing()
  EndIf
EndProcedure

EnumerationBinary
  #GitHub_RecommendFetch
  #GitHub_RecommendPull
  #GitHub_RecommendPush
EndEnumeration

Procedure.i GitHub_RecommendedActions()
  Protected Actions, ComparisonReady
  ComparisonReady = Bool(GitHub_SyncEnabled And GitHub_FetchedCommit$ <> "" And GitHub_ComparisonError$ = "")
  If GitHub_RemoteValid And (GitHub_FetchedCommit$ = "" Or GitHub_ComparisonError$ <> "")
    Actions | #GitHub_RecommendFetch
  EndIf
  If ComparisonReady And GitHub_Behind > 0 And GitHub_Ahead = 0
    Actions | #GitHub_RecommendPull
  ElseIf ComparisonReady And GitHub_Ahead > 0 And GitHub_Behind = 0
    Actions | #GitHub_RecommendPush
  EndIf
  ProcedureReturn Actions
EndProcedure

Procedure GitHub_CloseManager()
  If GitHub_ManagerWindow And IsWindow(GitHub_ManagerWindow)
    CloseWindow(GitHub_ManagerWindow)
  EndIf

  GitHub_ManagerWindow = 0
  GitHub_RootGadget = 0
  GitHub_RepositoryGadget = 0
  GitHub_AccountGadget = 0
  GitHub_AccountSaveButton = 0
  GitHub_RemoteGadget = 0
  GitHub_BranchGadget = 0
  GitHub_StatusGadget = 0
  GitHub_StatusDetailsGadget = 0
  GitHub_ChangedFilesGadget = 0
  GitHub_IgnoreButton = 0
  GitHub_DiffGadget = 0
  GitHub_FileListError$ = ""
  ClearList(GitHub_ChangedFiles())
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
  GitHub_FetchRecommendedButton = 0
  GitHub_PullRecommendedButton = 0
  GitHub_PushRecommendedButton = 0
  GitHub_CloseButton = 0
  GitHub_ResetFetchState()
EndProcedure

Procedure GitHub_UpdateManagerControls()
  Protected Actions, FetchNeeded, PullNeeded, PushNeeded
  If GitHub_ManagerWindow = 0 Or IsWindow(GitHub_ManagerWindow) = 0
    ProcedureReturn
  EndIf

  Actions = GitHub_RecommendedActions()
  FetchNeeded = Bool(Actions & #GitHub_RecommendFetch)
  PullNeeded = Bool(Actions & #GitHub_RecommendPull)
  PushNeeded = Bool(Actions & #GitHub_RecommendPush)
  DisableGadget(GitHub_InitButton, GitHub_RepositoryValid)
  DisableGadget(GitHub_SaveButton, Bool(GitHub_GitExe$ = ""))
  DisableGadget(GitHub_RemoveButton, Bool(GitHub_Remote$ = "" And GitHub_AssociationDisabled))
  DisableGadget(GitHub_SwitchBranchButton, Bool(GitHub_RepositoryValid = #False))
  DisableGadget(GitHub_RefreshButton, Bool(GitHub_RepositoryValid = #False))
  DisableGadget(GitHub_CommitButton, Bool(GitHub_RepositoryValid = #False))
  DisableGadget(GitHub_IgnoreButton, Bool(GitHub_RepositoryValid = #False))
  DisableGadget(GitHub_AccountGadget, Bool(GitHub_RepositoryValid = #False))
  DisableGadget(GitHub_AccountSaveButton, Bool(GitHub_RepositoryValid = #False))
  DisableGadget(GitHub_FetchButton, Bool(GitHub_RemoteValid = #False))
  DisableGadget(GitHub_PullButton, Bool(Not PullNeeded))
  DisableGadget(GitHub_PushButton, Bool(Not PushNeeded))
  GitHub_ShowRecommendedButton(GitHub_FetchButton, GitHub_FetchRecommendedButton, FetchNeeded, Language("GitHub", "FetchButton"))
  GitHub_ShowRecommendedButton(GitHub_PullButton, GitHub_PullRecommendedButton, PullNeeded, Language("GitHub", "PullButton"))
  GitHub_ShowRecommendedButton(GitHub_PushButton, GitHub_PushRecommendedButton, PushNeeded, Language("GitHub", "PushButton"))
EndProcedure

Procedure GitHub_RefreshStatus()
  Protected Output.String, Details$, Result

  GitHub_UpdateToolbarState()
  GitHub_UpdateComparison()
  GitHub_RefreshChangedFiles()

  If GitHub_RepositoryValid
    Result = GitHub_RunGit("status --short --branch", GitHub_RepoRoot$, @Output)
    If Result = 0
      Details$ = Trim(Output\s)
      If Details$ = ""
        Details$ = Language("GitHub", "WorkingTreeClean")
      EndIf
    Else
      Details$ = LanguagePattern("GitHub", "StatusReadFailed", "%OUTPUT%", Trim(Output\s))
    EndIf
  Else
    Details$ = Language("GitHub", "NoLocalRepository")
  EndIf

  Details$ = Language("GitHub", "ActiveBranchLabel") + GitHub_ActiveBranch$ + #NewLine +
             Language("GitHub", "ConfiguredBranchLabel") + GitHub_Branch$ + #NewLine +
             Language("GitHub", "ChangesLabel") + #NewLine + Details$
  If GitHub_LastSync$ <> ""
    Details$ + #NewLine + #NewLine + Language("GitHub", "LastSyncLabel") + GitHub_LastSync$
  Else
    Details$ + #NewLine + #NewLine + Language("GitHub", "LastSyncLabel") + Language("GitHub", "NoSyncYet")
  EndIf

  If ListSize(GitHub_ActivityLog())
    Details$ = Language("GitHub", "ActivityLogLabel") + #NewLine +
               GitHub_ActivityText() + Details$
  EndIf

  If GitHub_StatusDetailsGadget And IsGadget(GitHub_StatusDetailsGadget)
    SetGadgetText(GitHub_StatusDetailsGadget, Details$)
  EndIf

  If GitHub_FileListError$ <> ""
    GitHub_ManagerStatus(GitHub_FileListError$, #True)
  ElseIf GitHub_ConfigWarning$ <> ""
    GitHub_ManagerStatus(GitHub_ConfigWarning$, #True)
  ElseIf GitHub_AssociationPending
    GitHub_ManagerStatus(Language("GitHub", "AssociationPending"), #True)
  ElseIf GitHub_RepositoryValid = #False
    GitHub_ManagerStatus(Language("GitHub", "NoRepositoryStatus"), #True)
  ElseIf GitHub_Remote$ = ""
    GitHub_ManagerStatus(Language("GitHub", "NoRemoteStatus"), #True)
  ElseIf GitHub_RepositoryNameIsValid(GitHub_RepositoryName$) = #False
    GitHub_ManagerStatus(Language("GitHub", "InvalidRepositoryName"), #True)
  ElseIf GitHub_BranchValid = #False
    GitHub_ManagerStatus(Language("GitHub", "InvalidBranch"), #True)
  ElseIf GitHub_ActiveBranch$ <> GitHub_Branch$
    GitHub_ManagerStatus(Language("GitHub", "BranchMismatchStatus"), #True)
  ElseIf GitHub_ComparisonError$ <> ""
    GitHub_ManagerStatus(LanguagePattern("GitHub", "ComparisonFailed", "%OUTPUT%", GitHub_ComparisonError$), #True)
  ElseIf GitHub_FetchedCommit$ <> "" And GitHub_Ahead > 0 And GitHub_Behind > 0
    GitHub_ManagerStatus(Language("GitHub", "BranchesDiverged"), #True)
  ElseIf GitHub_SyncEnabled And GitHub_FetchedCommit$ = ""
    GitHub_ManagerStatus(Language("GitHub", "FetchRequired"))
  ElseIf GitHub_SyncEnabled And GitHub_Behind > 0
    GitHub_ManagerStatus(Language("GitHub", "PullRequired"))
  ElseIf GitHub_SyncEnabled And GitHub_Ahead > 0
    GitHub_ManagerStatus(Language("GitHub", "PushRequired"))
  ElseIf GitHub_SyncEnabled
    GitHub_ManagerStatus(Language("GitHub", "BranchesCurrent"))
  Else
    GitHub_ManagerStatus(Language("GitHub", "RemoteMismatch"), #True)
  EndIf

  GitHub_UpdateManagerControls()
EndProcedure

Procedure.i GitHub_CheckRepository()
  Protected Output.String, Result

  GitHub_RepoRoot$ = GitHub_NormalizePath(GitHub_RepoRoot$)
  If GitHub_RepoRoot$ = "" Or FileSize(GitHub_RepoRoot$) <> -2
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("rev-parse --show-toplevel", GitHub_RepoRoot$, @Output)
  If Result <> 0 Or Trim(Output\s) = ""
    ProcedureReturn #False
  EndIf

  GitHub_RepoRoot$ = GitHub_NormalizePath(Output\s)
  ProcedureReturn #True
EndProcedure

Procedure.i GitHub_OriginMatches(*Output.String)
  Protected Result

  If GitHub_Remote$ = "" Or GitHub_RemoteIsSafe(GitHub_Remote$) = #False
    *Output\s = Language("GitHub", "SafeRemoteRequired")
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("remote get-url origin", GitHub_RepoRoot$, *Output)
  If Result <> 0
    *Output\s = Language("GitHub", "OriginNotConfigured")
    ProcedureReturn #False
  EndIf

  If Trim(*Output\s) <> GitHub_Remote$
    *Output\s = Language("GitHub", "OriginProjectMismatch")
    ProcedureReturn #False
  EndIf

  *Output\s = ""
  ProcedureReturn #True
EndProcedure

; Reset the previous association before reading this project's Git settings.
Procedure GitHub_ProjectLoad(*Main, Filename$)
  Protected *Section, *Repository, Output.String, Result, HasSavedBranch, HasSavedAssociation

  GitHub_ResetFetchState()
  GitHub_ProjectFile$ = Filename$
  GitHub_ProjectDir$ = GitHub_NormalizePath(GetPathPart(Filename$))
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
  ClearList(GitHub_ActivityLog())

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
      GitHub_RepoRelative$ = GitHub_NormalizePath(GetXMLAttribute(*Repository, "localroot"))
      If GitHub_Branch$ = ""
        GitHub_Branch$ = "main"
      EndIf

      If GitHub_AssociationDisabled
        GitHub_Remote$ = ""
        GitHub_RepositoryName$ = ""
      ElseIf GitHub_Remote$ <> "" And GitHub_RemoteIsSafe(GitHub_Remote$) = #False
        GitHub_ConfigWarning$ = Language("GitHub", "SavedRemoteCredentialsWarning")
        GitHub_Remote$ = ""
        GitHub_RepositoryName$ = ""
        GitHub_AssociationDisabled = #True
        GitHub_AssociationConfigured = #False
      ElseIf GitHub_RepositoryName$ = "" And GitHub_Remote$ <> ""
        GitHub_RepositoryName$ = GitHub_RepositoryNameFromRemote(GitHub_Remote$)
      EndIf
      If GitHub_AssociationDisabled = #False And GitHub_Remote$ <> "" And
         GitHub_RepositoryNameIsValid(GitHub_RepositoryName$) = #False
        GitHub_ConfigWarning$ = Language("GitHub", "SavedRepositoryNameMissing")
      EndIf
    EndIf
  EndIf

  If GitHub_RepoRelative$ <> ""
    If Mid(GitHub_RepoRelative$, 2, 1) = ":" Or Left(GitHub_RepoRelative$, 2) = "\\" Or Left(GitHub_RepoRelative$, 1) = "/"
      GitHub_RepoRoot$ = GitHub_NormalizePath(GitHub_RepoRelative$)
    Else
      GitHub_RepoRoot$ = GitHub_NormalizePath(GitHub_ProjectDir$ + GitHub_RepoRelative$)
    EndIf
  EndIf

  GitHub_Initialize()
  If GitHub_GitExe$ <> "" And FileSize(GitHub_RepoRoot$) = -2
    Result = GitHub_RunGit("rev-parse --show-toplevel", GitHub_RepoRoot$, @Output)
    If Result = 0 And Trim(Output\s) <> ""
      GitHub_RepoRoot$ = GitHub_NormalizePath(Output\s)
      GitHub_RepoRelative$ = GitHub_RelativeRoot(GitHub_ProjectDir$, GitHub_RepoRoot$)
      GitHub_RepositoryValid = #True
      GitHub_ActiveBranch$ = GitHub_CurrentBranch()

      If HasSavedAssociation = #False And GitHub_AssociationDisabled = #False
        If GitHub_RunGit("remote get-url origin", GitHub_RepoRoot$, @Output) = 0
          If GitHub_RemoteIsSafe(Trim(Output\s))
            GitHub_Remote$ = Trim(Output\s)
            GitHub_RepositoryName$ = GitHub_RepositoryNameFromRemote(GitHub_Remote$)
            GitHub_AssociationConfigured = #True
          ElseIf Trim(Output\s) <> ""
            GitHub_ConfigWarning$ = Language("GitHub", "OriginCredentialsWarning")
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
      SetXMLAttribute(*Repository, "localroot", Trim(GitHub_RepoRelative$))
    EndIf
  ElseIf GitHub_AssociationConfigured
    *Section = NewSection(*Main, "github")
    *Repository = AppendNode(*Section, "repository")
    SetXMLAttribute(*Repository, "name", GitHub_RepositoryName$)
    SetXMLAttribute(*Repository, "remote", GitHub_Remote$)
    SetXMLAttribute(*Repository, "branch", GitHub_Branch$)
    SetXMLAttribute(*Repository, "localroot", Trim(GitHub_RepoRelative$))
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
  ClearList(GitHub_ActivityLog())
  GitHub_UpdateToolbarState()
EndProcedure

Procedure GitHub_UpdateToolbarState()
  Protected Output.String

  GitHub_RepositoryValid = #False
  GitHub_BranchValid = #False
  GitHub_RemoteValid = #False
  GitHub_SyncEnabled = #False
  GitHub_ActiveBranch$ = ""

  If GitHub_IsSupported()
    GitHub_Initialize()
    If IsProject And ProjectFile$ <> ""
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
  EndIf

  ToolBarEx_UpdateGitHubState()
EndProcedure

Procedure GitHub_OpenManager()
  If IsProject = 0 Or ProjectFile$ = ""
    MessageRequester(Language("GitHub", "Title"), Language("GitHub", "ProjectRequired"), #FLAG_Info)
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
    GitHub_ProjectDir$ = GitHub_NormalizePath(GetPathPart(ProjectFile$))
  EndIf
  
  If GitHub_RepoRoot$ = ""
    GitHub_RepoRoot$ = GitHub_ProjectDir$
  EndIf

  GitHub_ManagerWindow = OpenWindow(#PB_Any, 0, 0, 760, 694,
                                    LanguagePattern("GitHub", "WindowTitle", "%PROJECT%", ProjectName(ProjectFile$)),
                                    #PB_Window_SystemMenu | #PB_Window_ScreenCentered,
                                    WindowID(#WINDOW_Main))
  If GitHub_ManagerWindow = 0
    ProcedureReturn
  EndIf

  TextGadget(#PB_Any, 12, 12, 108, 22, Language("GitHub", "RepositoryLabel"))
  ; Placeholder examples are shown only while the fields are empty; they are not saved as values.
  GitHub_RepositoryGadget = StringGadget(#PB_Any, 126, 8, 300, 26, "mein-projekt", #PB_String_PlaceHolder)
  If GitHub_RepositoryName$ <> ""
    SetGadgetText(GitHub_RepositoryGadget, GitHub_RepositoryName$)
  EndIf
  GadgetToolTip(GitHub_RepositoryGadget, "Repositoryname auf GitHub, ohne Benutzername oder URL." + #NewLine + "Beispiel: mein-projekt")
  TextGadget(#PB_Any, 438, 12, 72, 22, Language("GitHub", "AccountLabel"))
  GitHub_AccountGadget = StringGadget(#PB_Any, 510, 8, 151, 26, "")
  GadgetToolTip(GitHub_AccountGadget, Language("GitHub", "AccountHint"))
  GitHub_AccountSaveButton = ButtonGadget(#PB_Any, 669, 8, 79, 26, Language("GitHub", "AccountSaveButton"))
  TextGadget(#PB_Any, 12, 46, 108, 22, Language("GitHub", "LocalFolderLabel"))
  GitHub_RootGadget = StringGadget(#PB_Any, 126, 42, 540, 26, GitHub_RepoRoot$)
  GitHub_BrowseButton = ButtonGadget(#PB_Any, 674, 42, 74, 26, Language("GitHub", "BrowseButton"))

  TextGadget(#PB_Any, 12, 80, 108, 22, Language("GitHub", "RemoteLabel"))
  GitHub_RemoteGadget = StringGadget(#PB_Any, 126, 76, 622, 26, "https://github.com/benutzername/mein-projekt.git", #PB_String_PlaceHolder)
  If GitHub_Remote$ <> ""
    SetGadgetText(GitHub_RemoteGadget, GitHub_Remote$)
  EndIf
  GitHub_UpdateRepositoryName()
  GadgetToolTip(GitHub_RemoteGadget, "Vollständige HTTPS-Adresse des GitHub-Repositorys." + #NewLine + "Beispiel: https://github.com/benutzername/mein-projekt.git" + #NewLine + "Benutzername und Repository müssen zu deinem GitHub-Projekt passen.")

  TextGadget(#PB_Any, 12, 114, 108, 22, Language("GitHub", "BranchLabel"))
  GitHub_BranchGadget = StringGadget(#PB_Any, 126, 110, 190, 26, GitHub_Branch$)
  GitHub_SwitchBranchButton = ButtonGadget(#PB_Any, 326, 110, 144, 26, Language("GitHub", "SwitchBranchButton"))
  TextGadget(#PB_Any, 484, 114, 264, 22, Language("GitHub", "GitVersionLabel") + GitHub_GitVersion$)

  GitHub_StatusGadget = TextGadget(#PB_Any, 12, 146, 736, 22, "")
  GitHub_StatusDetailsGadget = EditorGadget(#PB_Any, 12, 170, 736, 134, #PB_Editor_ReadOnly)

  GitHub_InitButton = ButtonGadget(#PB_Any, 12, 314, 112, 30, Language("GitHub", "InitializeButton"))
  GitHub_SaveButton = ButtonGadget(#PB_Any, 132, 314, 142, 30, Language("GitHub", "SaveAssociationButton"))
  GitHub_RemoveButton = ButtonGadget(#PB_Any, 282, 314, 138, 30, Language("GitHub", "RemoveAssociationButton"))
  GitHub_RefreshButton = ButtonGadget(#PB_Any, 428, 314, 120, 30, Language("GitHub", "RefreshStatusButton"))
  GitHub_FetchButton = ButtonGadget(#PB_Any, 556, 314, 58, 30, Language("GitHub", "FetchButton"))
  GitHub_PullButton = ButtonGadget(#PB_Any, 620, 314, 58, 30, Language("GitHub", "PullButton"))
  GitHub_PushButton = ButtonGadget(#PB_Any, 684, 314, 64, 30, Language("GitHub", "PushButton"))
  GitHub_FetchRecommendedButton = CanvasGadget(#PB_Any, 556, 314, 58, 30, #PB_Canvas_Keyboard | #PB_Canvas_DrawFocus)
  GitHub_PullRecommendedButton = CanvasGadget(#PB_Any, 620, 314, 58, 30, #PB_Canvas_Keyboard | #PB_Canvas_DrawFocus)
  GitHub_PushRecommendedButton = CanvasGadget(#PB_Any, 684, 314, 64, 30, #PB_Canvas_Keyboard | #PB_Canvas_DrawFocus)

  TextGadget(#PB_Any, 12, 356, 135, 22, Language("GitHub", "ChangedFiles"))
  GitHub_IgnoreButton = ButtonGadget(#PB_Any, 148, 350, 130, 24, Language("GitHub", "IgnoreButton"))
  TextGadget(#PB_Any, 290, 356, 458, 22, Language("GitHub", "DiffPreview"))
  GitHub_ChangedFilesGadget = ListIconGadget(#PB_Any, 12, 378, 266, 230,  Language("GitHub", "FileStatus"), 45, #PB_ListIcon_CheckBoxes | #PB_ListIcon_FullRowSelect | #PB_ListIcon_AlwaysShowSelection)
  AddGadgetColumn(GitHub_ChangedFilesGadget, 1, Language("GitHub", "FilePath"), 210)
  GadgetToolTip(GitHub_ChangedFilesGadget, Language("GitHub", "CommitSelectionHint"))
  GitHub_DiffGadget = ScintillaGadget(#PB_Any, 290, 378, 458, 230, #Null)
  GitHub_ConfigureDiffPreview()
  GadgetToolTip(GitHub_DiffGadget, Language("GitHub", "SavedFilesOnly"))
  TextGadget(#PB_Any, 12, 622, 108, 22, Language("GitHub", "CommitMessageLabel"))
  GitHub_CommitMessageGadget = StringGadget(#PB_Any, 126, 618, 496, 26, "")
  GitHub_CommitButton = ButtonGadget(#PB_Any, 632, 616, 116, 30, Language("GitHub", "CommitButton"))
  GitHub_CloseButton = ButtonGadget(#PB_Any, 658, 656, 90, 28, Language("GitHub", "CloseButton"))

  GitHub_RefreshStatus()
  GitHub_LoadAccount()
EndProcedure

Procedure GitHub_IgnoreSelectedFile()
  Protected Index, *Entry.GitHub_ChangedFile, Output.String, Result, AppendResult, Path$, Tracked
  If GitHub_RepositoryValid = #False : ProcedureReturn : EndIf
  Index = GetGadgetState(GitHub_ChangedFilesGadget)
  If Index < 0
    GitHub_ManagerStatus(Language("GitHub", "IgnoreSelectFile"), #True)
    ProcedureReturn
  EndIf
  *Entry = GetGadgetItemData(GitHub_ChangedFilesGadget, Index)
  If *Entry = 0
    GitHub_ManagerStatus(Language("GitHub", "IgnoreSelectFile"), #True)
    ProcedureReturn
  EndIf
  Path$ = *Entry\Path
  Tracked = Bool(*Entry\Status <> "??")
  If Tracked And MessageRequester(Language("GitHub", "Title"),
                                  LanguagePattern("GitHub", "IgnoreTrackedConfirm", "%PATH%", GitHub_DisplayPath(Path$)),
                                  #PB_MessageRequester_YesNo | #FLAG_Question) <> #PB_MessageRequester_Yes
    ProcedureReturn
  EndIf
  AppendResult = GitHub_AppendIgnore(GitHub_RepoRoot$, Path$, @Output)
  If AppendResult = #False
    GitHub_ShowActionError(Language("GitHub", "Title"), Language("GitHub", "IgnoreButton"), Output\s)
    ProcedureReturn
  EndIf
  Result = GitHub_RunGit("check-ignore --no-index -q -- " + GitHub_Quote(Path$), GitHub_RepoRoot$, @Output)
  GitHub_RefreshStatus()
  If Result = 0
    If AppendResult = 2
      GitHub_ManagerStatus(Language("GitHub", "IgnoreAlready"))
    ElseIf Tracked
      GitHub_ManagerStatus(Language("GitHub", "IgnoreTrackedAdded"))
    Else
      GitHub_ManagerStatus(Language("GitHub", "IgnoreAdded"))
    EndIf
  Else
    If Result = 1 : Output\s = Language("GitHub", "IgnoreOverridden") : EndIf
    GitHub_ShowActionError(Language("GitHub", "Title"), Language("GitHub", "IgnoreButton"), Output\s)
  EndIf
EndProcedure

Procedure.i GitHub_SaveAssociation()
  Protected Output.String, Result, RemoteOutput.String, RemoteFailure$
  Protected SelectedRoot$, Remote$, Branch$, RepositoryName$, ExistingRemote$
  Protected RemoteAdded, RemoteChanged, HasRepository
  Protected OldRoot$, OldRelative$, OldRepositoryName$, OldRemote$, OldBranch$, OldWarning$
  Protected OldDisabled, OldAssociationConfigured, OldAssociationPending

  SelectedRoot$ = GitHub_NormalizePath(GetGadgetText(GitHub_RootGadget))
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
    GitHub_ManagerStatus(Language("GitHub", "AssociationFieldsRequired"), #True)
    ProcedureReturn #False
  EndIf

  If GitHub_RemoteIsSafe(Remote$) = #False
    GitHub_ManagerStatus(Language("GitHub", "UnsafeRemote"), #True)
    ProcedureReturn #False
  EndIf

  RepositoryName$ = GitHub_UpdateRepositoryName()
  If GitHub_RepositoryNameIsValid(RepositoryName$) = #False
    GitHub_ManagerStatus(Language("GitHub", "RepositoryNameRequired"), #True)
    ProcedureReturn #False
  EndIf

  If FileSize(SelectedRoot$) <> -2
    GitHub_ManagerStatus(Language("GitHub", "LocalRepositoryDirectoryMissing"), #True)
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("check-ref-format --branch " + GitHub_Quote(Branch$), SelectedRoot$, @Output)
  If Result <> 0
    GitHub_ManagerStatus(Language("GitHub", "InvalidBranch"), #True)
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("rev-parse --show-toplevel", SelectedRoot$, @Output)
  HasRepository = Bool(Result = 0 And Trim(Output\s) <> "")
  If HasRepository
    SelectedRoot$ = GitHub_NormalizePath(Output\s)

    Result = GitHub_RunGit("remote get-url origin", SelectedRoot$, @RemoteOutput)
    If Result = 0
      ExistingRemote$ = Trim(RemoteOutput\s)
      If ExistingRemote$ <> Remote$
        If MessageRequester(Language("GitHub", "Title"),
                            Language("GitHub", "ReplaceOriginPrompt"),
                            #PB_MessageRequester_YesNo | #FLAG_Question) <> #PB_MessageRequester_Yes
          GitHub_ManagerStatus(Language("GitHub", "AssociationNotSaved"))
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
      RemoteFailure$ = Trim(Output\s)
      If RemoteFailure$ = ""
        RemoteFailure$ = LanguagePattern("GitHub", "GitOperationFailedCode", "%CODE%", Str(Result))
      EndIf
      RemoteFailure$ = LanguagePattern("GitHub", "AssociationSavedRemoteFailed", "%OUTPUT%", RemoteFailure$)
    EndIf
  EndIf

  GitHub_RepoRoot$ = SelectedRoot$
  GitHub_RepositoryName$ = RepositoryName$
  GitHub_Remote$ = Remote$
  GitHub_Branch$ = Branch$
  GitHub_AssociationDisabled = #False
  GitHub_ConfigWarning$ = ""
  GitHub_AssociationConfigured = #True
  GitHub_AssociationPending = #False
  GitHub_ProjectDir$ = GitHub_NormalizePath(GetPathPart(ProjectFile$))
  GitHub_RepoRelative$ = GitHub_RelativeRoot(GitHub_ProjectDir$, GitHub_RepoRoot$)

  If SaveProject(#True)
    SetGadgetText(GitHub_RepositoryGadget, GitHub_RepositoryName$)
    SetGadgetText(GitHub_RootGadget, GitHub_RepoRoot$)
    GitHub_RefreshStatus()
    GitHub_LoadAccount()
    GitHub_UpdateToolbarState()
    If RemoteFailure$ <> ""
      GitHub_ManagerStatus(RemoteFailure$, #True)
    ElseIf HasRepository = #False
      GitHub_ManagerStatus(Language("GitHub", "AssociationSavedNoRepository"))
    EndIf
    ProcedureReturn Bool(RemoteFailure$ = "")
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
  GitHub_ManagerStatus(Language("GitHub", "ProjectFileSaveFailed"), #True)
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
    GitHub_ManagerStatus(Language("GitHub", "AssociationRemoved"))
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
  GitHub_ManagerStatus(Language("GitHub", "AssociationRemoveFailed"), #True)
  ProcedureReturn #False
EndProcedure

Procedure.i GitHub_DoInitialize(*Output.String)
  Protected SelectedRoot$, Branch$, Result

  SelectedRoot$ = GitHub_NormalizePath(GetGadgetText(GitHub_RootGadget))
  Branch$ = Trim(GetGadgetText(GitHub_BranchGadget))
  If SelectedRoot$ = "" Or FileSize(SelectedRoot$) <> -2
    *Output\s = Language("GitHub", "ProjectDirectoryMissing")
    ProcedureReturn #False
  EndIf

  If Branch$ = ""
    Branch$ = "main"
  EndIf
  Result = GitHub_RunGit("check-ref-format --branch " + GitHub_Quote(Branch$), SelectedRoot$, *Output)
  If Result <> 0
    *Output\s = Language("GitHub", "InvalidBranch")
    ProcedureReturn #False
  EndIf

  If GitHub_RunGit("rev-parse --show-toplevel", SelectedRoot$, *Output) = 0
    *Output\s = Language("GitHub", "AlreadyRepository")
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("init", SelectedRoot$, *Output)
  If Result <> 0
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("symbolic-ref HEAD " + GitHub_Quote("refs/heads/" + Branch$), SelectedRoot$, *Output)
  If Result <> 0
    *Output\s = LanguagePattern("GitHub", "InitBranchFailed", "%OUTPUT%", Trim(*Output\s))
    ProcedureReturn #False
  EndIf

  If GitHub_AssociationConfigured And GitHub_Remote$ <> ""
    If GitHub_RemoteIsSafe(GitHub_Remote$) = #False
      *Output\s = Language("GitHub", "UnsafeRemote")
      ProcedureReturn #False
    EndIf
    Result = GitHub_RunGit("remote add origin " + GitHub_Quote(GitHub_Remote$), SelectedRoot$, *Output)
    If Result <> 0
      *Output\s = LanguagePattern("GitHub", "RemoteSaveFailed", "%OUTPUT%", Trim(*Output\s))
      ProcedureReturn #False
    EndIf
  EndIf

  GitHub_RepoRoot$ = SelectedRoot$
  If GitHub_AssociationPending = #False
    GitHub_Branch$ = Branch$
  EndIf
  GitHub_RepositoryValid = #True
  GitHub_ActiveBranch$ = Branch$
  SetGadgetText(GitHub_BranchGadget, Branch$)
  *Output\s = Language("GitHub", "RepositoryInitialized")
  ProcedureReturn #True
EndProcedure

Procedure.i GitHub_DoSwitchBranch(*Output.String)
  Protected Branch$, Details.String, Result, CurrentBranch$

  Branch$ = Trim(GetGadgetText(GitHub_BranchGadget))
  If Branch$ = ""
    *Output\s = Language("GitHub", "BranchNameRequired")
    ProcedureReturn #False
  EndIf

  Result = GitHub_RunGit("check-ref-format --branch " + GitHub_Quote(Branch$), GitHub_RepoRoot$, *Output)
  If Result <> 0
    *Output\s = Language("GitHub", "InvalidBranch")
    ProcedureReturn #False
  EndIf

  If GitHub_EnsureSourcesSaved() = #False
    *Output\s = Language("GitHub", "BranchSwitchUnsavedAborted")
    ProcedureReturn #False
  EndIf

  If GitHub_WorktreeClean(@Details) = #False
    *Output\s = LanguagePattern("GitHub", "BranchSwitchLocalChanges", "%DETAILS%", Details\s)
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
    *Output\s = Language("GitHub", "BranchNotAvailable")
    ProcedureReturn #False
  EndIf
  If Result <> 0
    ProcedureReturn #False
  EndIf

  If GitHub_AssociationPending = #False
    GitHub_Branch$ = Branch$
    If GitHub_Remote$ <> "" And SaveProject(#True) = #False
      *Output\s = Language("GitHub", "BranchChangedProjectSaveFailed")
      GitHub_UpdateToolbarState()
      ProcedureReturn #False
    EndIf
  EndIf

  GitHub_UpdateToolbarState()
  *Output\s = LanguagePattern("GitHub", "BranchChanged", "%BRANCH%", Branch$)
  ProcedureReturn #True
EndProcedure

Procedure.i GitHub_DoCommit(*Output.String)
  Protected Message$, Details.String, Result, CurrentBranch$, PathArgs$, Index
  Protected *Entry.GitHub_ChangedFile

  If GitHub_CheckRepository() = #False
    *Output\s = Language("GitHub", "RepositoryUnavailable")
    ProcedureReturn -1
  EndIf

  CurrentBranch$ = GitHub_CurrentBranch()
  If GitHub_Branch$ <> "" And CurrentBranch$ <> GitHub_Branch$
    *Output\s = Language("GitHub", "ActiveBranchPreferredMismatch")
    ProcedureReturn -2
  EndIf

  Message$ = Trim(GetGadgetText(GitHub_CommitMessageGadget))
  If Message$ = ""
    *Output\s = Language("GitHub", "CommitMessageRequired")
    ProcedureReturn -3
  EndIf

  Result = GitHub_RunGit("status --porcelain", GitHub_RepoRoot$, @Details)
  If Result <> 0
    *Output\s = LanguagePattern("GitHub", "RepositoryStatusReadFailed", "%OUTPUT%", Trim(Details\s))
    ProcedureReturn Result
  EndIf
  If Trim(Details\s) = ""
    *Output\s = Language("GitHub", "NoChangesToCommit")
    ProcedureReturn -4
  EndIf

  For Index = 0 To CountGadgetItems(GitHub_ChangedFilesGadget) - 1
    If GetGadgetItemState(GitHub_ChangedFilesGadget, Index) & #PB_ListIcon_Checked
      *Entry = GetGadgetItemData(GitHub_ChangedFilesGadget, Index)
      If *Entry
        PathArgs$ + " " + GitHub_Quote(*Entry\Path)
        If *Entry\OriginalPath <> ""
          PathArgs$ + " " + GitHub_Quote(*Entry\OriginalPath)
        EndIf
      EndIf
    EndIf
  Next

  If PathArgs$ = ""
    *Output\s = Language("GitHub", "NoFilesSelected")
    ProcedureReturn -5
  EndIf

  Result = GitHub_RunGit("--literal-pathspecs add --all --" + PathArgs$, GitHub_RepoRoot$, *Output)
  If Result <> 0
    ProcedureReturn Result
  EndIf

  Result = GitHub_RunGit("--literal-pathspecs commit --only -m " + GitHub_Quote(Message$) +
                         " --" + PathArgs$, GitHub_RepoRoot$, *Output)
  If Result = 0
    SetGadgetText(GitHub_CommitMessageGadget, "")
    GitHub_RefreshStatus()
  EndIf
  ProcedureReturn Result
EndProcedure

Procedure.i GitHub_DoFetch(*Output.String)
  Protected Result, Commit.String
  GitHub_ResetFetchState()
  If GitHub_Remote$ = "" Or GitHub_Branch$ = "" Or GitHub_CheckRepository() = #False
    *Output\s = Language("GitHub", "AssociationOrRepositoryUnavailable")
    ProcedureReturn -1
  EndIf
  If GitHub_OriginMatches(*Output) = #False
    ProcedureReturn -2
  EndIf
  Result = GitHub_RunGit("fetch --prune origin " + GitHub_Quote(GitHub_Branch$), GitHub_RepoRoot$, *Output)
  If Result = 0
    Result = GitHub_RunGit("rev-parse --verify " + GitHub_Quote("FETCH_HEAD^{commit}"), GitHub_RepoRoot$, @Commit)
    If Result <> 0
      *Output\s + #NewLine + LanguagePattern("GitHub", "ComparisonFailed", "%OUTPUT%", Trim(Commit\s))
      ProcedureReturn Result
    EndIf
    GitHub_FetchedCommit$ = Trim(Commit\s)
    GitHub_FetchedRoot$ = GitHub_RepoRoot$
    GitHub_FetchedRemote$ = GitHub_Remote$
    GitHub_FetchedBranch$ = GitHub_Branch$
  EndIf
  ProcedureReturn Result
EndProcedure

; Pull only into the associated branch with saved files and a clean worktree.
Procedure.i GitHub_DoPull(*Output.String)
  Protected CurrentBranch$, Details.String, Result

  If GitHub_Remote$ = "" Or GitHub_Branch$ = "" Or GitHub_CheckRepository() = #False
    *Output\s = Language("GitHub", "AssociationOrRepositoryUnavailable")
    ProcedureReturn -1
  EndIf

  CurrentBranch$ = GitHub_CurrentBranch()
  If CurrentBranch$ <> GitHub_Branch$
    *Output\s = ReplaceString(ReplaceString(Language("GitHub", "BranchAssociationMismatch"), "%ACTIVE%", CurrentBranch$), "%PREFERRED%", GitHub_Branch$)
    ProcedureReturn -2
  EndIf

  If GitHub_EnsureSourcesSaved() = #False
    *Output\s = Language("GitHub", "PullUnsavedAborted")
    ProcedureReturn -3
  EndIf

  If GitHub_OriginMatches(*Output) = #False
    ProcedureReturn -4
  EndIf

  If GitHub_WorktreeClean(@Details) = #False
    *Output\s = LanguagePattern("GitHub", "PullLocalChanges", "%DETAILS%", Details\s)
    ProcedureReturn -5
  EndIf

  Result = GitHub_RunGit("pull --ff-only origin " + GitHub_Quote(GitHub_Branch$), GitHub_RepoRoot$, *Output)
  ProcedureReturn Result
EndProcedure

; Push only the associated branch to the verified origin.
Procedure.i GitHub_DoPush(*Output.String)
  Protected CurrentBranch$, Details.String

  If GitHub_Remote$ = "" Or GitHub_Branch$ = "" Or GitHub_CheckRepository() = #False
    *Output\s = Language("GitHub", "AssociationOrRepositoryUnavailable")
    ProcedureReturn -1
  EndIf

  CurrentBranch$ = GitHub_CurrentBranch()
  If CurrentBranch$ <> GitHub_Branch$
    *Output\s = ReplaceString(ReplaceString(Language("GitHub", "BranchAssociationMismatch"), "%ACTIVE%", CurrentBranch$), "%PREFERRED%", GitHub_Branch$)
    ProcedureReturn -2
  EndIf

  If GitHub_OriginMatches(*Output) = #False
    ProcedureReturn -3
  EndIf

  If GitHub_WorktreeClean(@Details) = #False
    *Output\s = LanguagePattern("GitHub", "PushLocalChanges", "%DETAILS%", Details\s)
    ProcedureReturn -4
  EndIf

  ProcedureReturn GitHub_RunGit("push origin " + GitHub_Quote(GitHub_Branch$), GitHub_RepoRoot$, *Output)
EndProcedure

Procedure GitHub_ManagerAction(Action$)
  Protected Output.String, Result, ActionName$

  ; Start each manual action with an empty log so its result stands out.
  ClearList(GitHub_ActivityLog())
  If GitHub_StatusDetailsGadget And IsGadget(GitHub_StatusDetailsGadget)
    SetGadgetText(GitHub_StatusDetailsGadget, "")
    CompilerIf #CompileWindows
      UpdateWindow_(GadgetID(GitHub_StatusDetailsGadget))
    CompilerEndIf
  EndIf

  Select Action$
    Case "Fetch"
      Result = GitHub_DoFetch(@Output)
    Case "Pull"
      Result = GitHub_DoPull(@Output)
    Case "Push"
      Result = GitHub_DoPush(@Output)
      GitHub_ResetFetchState()
  EndSelect

  ActionName$ = Language("GitHub", Action$)
  If Result = 0
    GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) +
                       LanguagePattern("GitHub", "LastActionSuccess", "%ACTION%", ActionName$)
  Else
    GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) +
                       LanguagePattern("GitHub", "LastActionFailed", "%ACTION%", ActionName$)
  EndIf

  If Trim(Output\s) = ""
    If Result = 0
      Output\s = Language("GitHub", "GitOperationSucceeded")
    Else
      Output\s = LanguagePattern("GitHub", "GitOperationFailedCode", "%CODE%", Str(Result))
    EndIf
  EndIf

  GitHub_RecordActivity(ActionName$, Result, Output\s)
  GitHub_RefreshStatus()
  If Result = 0 And GitHub_ComparisonError$ = "" And
     Not (GitHub_FetchedCommit$ <> "" And GitHub_Ahead > 0 And GitHub_Behind > 0)
    GitHub_ManagerStatus(ReplaceString(LanguagePattern("GitHub", "ActionSuccessStatus", "%ACTION%", ActionName$),
                                       "%OUTPUT%", Trim(Output\s)))
  ElseIf Result <> 0
    GitHub_ManagerStatus(ReplaceString(LanguagePattern("GitHub", "ActionFailureStatus", "%ACTION%", ActionName$),
                                       "%OUTPUT%", Trim(Output\s)), #True)
  EndIf

  ; Git child processes may take the focus away from the IDE.
  If GitHub_ManagerWindow And IsWindow(GitHub_ManagerWindow)
    SetActiveWindow(GitHub_ManagerWindow)
  EndIf
EndProcedure

Procedure GitHub_Synchronize()
  Protected Output.String, Details.String, Result

  If IsProject = 0 Or ProjectFile$ = ""
    MessageRequester(Language("GitHub", "Title"), Language("GitHub", "ProjectRequired"), #FLAG_Info)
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
    GitHub_ShowActionError(Language("GitHub", "Title"), Language("GitHub", "SyncAction"),
                           Language("GitHub", "SyncNotPossible"))
    ProcedureReturn
  EndIf

  If GitHub_EnsureSourcesSaved() = #False
    GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + Language("GitHub", "LastSyncUnsavedAborted")
    If GitHub_ManagerWindow And IsWindow(GitHub_ManagerWindow)
      GitHub_RefreshStatus()
      GitHub_ManagerStatus(Language("GitHub", "SyncUnsavedAborted"), #True)
    EndIf
    ProcedureReturn
  EndIf

  If GitHub_WorktreeClean(@Details) = #False
    GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + Language("GitHub", "LastSyncLocalChangesAborted")
    GitHub_ShowActionError(Language("GitHub", "Title"), Language("GitHub", "SyncAction"),
                           LanguagePattern("GitHub", "SyncLocalChanges", "%DETAILS%", Details\s))
    If GitHub_ManagerWindow And IsWindow(GitHub_ManagerWindow)
      GitHub_RefreshStatus()
      GitHub_ManagerStatus(Language("GitHub", "SyncLocalChangesAborted"), #True)
    EndIf
    ProcedureReturn
  EndIf

  Result = GitHub_DoFetch(@Output)
  GitHub_RecordActivity(Language("GitHub", "Fetch"), Result, Output\s)
  If Result <> 0
    GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + Language("GitHub", "LastFetchFailed")
    GitHub_RefreshStatus()
    GitHub_ShowActionError(Language("GitHub", "Title"), Language("GitHub", "FetchButton"), Output\s)
    ProcedureReturn
  EndIf

  Result = GitHub_DoPull(@Output)
  GitHub_RecordActivity(Language("GitHub", "Pull"), Result, Output\s)
  If Result <> 0
    GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + Language("GitHub", "LastSyncFailed")
    GitHub_RefreshStatus()
    GitHub_ShowActionError(Language("GitHub", "Title"), Language("GitHub", "SyncAction"), Output\s)
    ProcedureReturn
  EndIf

  Result = GitHub_DoPush(@Output)
  GitHub_ResetFetchState()
  GitHub_RecordActivity(Language("GitHub", "Push"), Result, Output\s)
  If Result <> 0
    GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + Language("GitHub", "LastPushFailed")
    GitHub_RefreshStatus()
    If GitHub_ManagerWindow And IsWindow(GitHub_ManagerWindow)
      GitHub_ManagerStatus(LanguagePattern("GitHub", "PullSucceededPushFailed", "%OUTPUT%", Trim(Output\s)), #True)
    EndIf
    GitHub_ShowActionError(Language("GitHub", "Title"), Language("GitHub", "PushButton"), Output\s)
    ProcedureReturn
  EndIf

  GitHub_LastSync$ = FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + Language("GitHub", "LastSyncSucceeded")
  GitHub_RefreshStatus()
  MessageRequester(Language("GitHub", "Title"), Language("GitHub", "SyncSucceeded"), #FLAG_Info)
EndProcedure

Procedure GitHub_OpenManagerFolder()
  Protected Selected$, SavedRoot$, Output.String, Result, IsRepository

  Selected$ = GitHub_NormalizePath(PathRequester(Language("GitHub", "SelectWorkingDirectory"), GetGadgetText(GitHub_RootGadget)))
  If Selected$ <> ""
    SavedRoot$ = GitHub_NormalizePath(GitHub_ProjectDir$)
    If GitHub_RepoRelative$ <> ""
      If Mid(GitHub_RepoRelative$, 2, 1) = ":" Or Left(GitHub_RepoRelative$, 2) = "\\" Or Left(GitHub_RepoRelative$, 1) = "/"
        SavedRoot$ = GitHub_NormalizePath(GitHub_RepoRelative$)
      Else
        SavedRoot$ = GitHub_NormalizePath(SavedRoot$ + GitHub_RepoRelative$)
      EndIf
    EndIf
    If FileSize(SavedRoot$) = -2 And
       GitHub_RunGit("rev-parse --show-toplevel", SavedRoot$, @Output) = 0 And Trim(Output\s) <> ""
      SavedRoot$ = GitHub_NormalizePath(Output\s)
    EndIf

    SetGadgetText(GitHub_RootGadget, Selected$)
    GitHub_RepoRoot$ = Selected$
    GitHub_ConfigWarning$ = ""

    Result = GitHub_RunGit("rev-parse --show-toplevel", Selected$, @Output)
    If Result = 0 And Trim(Output\s) <> ""
      IsRepository = #True
      GitHub_RepoRoot$ = GitHub_NormalizePath(Output\s)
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
          GitHub_ConfigWarning$ = Language("GitHub", "OriginCredentialsWarning")
          SetGadgetText(GitHub_RemoteGadget, "")
          SetGadgetText(GitHub_RepositoryGadget, "")
        EndIf
      EndIf

      GitHub_ManagerStatus(Language("GitHub", "LocalRepositoryDetected"))
    Else
      GitHub_AssociationPending = Bool(LCase(SavedRoot$) <> LCase(Selected$))
      If GitHub_AssociationPending
        SetGadgetText(GitHub_RemoteGadget, "")
        SetGadgetText(GitHub_RepositoryGadget, "")
      EndIf
    EndIf

    GitHub_RefreshStatus()
    GitHub_LoadAccount()
    If IsRepository = #False
      GitHub_ManagerStatus(Language("GitHub", "SelectedFolderNotRepository"), #True)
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
      If (EventGadget() = GitHub_FetchRecommendedButton Or EventGadget() = GitHub_PullRecommendedButton Or
          EventGadget() = GitHub_PushRecommendedButton) And
         (EventType() = #PB_EventType_LeftClick Or
          (EventType() = #PB_EventType_KeyDown And (GetGadgetAttribute(EventGadget(), #PB_Canvas_Key) = #PB_Shortcut_Return Or
                                                    GetGadgetAttribute(EventGadget(), #PB_Canvas_Key) = #PB_Shortcut_Space)))
        Select EventGadget()
          Case GitHub_FetchRecommendedButton : GitHub_ManagerAction("Fetch")
          Case GitHub_PullRecommendedButton : GitHub_ManagerAction("Pull")
          Case GitHub_PushRecommendedButton : GitHub_ManagerAction("Push")
        EndSelect
        ProcedureReturn #True
      EndIf
      Select EventGadget()
        Case GitHub_ChangedFilesGadget
          If EventType() = #PB_EventType_Change Or EventType() = #PB_EventType_LeftDoubleClick
            GitHub_UpdateDiffPreview()
          EndIf
        Case GitHub_RemoteGadget
          If EventType() = #PB_EventType_Change
            GitHub_UpdateRepositoryName()
          EndIf
        Case GitHub_BrowseButton
          GitHub_OpenManagerFolder()
        Case GitHub_AccountSaveButton
          GitHub_SaveAccount()
        Case GitHub_IgnoreButton
          GitHub_IgnoreSelectedFile()
        Case GitHub_InitButton
          Result = GitHub_DoInitialize(@Output)
          If Result = #False And Trim(Output\s) = ""
            Output\s = Language("GitHub", "RepositoryInitializationFailed")
          EndIf
          GitHub_RecordActivity(Language("GitHub", "InitializeButton"), Bool(Result = #False), Output\s)
          GitHub_RefreshStatus()
          GitHub_ManagerStatus(Trim(Output\s), Bool(Result = #False))
          If Result : GitHub_LoadAccount() : EndIf
        Case GitHub_SaveButton
          GitHub_SaveAssociation()
        Case GitHub_RemoveButton
          GitHub_RemoveAssociation()
        Case GitHub_SwitchBranchButton
          Result = GitHub_DoSwitchBranch(@Output)
          If Result = #False And Trim(Output\s) = ""
            Output\s = Language("GitHub", "BranchSwitchFailed")
          EndIf
          GitHub_RecordActivity(Language("GitHub", "SwitchBranchButton"), Bool(Result = #False), Output\s)
          GitHub_RefreshStatus()
          GitHub_ManagerStatus(Trim(Output\s), Bool(Result = #False))
        Case GitHub_RefreshButton
          GitHub_RefreshStatus()
        Case GitHub_CommitButton
          Result = GitHub_DoCommit(@Output)
          If Result <> 0 And Trim(Output\s) = ""
            Output\s = LanguagePattern("GitHub", "CommitFailedCode", "%CODE%", Str(Result))
          EndIf
          GitHub_RecordActivity(Language("GitHub", "CommitButton"), Result, Output\s)
          GitHub_RefreshStatus()
          If Result = 0
            GitHub_ManagerStatus(ReplaceString(Language("GitHub", "CommitSuccessStatus"), "%OUTPUT%", Trim(Output\s)))
          Else
            GitHub_ManagerStatus(ReplaceString(Language("GitHub", "CommitFailedStatus"), "%OUTPUT%", Trim(Output\s)), #True)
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
