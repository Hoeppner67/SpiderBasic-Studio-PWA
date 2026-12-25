; ToolBarEx theme integration test
; Run from the Examples directory with PureBasic 6.50 (the IDE default working directory).
; This test is intentionally standalone: it does not change the IDE toolbar.
;
; The four SVG files are checked individually before they are passed to ToolBarEx.
; The same images are also shown in ImageGadgets below the toolbar.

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

Enumeration 1
  #Preview_Open
  #Preview_Paste
  #Preview_Debugger
  #Preview_Run
  #Status_Open
  #Status_Paste
  #Status_Debugger
  #Status_Run
EndEnumeration

Define Event.i
Define.i LoadedOpen, LoadedPaste, LoadedDebugger, LoadedRun
Define.s BasePath, StatusText

BasePath = "../Portable/Themes/TablerTheme/"

; Load and validate each SVG independently. A failed image is not added
; to the toolbar, so the test cannot silently pass invalid image handles.
LoadedOpen = SVG::Load(#IMG_Open, BasePath + "file-open.svg", #False, #PB_Image_Transparent, 32, 32)
LoadedPaste = SVG::Load(#IMG_Paste, BasePath + "clipboard.svg", #False, #PB_Image_Transparent, 32, 32)
LoadedDebugger = SVG::Load(#IMG_Debugger, BasePath + "bug.svg", #False, #PB_Image_Transparent, 32, 32)
LoadedRun = SVG::Load(#IMG_Run, BasePath + "play.svg", #False, #PB_Image_Transparent, 32, 32)

LoadedOpen = Bool(LoadedOpen <> 0 And IsImage(#IMG_Open))
LoadedPaste = Bool(LoadedPaste <> 0 And IsImage(#IMG_Paste))
LoadedDebugger = Bool(LoadedDebugger <> 0 And IsImage(#IMG_Debugger))
LoadedRun = Bool(LoadedRun <> 0 And IsImage(#IMG_Run))

Debug "ToolBarEx SVG test"
Debug "Working directory: " + GetCurrentDirectory()
Debug "file-open.svg: " + Str(LoadedOpen) + " (return=" + Str(IsImage(#IMG_Open)) + ")"
Debug "clipboard.svg: " + Str(LoadedPaste) + " (return=" + Str(IsImage(#IMG_Paste)) + ")"
Debug "bug.svg: " + Str(LoadedDebugger) + " (return=" + Str(IsImage(#IMG_Debugger)) + ")"
Debug "play.svg: " + Str(LoadedRun) + " (return=" + Str(IsImage(#IMG_Run)) + ")"

If OpenWindow(#Window, 0, 0, 760, 230, "ToolBarEx – Tabler SVG test", #PB_Window_SystemMenu | #PB_Window_ScreenCentered | #PB_Window_SizeGadget)

  ToolBar::Gadget(#ToolBar, 0, 0, WindowWidth(#Window), 52, ToolBar::#ImageSize_32 | ToolBar::#AutoResize | ToolBar::#ToolTips, #Window)

  ToolBar::DisableRedraw(#ToolBar, #True)
  If LoadedOpen
    ToolBar::ImageButton(#ToolBar, #IMG_Open, #TB_Open, "Open", "open")
  EndIf
  ToolBar::Separator(#ToolBar)
  If LoadedPaste
    ToolBar::ImageButton(#ToolBar, #IMG_Paste, #TB_Paste, "Paste", "paste")
  EndIf
  ToolBar::Separator(#ToolBar)
  If LoadedDebugger
    ToolBar::ImageButton(#ToolBar, #IMG_Debugger, #TB_Debugger, "Debugger", "debugger", ToolBar::#Toggle)
  EndIf
  If LoadedRun
    ToolBar::ImageButton(#ToolBar, #IMG_Run, #TB_Run, "Run", "run")
  EndIf
  ToolBar::DisableRedraw(#ToolBar, #False)
  ; Use ToolBarEx custom gadget events in this standalone test.
  ; This avoids routing the test through the IDE/menu event mechanism.
  ; Debugger button is item index 4 (Open, Separator, Paste, Separator, Debugger).
  ToolBar::SetButtonState(#ToolBar, 4, #False)

  ; Independent image previews: if these are blank as well, the problem
  ; is in SVG loading/rendering rather than in ToolBarEx drawing.
  TextGadget(#Status_Open, 20, 72, 160, 20, "file-open.svg: " + Bool(LoadedOpen))
  TextGadget(#Status_Paste, 205, 72, 160, 20, "clipboard.svg: " + Bool(LoadedPaste))
  TextGadget(#Status_Debugger, 390, 72, 160, 20, "bug.svg: " + Bool(LoadedDebugger))
  TextGadget(#Status_Run, 575, 72, 160, 20, "play.svg: " + Bool(LoadedRun))

  ImageGadget(#Preview_Open, 20, 98, 120, 100, 0)
  ImageGadget(#Preview_Paste, 205, 98, 120, 100, 0)
  ImageGadget(#Preview_Debugger, 390, 98, 120, 100, 0)
  ImageGadget(#Preview_Run, 575, 98, 120, 100, 0)

  If LoadedOpen : SetGadgetState(#Preview_Open, ImageID(#IMG_Open)) : EndIf
  If LoadedPaste : SetGadgetState(#Preview_Paste, ImageID(#IMG_Paste)) : EndIf
  If LoadedDebugger : SetGadgetState(#Preview_Debugger, ImageID(#IMG_Debugger)) : EndIf
  If LoadedRun : SetGadgetState(#Preview_Run, ImageID(#IMG_Run)) : EndIf

  Repeat
    Event = WaitWindowEvent()

    Select Event
      Case ToolBar::#Event_Gadget
        Debug "ToolBarEx event: index=" + Str(EventData())
        Select ToolBar::EventNumber(#ToolBar)
          Case #TB_Open
            Debug "ToolBarEx: Open"
          Case #TB_Paste
            Debug "ToolBarEx: Paste"
          Case #TB_Debugger
            Debug "ToolBarEx: Debugger event state=" + Str(ToolBar::EventState(#ToolBar))
            Debug "ToolBarEx: Debugger button state=" + Str(ToolBar::GetButtonState(#ToolBar, 4))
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
