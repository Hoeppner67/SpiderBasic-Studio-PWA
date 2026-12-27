; --------------------------------------------------------------------------------------------
; ToolBarEx adapter for the IDE toolbar
; --------------------------------------------------------------------------------------------

XIncludeFile "../../Modules/ToolBarExModule.pbi"

; Translate IDE menu command IDs to ToolBarEx button indexes.
Procedure.i ToolBarEx_FindCommandIndex(CommandID.i)
  If ToolBarExGadget >= 0
    ProcedureReturn ToolBar::GetIndex(ToolBarExGadget, CommandID)
  EndIf
  ProcedureReturn -1
EndProcedure

Procedure ToolBarEx_DisableCommand(CommandID.i, State.i)
  Protected Index
  Index = ToolBarEx_FindCommandIndex(CommandID)
  If Index >= 0
    ToolBar::DisableButton(ToolBarExGadget, Index, State)
  EndIf
EndProcedure

Procedure ToolBarEx_SetCommandState(CommandID.i, State.i)
  Protected Index
  Index = ToolBarEx_FindCommandIndex(CommandID)
  If Index >= 0
    ToolBar::SetButtonState(ToolBarExGadget, Index, State)
  EndIf
EndProcedure

Procedure.i ToolBarEx_Create(X.i, Y.i, Width.i, WindowNum.i, IconSize.i)
  Protected i, a, MenuID, ButtonFlags, GadgetFlags, ImageNum, Found, ToolTip$, Index, GitHubManagerIndex, GitHubSyncIndex, ChatGPTIndex, OldGadgetList, ChatGPTSeparatorAdded

  If ToolBarExGadget >= 0
    ToolBarEx_Free()
  EndIf

  GadgetFlags = ToolBar::#ToolTips | ToolBar::#AutoResize
  Select IconSize
    Case 16 : GadgetFlags | ToolBar::#ImageSize_16
    Case 24 : GadgetFlags | ToolBar::#ImageSize_24
    Default : GadgetFlags | ToolBar::#ImageSize_32
  EndSelect

  OldGadgetList = UseGadgetList(WindowID(WindowNum))
  ToolBarExGadget = ToolBar::Gadget(#PB_Any, X, Y, Width, #PB_Ignore, GadgetFlags, WindowNum)
  UseGadgetList(OldGadgetList)
  If IsGadget(ToolBarExGadget) = 0
    ToolBarExGadget = -1
    ToolbarHeight = 0
    ToolbarTopOffset = 0
    ProcedureReturn #False
  EndIf

  ToolbarHeight = ToolBar::Height(ToolBarExGadget)
  ToolbarTopOffset = ToolbarHeight

  ChatGPTSeparatorAdded = #False

  ToolBar::DisableRedraw(ToolBarExGadget, #True)
  ToolBar::SetPostEvent(ToolBarExGadget, #PB_Event_Menu)

  For i = 1 To ToolbarItemCount

    If Toolbar(i)\Name$ = "Separator"
      ToolBar::Separator(ToolBarExGadget)
      Continue
    ElseIf Toolbar(i)\Name$ = "Space"
      ; Native "Space" is a blank, disabled button. Keep it visually blank.
      ToolBar::Spacer(ToolBarExGadget, 18)
      Continue
    EndIf

    MenuID = -1
    ButtonFlags = 0
    ToolTip$ = ""

    If Left(Toolbar(i)\Action$, 4) = "Menu"
      For a = 1 To #NB_ToolbarMenuItems
        If Toolbar(i)\Action$ = ToolbarMenuName$(a)
          MenuID = ToolbarMenuID(a)
          ToolTip$ = Language("MenuItem", Right(ToolbarMenuName$(a), Len(ToolbarMenuName$(a))-5))
          Break
        EndIf
      Next a

    ElseIf Left(Toolbar(i)\Action$, 4) = "Tool"
      ForEach ToolsList()
        If Toolbar(i)\Action$ = "Tool:" + ToolsList()\MenuItemName$
          MenuID = #MENU_AddTools_Start + ListIndex(ToolsList())
          ToolTip$ = Right(Toolbar(i)\Action$, Len(Toolbar(i)\Action$)-5)
          Break
        EndIf
      Next ToolsList()
    EndIf

    If Toolbar(i)\Action$ = "Menu:VisualDesigner" And VisualDesigner$ = ""
      MenuID = -1
    ElseIf Toolbar(i)\Action$ = "Menu:Debugger"
      ButtonFlags | ToolBar::#Toggle
    EndIf

    If MenuID = -1
      Continue
    EndIf

    ; Keep the AI assistant visually separated from the GitHub command group.
    If MenuID = #MENU_ChatGPT And ChatGPTSeparatorAdded = #False
      ToolBar::Separator(ToolBarExGadget)
      ChatGPTSeparatorAdded = #True
    EndIf

    ImageNum = 0
    Found = #False

    If Left(Toolbar(i)\Name$, 8) = "External"
      Toolbar(i)\Image = LoadImage(#PB_Any, Right(Toolbar(i)\Name$, Len(Toolbar(i)\Name$)-9))
      If Toolbar(i)\Image
        ImageNum = Toolbar(i)\Image
        Found = #True
      Else
        MessageRequester(#ProductName$, Language("Misc","ToolbarError") + ":" + #NewLine +
                         Right(Toolbar(i)\Name$, Len(Toolbar(i)\Name$)-9), #FLAG_Error)
      EndIf
    Else
      For a = 1 To #NB_ToolbarMenuItems
        If Toolbar(i)\Name$ = ToolbarMenuName$(a) And ToolbarMenuIcon(a)
          ImageNum = ToolbarMenuIcon(a)
          Found = #True
          Break
        EndIf
      Next a
    EndIf

    CompilerIf #SpiderBasic And #CompileLinuxGtk2 = 0
      If MenuID = #MENU_ChatGPT And Found = #False
        ToolBar::TextButton(ToolBarExGadget, Language("MenuItem", "ChatGPTButton"), MenuID)
      Else
    CompilerEndIf
        If Found = #False
          ImageNum = #IMAGE_ToolBar_Missing
        EndIf
        ToolBar::ImageButton(ToolBarExGadget, ImageNum, MenuID, "", "", ButtonFlags)
    CompilerIf #SpiderBasic And #CompileLinuxGtk2 = 0
      EndIf
    CompilerEndIf
    Index = ToolBar::GetIndex(ToolBarExGadget, MenuID)
    If Index >= 0 And ToolTip$ <> ""
      ToolBar::ToolTip(ToolBarExGadget, Index, RemoveString(ToolTip$, "&"))
    EndIf

    If Toolbar(i)\Action$ = "Menu:Debugger" And *ActiveSource
      ToolBar::SetButtonState(ToolBarExGadget, Index, *ActiveSource\Debugger)
    EndIf

  Next i

  CompilerIf #SpiderBasic
    GitHubManagerIndex = -1
    GitHubSyncIndex = -1
    ChatGPTIndex = -1
    For i = 1 To #NB_ToolbarMenuItems
      If ToolbarMenuID(i) = #MENU_GitHubManager : GitHubManagerIndex = i : EndIf
      If ToolbarMenuID(i) = #MENU_GitHubSync : GitHubSyncIndex = i : EndIf
      If ToolbarMenuID(i) = #MENU_ChatGPT : ChatGPTIndex = i : EndIf
    Next i

    If ToolBarEx_FindCommandIndex(#MENU_GitHubManager) < 0 Or ToolBarEx_FindCommandIndex(#MENU_GitHubSync) < 0
      ToolBar::Separator(ToolBarExGadget)
    EndIf

    If ToolBarEx_FindCommandIndex(#MENU_GitHubManager) < 0
      If GitHubManagerIndex > 0 And ToolbarMenuIcon(GitHubManagerIndex)
        ToolBar::ImageButton(ToolBarExGadget, ToolbarMenuIcon(GitHubManagerIndex), #MENU_GitHubManager)
      Else
        ToolBar::ImageButton(ToolBarExGadget, #IMAGE_ToolBar_Missing, #MENU_GitHubManager)
      EndIf
      Index = ToolBar::GetIndex(ToolBarExGadget, #MENU_GitHubManager)
      ToolBar::ToolTip(ToolBarExGadget, Index, Language("GitHub", "ManagerButton"))
    EndIf

    If ToolBarEx_FindCommandIndex(#MENU_GitHubSync) < 0
      If GitHubSyncIndex > 0 And ToolbarMenuIcon(GitHubSyncIndex)
        ToolBar::ImageButton(ToolBarExGadget, ToolbarMenuIcon(GitHubSyncIndex), #MENU_GitHubSync)
      Else
        ToolBar::ImageButton(ToolBarExGadget, #IMAGE_ToolBar_Missing, #MENU_GitHubSync)
      EndIf
      Index = ToolBar::GetIndex(ToolBarExGadget, #MENU_GitHubSync)
      ToolBar::ToolTip(ToolBarExGadget, Index, Language("GitHub", "SyncButton"))
    EndIf

    CompilerIf #CompileLinuxGtk2 = 0
      If ToolBarEx_FindCommandIndex(#MENU_ChatGPT) < 0
        If ChatGPTSeparatorAdded = #False
          ToolBar::Separator(ToolBarExGadget)
          ChatGPTSeparatorAdded = #True
        EndIf
        If ChatGPTIndex > 0 And ToolbarMenuIcon(ChatGPTIndex)
          ToolBar::ImageButton(ToolBarExGadget, ToolbarMenuIcon(ChatGPTIndex), #MENU_ChatGPT)
        Else
          ToolBar::TextButton(ToolBarExGadget, Language("MenuItem", "ChatGPTButton"), #MENU_ChatGPT)
        EndIf
        Index = ToolBar::GetIndex(ToolBarExGadget, #MENU_ChatGPT)
        ToolBar::ToolTip(ToolBarExGadget, Index, RemoveString(Language("MenuItem", "ChatGPT"), "&"))
      EndIf
    CompilerEndIf
  CompilerEndIf

  ToolBar::DisableRedraw(ToolBarExGadget, #False)

  If CompilerReady = 0
    ToolBarEx_DisableCommand(#MENU_CompileRun, #True)
    ToolBarEx_DisableCommand(#MENU_SyntaxCheck, #True)
  EndIf

  CompilerIf #SpiderBasic
    ToolBarEx_UpdateGitHubState()
  CompilerEndIf

  ProcedureReturn ToolBarExGadget
EndProcedure

Procedure ToolBarEx_Free()
  Protected i, WasActive

  WasActive = Bool(ToolBarExGadget >= 0)
  If WasActive
    ToolBar::Free(ToolBarExGadget)
    ToolBarExGadget = -1

    ; Only external images created by this adapter are owned here.
    ; Theme images remain owned by ThemeManagement.pb.
    For i = 1 To ToolbarItemCount
      If Left(Toolbar(i)\Name$, 8) = "External" And IsImage(Toolbar(i)\Image)
        FreeImage(Toolbar(i)\Image)
      EndIf
      Toolbar(i)\Image = 0
    Next i
  EndIf
EndProcedure

Procedure ToolBarEx_UpdateDebuggerState()
  If *ActiveSource
    ToolBarEx_SetCommandState(#MENU_Debugger, *ActiveSource\Debugger)
  EndIf
EndProcedure

; Keep repository actions and tooltips in sync with the current project.
Procedure ToolBarEx_UpdateGitHubState()
  Protected ManagerIndex, SyncIndex, ManagerTip$, SyncTip$

  CompilerIf #SpiderBasic
    If ToolBarExGadget >= 0
      ManagerIndex = ToolBarEx_FindCommandIndex(#MENU_GitHubManager)
      SyncIndex = ToolBarEx_FindCommandIndex(#MENU_GitHubSync)

      CompilerIf #CompileWindows
        GitHub_Initialize()

        If GitHub_GitExe$ = ""
          ToolBarEx_DisableCommand(#MENU_GitHubManager, #True)
          ToolBarEx_DisableCommand(#MENU_GitHubSync, #True)
          ManagerTip$ = Language("GitHub", "GitNotInstalled")
          SyncTip$ = ManagerTip$
        Else
          ToolBarEx_DisableCommand(#MENU_GitHubManager, #False)
          ToolBarEx_DisableCommand(#MENU_GitHubSync, #False)

          If IsProject = 0 Or ProjectFile$ = ""
            ManagerTip$ = Language("GitHub", "OpenProject")
            SyncTip$ = Language("GitHub", "SyncProjectRequired")
          Else
            ManagerTip$ = Language("GitHub", "ManagerTooltip")

            If GitHub_RepositoryValid = #False
              SyncTip$ = Language("GitHub", "NoRepository")
            ElseIf GitHub_AssociationPending
              SyncTip$ = Language("GitHub", "AssociationPending")
            ElseIf GitHub_Remote$ = ""
              SyncTip$ = Language("GitHub", "NoRemote")
            ElseIf GitHub_RepositoryNameIsValid(GitHub_RepositoryName$) = #False
              SyncTip$ = Language("GitHub", "InvalidRepositoryName")
            ElseIf GitHub_BranchValid = #False
              SyncTip$ = Language("GitHub", "InvalidBranch")
            ElseIf GitHub_ActiveBranch$ <> GitHub_Branch$
              SyncTip$ = Language("GitHub", "BranchMismatch")
            ElseIf GitHub_SyncEnabled = #False
              SyncTip$ = Language("GitHub", "RemoteMismatch")
            Else
              SyncTip$ = Language("GitHub", "SyncReady")
            EndIf
          EndIf
        EndIf

        If ManagerIndex >= 0
          ToolBar::ToolTip(ToolBarExGadget, ManagerIndex, ManagerTip$)
        EndIf
        If SyncIndex >= 0
          ToolBar::ToolTip(ToolBarExGadget, SyncIndex, SyncTip$)
        EndIf
      CompilerElse
        ToolBarEx_DisableCommand(#MENU_GitHubManager, #True)
        ToolBarEx_DisableCommand(#MENU_GitHubSync, #True)
        If ManagerIndex >= 0
          ToolBar::ToolTip(ToolBarExGadget, ManagerIndex, Language("GitHub", "WindowsOnly"))
        EndIf
        If SyncIndex >= 0
          ToolBar::ToolTip(ToolBarExGadget, SyncIndex, Language("GitHub", "WindowsOnly"))
        EndIf
      CompilerEndIf
    EndIf
  CompilerEndIf
EndProcedure
