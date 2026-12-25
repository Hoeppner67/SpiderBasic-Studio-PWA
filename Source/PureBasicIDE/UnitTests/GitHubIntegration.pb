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
