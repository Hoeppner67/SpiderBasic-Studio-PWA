; ToolBarEx theme integration test
; Run from the repository root with PureBasic 6.50.
; This test is intentionally standalone: it does not change the IDE toolbar.

XIncludeFile "../Modules/ToolBarExModule.pbi"
XIncludeFile "../Modules/UseSVGImageModule.pbi"

EnableExplicit

Enumeration 1
  #Window
  #ToolBar
EndEnumeration

Enumeration 100
  #TB_Open
  #TB_Paste
  #TB_Debugger
  #TB_Run
EndEnumeration

Enumeration 1
  #IMG_Open
  #IMG_Paste
  #IMG_Debugger
  #IMG_Run
EndEnumeration

Define Event.i

; Load the same SVG assets used by TablerTheme.
SVG::Load(#IMG_Open,     "Source/PureBasicIDE/data/TablerTheme/file-open.svg", #False, #PB_Image_Transparent, 32, 32)
SVG::Load(#IMG_Paste,    "Source/PureBasicIDE/data/TablerTheme/clipboard.svg", #False, #PB_Image_Transparent, 32, 32)
SVG::Load(#IMG_Debugger, "Source/PureBasicIDE/data/TablerTheme/bug.svg", #False, #PB_Image_Transparent, 32, 32)
SVG::Load(#IMG_Run,      "Source/PureBasicIDE/data/TablerTheme/play.svg", #False, #PB_Image_Transparent, 32, 32)

If OpenWindow(#Window, 0, 0, 720, 180, "ToolBarEx – Tabler SVG test", #PB_Window_SystemMenu | #PB_Window_ScreenCentered | #PB_Window_SizeGadget)

  ToolBar::Gadget(#ToolBar, 0, 0, WindowWidth(#Window), 52, ToolBar::#ImageSize_32 | ToolBar::#AutoResize | ToolBar::#ToolTips, #Window)

  ToolBar::DisableRedraw(#ToolBar, #True)
  ToolBar::ImageButton(#ToolBar, #IMG_Open, #TB_Open, "Open", "open")
  ToolBar::Separator(#ToolBar)
  ToolBar::ImageButton(#ToolBar, #IMG_Paste, #TB_Paste, "Paste", "paste")
  ToolBar::Separator(#ToolBar)
  ToolBar::ImageButton(#ToolBar, #IMG_Debugger, #TB_Debugger, "Debugger", "debugger")
  ToolBar::ImageButton(#ToolBar, #IMG_Run, #TB_Run, "Run", "run")
  ToolBar::DisableRedraw(#ToolBar, #False)

  ToolBar::SetPostEvent(#ToolBar, #PB_Event_Menu)

  Repeat
    Event = WaitWindowEvent()

    Select Event
      Case #PB_Event_Menu
        Select EventMenu()
          Case #TB_Open
            Debug "ToolBarEx: Open"
          Case #TB_Paste
            Debug "ToolBarEx: Paste"
          Case #TB_Debugger
            Debug "ToolBarEx: Debugger"
          Case #TB_Run
            Debug "ToolBarEx: Run"
        EndSelect

      Case #PB_Event_CloseWindow
        Break
    EndSelect
  ForEver

  ToolBar::Free(#ToolBar)
EndIf

SVG::Free(#IMG_Open)
SVG::Free(#IMG_Paste)
SVG::Free(#IMG_Debugger)
SVG::Free(#IMG_Run)
