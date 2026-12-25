; --------------------------------------------------------------------------------------------
; ToolBarEx adapter for the IDE toolbar
; --------------------------------------------------------------------------------------------

XIncludeFile "../../Modules/ToolBarExModule.pbi"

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
  Protected i, a, MenuID, ButtonFlags, GadgetFlags, ImageNum, Found, ToolTip$, Index, GitHubManagerIndex, GitHubSyncIndex, OldGadgetList

  If ToolBarExGadget >= 0
    ToolBarEx_Free()
  EndIf

  GadgetFlags = ToolBar::#ToolTips | ToolBar::#AutoResize
  If IconSize = 24
    GadgetFlags | ToolBar::#ImageSize_24
  Else
    GadgetFlags | ToolBar::#ImageSize_32
  EndIf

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

    If Found = #False
      ImageNum = #IMAGE_ToolBar_Missing
    EndIf

    ToolBar::ImageButton(ToolBarExGadget, ImageNum, MenuID, "", "", ButtonFlags)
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
    For i = 1 To #NB_ToolbarMenuItems
      If ToolbarMenuID(i) = #MENU_GitHubManager : GitHubManagerIndex = i : EndIf
      If ToolbarMenuID(i) = #MENU_GitHubSync : GitHubSyncIndex = i : EndIf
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
      ToolBar::ToolTip(ToolBarExGadget, Index, "GitHub-Verwaltung")
    EndIf

    If ToolBarEx_FindCommandIndex(#MENU_GitHubSync) < 0
      If GitHubSyncIndex > 0 And ToolbarMenuIcon(GitHubSyncIndex)
        ToolBar::ImageButton(ToolBarExGadget, ToolbarMenuIcon(GitHubSyncIndex), #MENU_GitHubSync)
      Else
        ToolBar::ImageButton(ToolBarExGadget, #IMAGE_ToolBar_Missing, #MENU_GitHubSync)
      EndIf
      Index = ToolBar::GetIndex(ToolBarExGadget, #MENU_GitHubSync)
      ToolBar::ToolTip(ToolBarExGadget, Index, "GitHub synchronisieren")
    EndIf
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

Procedure ToolBarEx_UpdateGitHubState()
  Protected ManagerIndex, SyncIndex, ManagerTip$, SyncTip$

  CompilerIf #SpiderBasic
    If ToolBarExGadget >= 0
      ManagerIndex = ToolBarEx_FindCommandIndex(#MENU_GitHubManager)
      SyncIndex = ToolBarEx_FindCommandIndex(#MENU_GitHubSync)

      CompilerIf #CompileWindows
        ToolBarEx_DisableCommand(#MENU_GitHubManager, Bool(IsProject = 0 Or ProjectFile$ = ""))
        ToolBarEx_DisableCommand(#MENU_GitHubSync, Bool(GitHub_SyncEnabled = #False))

        If IsProject = 0 Or ProjectFile$ = ""
          ManagerTip$ = "Öffnet die GitHub-Verwaltung für ein SpiderBasic-Projekt."
          SyncTip$ = "Zum Synchronisieren zuerst ein SpiderBasic-Projekt öffnen."
        Else
          If GitHub_GitExe$ = ""
            ManagerTip$ = "Git fehlt. Öffnen, um die Installationsseite von Git for Windows aufzurufen."
          Else
            ManagerTip$ = "GitHub-Repository verwalten."
          EndIf

          If GitHub_GitExe$ = ""
            SyncTip$ = "Git for Windows ist nicht installiert."
          ElseIf GitHub_RepositoryValid = #False
            SyncTip$ = "Kein lokales Git-Repository. Zuerst in der GitHub-Verwaltung initialisieren oder auswählen."
          ElseIf GitHub_AssociationPending
            SyncTip$ = "Ein anderer lokaler Repository-Ordner ist ausgewählt. Zuerst die Zuordnung speichern."
          ElseIf GitHub_Remote$ = ""
            SyncTip$ = "Kein GitHub-Remote zugeordnet. Zuerst die Zuordnung speichern."
          ElseIf GitHub_RepositoryNameIsValid(GitHub_RepositoryName$) = #False
            SyncTip$ = "Der Repository-Name fehlt oder ist ungültig."
          ElseIf GitHub_BranchValid = #False
            SyncTip$ = "Der bevorzugte Branchname ist ungültig."
          ElseIf GitHub_ActiveBranch$ <> GitHub_Branch$
            SyncTip$ = "Der aktive Branch weicht vom bevorzugten Branch ab."
          ElseIf GitHub_SyncEnabled = #False
            SyncTip$ = "Das lokale origin-Remote stimmt nicht mit der gespeicherten Zuordnung überein."
          Else
            SyncTip$ = "Änderungen sicher abrufen und per Fast-Forward synchronisieren."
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
          ToolBar::ToolTip(ToolBarExGadget, ManagerIndex, "GitHub-Integration ist nur unter Windows verfügbar.")
        EndIf
        If SyncIndex >= 0
          ToolBar::ToolTip(ToolBarExGadget, SyncIndex, "GitHub-Integration ist nur unter Windows verfügbar.")
        EndIf
      CompilerEndIf
    EndIf
  CompilerEndIf
EndProcedure
