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
