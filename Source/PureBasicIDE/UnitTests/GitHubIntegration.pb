; --------------------------------------------------------------------------------------------
;  Copyright (c) Fantaisie Software. All rights reserved.
;  Dual licensed under the GPL and Fantaisie Software licenses.
;  See LICENSE and LICENSE-FANTAISIE in the project root for license information.
; --------------------------------------------------------------------------------------------

#SpiderBasic = 1
PureUnitOptions(MainCode, ThreadOnly)
XIncludeFile "TestEnvironment.pbi"

Procedure.i CreateGitHubTestRepository(Path$)
  Protected Output.String

  GitHub_Initialize()
  If GitHub_GitExe$ = "" Or CreateDirectory(Path$) = #False
    ProcedureReturn #False
  EndIf
  If GitHub_RunGit("init", Path$, @Output) <> 0
    ProcedureReturn #False
  EndIf
  If GitHub_RunGit("symbolic-ref HEAD refs/heads/main", Path$, @Output) <> 0
    ProcedureReturn #False
  EndIf
  If GitHub_RunGit("-c user.name=UnitTest -c user.email=unit@example.invalid commit --allow-empty -m unit-test",
                   Path$, @Output) <> 0
    ProcedureReturn #False
  EndIf

  ProcedureReturn #True
EndProcedure

ProcedureUnit GitHubIgnoreAddsLiteralRootRelativeRule()
  Protected Path$, IgnoreFile$, File, Output.String, Content$
  Path$ = UnitTestDirectory$ + "GitHubIgnore"
  Assert(CreateGitHubTestRepository(Path$), "Could not create the ignore test repository.")
  CreateDirectory(Path$ + #Separator + "folder")
  IgnoreFile$ = Path$ + #Separator + ".gitignore"
  File = CreateFile(#PB_Any, IgnoreFile$)
  Assert(File <> 0)
  Assert(WriteString(File, "# existing" + #CRLF$ + "other", #PB_UTF8))
  CloseFile(File)
  Assert(GitHub_AppendIgnore(Path$, "folder/[test] # file.txt", @Output), Output\s)
  File = ReadFile(#PB_Any, IgnoreFile$)
  Assert(File <> 0)
  Content$ = ReadString(File, #PB_UTF8) + "|" + ReadString(File, #PB_UTF8) + "|" + ReadString(File, #PB_UTF8)
  CloseFile(File)
  AssertString(Content$, "# existing|other|/folder/\[test\]\ #\ file.txt")
  Assert(GitHub_AppendIgnore(Path$, "folder/[test] # file.txt", @Output) = 2)
  Assert(GitHub_RunGit("check-ignore --no-index -q -- " +
                      GitHub_Quote("folder/[test] # file.txt"), Path$, @Output) = 0)
  Assert(GitHub_RunGit("check-ignore --no-index -q -- " +
                      GitHub_Quote("folder/t # file.txt"), Path$, @Output) = 1)
  Assert(GitHub_AppendIgnore(Path$, "invalid" + #LF$ + "name", @Output) = #False)
EndProcedureUnit

ProcedureUnit GitHubRemoteValidationAcceptsCredentialFreeUrls()
  Assert(GitHub_RemoteIsSafe("https://github.com/owner/repository.git"))
  Assert(GitHub_RemoteIsSafe("ssh://git@github.com/owner/repository.git"))
  Assert(GitHub_RemoteIsSafe("git@github.com:owner/repository.git"))
  AssertString(GitHub_RepositoryNameFromRemote("https://github.com/owner/repository.git"), "repository")
EndProcedureUnit

ProcedureUnit GitHubRemoteValidationRejectsCredentialsAndUrlDecorations()
  Assert(GitHub_RemoteIsSafe("https://user@example.com/owner/repository.git") = #False)
  Assert(GitHub_RemoteIsSafe("https://github.com/owner/repository.git?token=hidden") = #False)
  Assert(GitHub_RemoteIsSafe("https://github.com/owner/repository.git#fragment") = #False)
EndProcedureUnit

ProcedureUnit GitHubAccountPreferenceIsLocalAndCanBeCleared()
  Protected Path$, OtherPath$, Output.String
  Path$ = UnitTestDirectory$ + "GitHubAccountPreference"
  OtherPath$ = UnitTestDirectory$ + "GitHubAccountOther"
  Assert(CreateGitHubTestRepository(Path$), "Could not create the account test repository.")
  Assert(CreateGitHubTestRepository(OtherPath$), "Could not create the second repository.")
  Assert(GitHub_ReadAccount(Path$, @Output) = 0)
  AssertString(Output\s, "")
  Assert(GitHub_WriteAccount(Path$, "test-user", @Output) = 0, Output\s)
  Assert(GitHub_RunGit("config --get-urlmatch credential.username https://github.com/owner/repo", Path$, @Output) = 0, Output\s)
  AssertString(Output\s, "test-user")
  Assert(GitHub_ReadAccount(OtherPath$, @Output) = 0)
  AssertString(Output\s, "", "The other repository must not acquire the preference.")
  Assert(GitHub_WriteAccount(Path$, "other-user", @Output) = 0, Output\s)
  Assert(GitHub_WriteAccount(Path$, "bad account", @Output) <> 0, "Invalid account names must be rejected.")
  Assert(GitHub_ReadAccount(Path$, @Output) = 0)
  AssertString(Output\s, "other-user")
  Assert(GitHub_WriteAccount(Path$, "", @Output) = 0, Output\s)
  Assert(GitHub_ReadAccount(Path$, @Output) = 0)
  AssertString(Output\s, "")
  Assert(GitHub_WriteAccount(Path$, "", @Output) = 0, "Clearing an absent preference must succeed.")
  Assert(GitHub_RunGit("config --local credential.https://github.com.username " + GitHub_Quote(""), Path$, @Output) = 0)
  Assert(GitHub_WriteAccount(Path$, "", @Output) = 0, Output\s)
  Assert(GitHub_RunGit("config --local --get credential.https://github.com.username", Path$, @Output) = 1,
         "Clearing must remove even an explicitly empty local preference.")
EndProcedureUnit

ProcedureUnit GitHubActivityLogKeepsNewestResultsAndOutput()
  Protected Text$, i

  ClearList(GitHub_ActivityLog())
  GitHub_RecordActivity("Fetch", 0, "fetch output")
  GitHub_RecordActivity("Push", 2, "push failed" + #NewLine + "details")
  Text$ = GitHub_ActivityText()
  Assert(FindString(Text$, "Push") < FindString(Text$, "Fetch"), "Newest action must appear first.")
  Assert(FindString(Text$, "push failed" + #NewLine + "details") > 0, "Multiline output must be retained.")
  Assert(FindString(Text$, LanguagePattern("GitHub", "LastActionFailed", "%ACTION%", "Push")) > 0)
  GitHub_RecordActivity("Pull", 0, "")
  Assert(FindString(GitHub_ActivityText(), Language("GitHub", "GitOperationSucceeded")) > 0)
  GitHub_RecordActivity("Push", 3, "")
  Assert(FindString(GitHub_ActivityText(), LanguagePattern("GitHub", "GitOperationFailedCode", "%CODE%", "3")) > 0)

  For i = 1 To 100
    GitHub_RecordActivity("Fetch", 0, "entry " + Str(i))
  Next i
  Assert(ListSize(GitHub_ActivityLog()) = 100)
  Assert(FindString(GitHub_ActivityText(), "push failed") = 0, "Old entries must be discarded.")
  ClearList(GitHub_ActivityLog())
  AssertString(GitHub_ActivityText(), "")
EndProcedureUnit

ProcedureUnit GitHubRepositoryNameFollowsValidRemote()
  Protected Window

  Window = OpenWindow(#PB_Any, 0, 0, 300, 80, "", #PB_Window_Invisible)
  Assert(Window <> 0, "A temporary test window could not be created.")
  GitHub_RepositoryGadget = StringGadget(#PB_Any, 0, 0, 290, 24, "old name")
  GitHub_RemoteGadget = StringGadget(#PB_Any, 0, 30, 290, 24, "https://github.com/owner/")
  AssertString(GitHub_UpdateRepositoryName(), "")
  AssertString(GetGadgetText(GitHub_RepositoryGadget), "old name")

  SetGadgetText(GitHub_RemoteGadget, "https://github.com/owner/SpiderBasic-Studio-PWA.git")
  AssertString(GitHub_UpdateRepositoryName(), "SpiderBasic-Studio-PWA")
  AssertString(GetGadgetText(GitHub_RepositoryGadget), "SpiderBasic-Studio-PWA")
  SetGadgetText(GitHub_RemoteGadget, "git@github.com:owner/other.git")
  AssertString(GitHub_UpdateRepositoryName(), "other")
  AssertString(GetGadgetText(GitHub_RepositoryGadget), "other")
  SetGadgetText(GitHub_RemoteGadget, "https://user@github.com/owner/unsafe.git")
  AssertString(GitHub_UpdateRepositoryName(), "")
  AssertString(GetGadgetText(GitHub_RepositoryGadget), "other")
  CloseWindow(Window)
  GitHub_RepositoryGadget = 0
  GitHub_RemoteGadget = 0
EndProcedureUnit

ProcedureUnit GitHubRepositoryPathHasNoTrailingLineBreak()
  Protected Path$, Output.String

  Path$ = UnitTestDirectory$ + "GitHubOutputPath"
  Assert(CreateGitHubTestRepository(Path$), "A temporary local Git repository could not be created.")
  Assert(GitHub_RunGit("rev-parse --show-toplevel --show-toplevel", Path$, @Output) = 0)
  AssertString(Output\s, ReplaceString(Path$, "\", "/") + #NewLine + ReplaceString(Path$, "\", "/"))
  GitHub_RepoRoot$ = Path$
  Assert(GitHub_CheckRepository())
  Assert(FileSize(GitHub_RepoRoot$) = -2, "The Git-reported repository root must be a valid directory.")
  AssertString(GitHub_CurrentBranch(), "main")
EndProcedureUnit

ProcedureUnit GitHubLegacyPathRemovesTrailingLineBreak()
  Protected Path$

  Path$ = UnitTestDirectory$ + "Legacy Path"
  AssertString(GitHub_NormalizePath(" " + Path$ + Chr(13) + Chr(10) + " "), Path$)
EndProcedureUnit

ProcedureUnit GitHubRelativeRootUsesProjectDirectoryAsBase()
  CompilerIf #CompileWindows
    AssertString(GitHub_RelativeRoot("C:\work\repo\project\", "C:\work\repo"), "..\")
    AssertString(GitHub_RelativeRoot("C:\work\repo\", "C:\work\repo"), "")
    AssertString(GitHub_RelativeRoot("C:\work\repo\", "C:\work\repo\sub"), "sub\")
  CompilerEndIf
EndProcedureUnit

ProcedureUnit GitHubSwitchToCurrentBranchSucceeds()
  Protected Path$, Output.String, Window, Result

  Path$ = UnitTestDirectory$ + "GitHubCurrentBranch"
  Assert(CreateGitHubTestRepository(Path$), "A temporary local Git repository could not be created.")
  Window = OpenWindow(#PB_Any, 0, 0, 180, 40, "", #PB_Window_Invisible)
  Assert(Window <> 0, "A temporary test window could not be created.")
  GitHub_BranchGadget = StringGadget(#PB_Any, 0, 0, 160, 24, "main")
  GitHub_RepoRoot$ = Path$
  GitHub_Branch$ = "main"
  GitHub_Remote$ = ""
  GitHub_AssociationPending = #True
  GitHub_RemoteValid = #False
  ToolBarExGadget = -1

  Result = GitHub_DoSwitchBranch(@Output)
  CloseWindow(Window)
  GitHub_BranchGadget = 0
  Assert(Result = #True, Output\s)
EndProcedureUnit

ProcedureUnit GitHubSwitchToMissingBranchFails()
  Protected Path$, Output.String, Window, Result

  Path$ = UnitTestDirectory$ + "GitHubMissingBranch"
  Assert(CreateGitHubTestRepository(Path$), "A temporary local Git repository could not be created.")
  Window = OpenWindow(#PB_Any, 0, 0, 180, 40, "", #PB_Window_Invisible)
  Assert(Window <> 0, "A temporary test window could not be created.")
  GitHub_BranchGadget = StringGadget(#PB_Any, 0, 0, 160, 24, "feature")
  GitHub_RepoRoot$ = Path$
  GitHub_Branch$ = "main"
  GitHub_Remote$ = ""
  GitHub_AssociationPending = #True
  GitHub_RemoteValid = #False
  ToolBarExGadget = -1

  Result = GitHub_DoSwitchBranch(@Output)
  CloseWindow(Window)
  GitHub_BranchGadget = 0
  Assert(Result = #False, "A missing local branch was reported as a successful switch.")
EndProcedureUnit

ProcedureUnit GitHubCommitIncludesOnlyCheckedFiles()
  Protected Path$, Output.String, Window, File, Index
  Protected SelectedIndex = -1, UnselectedIndex = -1, NewFileIndex = -1
  Protected Result

  Path$ = UnitTestDirectory$ + "GitHubSelectiveCommit"
  Assert(CreateGitHubTestRepository(Path$), "A temporary local Git repository could not be created.")
  Assert(GitHub_RunGit("config user.name UnitTest", Path$, @Output) = 0, Output\s)
  Assert(GitHub_RunGit("config user.email unit@example.invalid", Path$, @Output) = 0, Output\s)

  File = CreateFile(#PB_Any, Path$ + #Separator + "selected.txt", #PB_UTF8)
  Assert(File <> 0, "The selected test file could not be created.")
  WriteString(File, "selected-base")
  CloseFile(File)
  File = CreateFile(#PB_Any, Path$ + #Separator + "unselected.txt", #PB_UTF8)
  Assert(File <> 0, "The unselected test file could not be created.")
  WriteString(File, "unselected-base")
  CloseFile(File)
  Assert(GitHub_RunGit("add --all", Path$, @Output) = 0, Output\s)
  Assert(GitHub_RunGit("commit -m baseline", Path$, @Output) = 0, Output\s)

  File = CreateFile(#PB_Any, Path$ + #Separator + "selected.txt", #PB_UTF8)
  Assert(File <> 0, "The selected test file could not be changed.")
  WriteString(File, "selected-change")
  CloseFile(File)
  File = CreateFile(#PB_Any, Path$ + #Separator + "unselected.txt", #PB_UTF8)
  Assert(File <> 0, "The unselected test file could not be changed.")
  WriteString(File, "unselected-change")
  CloseFile(File)
  Assert(GitHub_RunGit("add -- unselected.txt", Path$, @Output) = 0, Output\s)
  File = CreateFile(#PB_Any, Path$ + #Separator + "new file.txt", #PB_UTF8)
  Assert(File <> 0, "The new test file could not be created.")
  WriteString(File, "new-content")
  CloseFile(File)

  Window = OpenWindow(#PB_Any, 0, 0, 320, 180, "", #PB_Window_Invisible)
  Assert(Window <> 0, "A temporary test window could not be created.")
  GitHub_RepoRoot$ = Path$
  GitHub_Branch$ = "main"
  GitHub_Remote$ = ""
  GitHub_SyncEnabled = #False
  GitHub_RepositoryValid = #True
  GitHub_ChangedFilesGadget = ListIconGadget(#PB_Any, 0, 0, 300, 120, "Status", 60, #PB_ListIcon_CheckBoxes)
  AddGadgetColumn(GitHub_ChangedFilesGadget, 1, "File", 220)
  GitHub_CommitMessageGadget = StringGadget(#PB_Any, 0, 130, 200, 24, "select one")
  GitHub_RefreshChangedFiles()
  Assert(CountGadgetItems(GitHub_ChangedFilesGadget) = 3)

  For Index = 0 To CountGadgetItems(GitHub_ChangedFilesGadget) - 1
    Assert(GetGadgetItemState(GitHub_ChangedFilesGadget, Index) & #PB_ListIcon_Checked,
           "Changed files should be selected for commit by default.")
    If GetGadgetItemText(GitHub_ChangedFilesGadget, Index, 1) = "selected.txt"
      SelectedIndex = Index
    ElseIf GetGadgetItemText(GitHub_ChangedFilesGadget, Index, 1) = "unselected.txt"
      UnselectedIndex = Index
    ElseIf GetGadgetItemText(GitHub_ChangedFilesGadget, Index, 1) = "new file.txt"
      NewFileIndex = Index
    EndIf
  Next
  Assert(SelectedIndex >= 0 And UnselectedIndex >= 0 And NewFileIndex >= 0,
         "All modified and untracked files must be listed.")

  SetGadgetItemState(GitHub_ChangedFilesGadget, SelectedIndex, 0)
  SetGadgetItemState(GitHub_ChangedFilesGadget, UnselectedIndex, 0)
  SetGadgetItemState(GitHub_ChangedFilesGadget, NewFileIndex, 0)
  Result = GitHub_DoCommit(@Output)
  Assert(Result = -5, "A commit with no checked files must be rejected.")
  GitHub_RefreshChangedFiles()
  For Index = 0 To CountGadgetItems(GitHub_ChangedFilesGadget) - 1
    Assert((GetGadgetItemState(GitHub_ChangedFilesGadget, Index) & #PB_ListIcon_Checked) = 0,
           "Refreshing changed files must preserve unchecked selections.")
  Next

  SetGadgetItemState(GitHub_ChangedFilesGadget, SelectedIndex, #PB_ListIcon_Checked)
  SetGadgetItemState(GitHub_ChangedFilesGadget, NewFileIndex, #PB_ListIcon_Checked)
  GitHub_RefreshChangedFiles()
  Assert(GetGadgetItemState(GitHub_ChangedFilesGadget, SelectedIndex) & #PB_ListIcon_Checked,
         "Refreshing changed files must preserve checked selections.")
  Assert(GetGadgetItemData(GitHub_ChangedFilesGadget, SelectedIndex) <> 0,
         "Refreshed entries must keep their file data for the diff preview.")
  Result = GitHub_DoCommit(@Output)
  Assert(Result = 0, Output\s)
  Assert(GitHub_RunGit("show HEAD:selected.txt", Path$, @Output) = 0, Output\s)
  AssertString(Output\s, "selected-change")
  Assert(GitHub_RunGit("show " + GitHub_Quote("HEAD:new file.txt"), Path$, @Output) = 0, Output\s)
  AssertString(Output\s, "new-content")
  Assert(GitHub_RunGit("show HEAD:unselected.txt", Path$, @Output) = 0, Output\s)
  AssertString(Output\s, "unselected-base")
  Assert(GitHub_RunGit("diff --cached --quiet -- unselected.txt", Path$, @Output) = 1,
         "The unchecked file's staged changes must remain staged.")

  CloseWindow(Window)
  GitHub_ChangedFilesGadget = 0
  GitHub_CommitMessageGadget = 0
EndProcedureUnit

ProcedureUnit GitHubDiffPreviewColorsAddedAndRemovedLines()
  Protected Window, Gadget, Text$

  Window = OpenWindow(#PB_Any, 0, 0, 320, 120, "", #PB_Window_Invisible)
  Assert(Window <> 0, "A temporary test window could not be created.")
  Gadget = ScintillaGadget(#PB_Any, 0, 0, 300, 100, #Null)
  Assert(Gadget <> 0, "A temporary Scintilla gadget could not be created.")
  GitHub_DiffGadget = Gadget
  GitHub_ConfigureDiffPreview()

  Text$ = "+++ b/file.txt" + #LF$ + "@@ -1 +1 @@" + #LF$ + "-removed" + #LF$ + "+added"
  GitHub_SetDiffText(Text$)
  ; A second update must replace the text although the preview is read-only.
  GitHub_SetDiffText(Text$)
  Assert(ScintillaSendMessage(Gadget, #SCI_GETLENGTH, 0, 0) = StringByteLength(Text$, #PB_UTF8),
         "The preview must contain the complete diff.")
  Assert(ScintillaSendMessage(Gadget, #SCI_GETSTYLEAT, 0, 0) = 0,
         "Diff file headers must not be styled as added lines.")
  Assert(ScintillaSendMessage(Gadget, #SCI_GETSTYLEAT, 27, 0) = #GitHub_DiffStyleRemoved,
         "Removed lines must use the red diff style.")
  Assert(ScintillaSendMessage(Gadget, #SCI_GETSTYLEAT, 36, 0) = #GitHub_DiffStyleAdded,
         "Added lines must use the green diff style.")

  CloseWindow(Window)
  GitHub_DiffGadget = 0
EndProcedureUnit
