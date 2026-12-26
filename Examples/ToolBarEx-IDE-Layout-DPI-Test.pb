; ToolBarEx IDE-like layout and DPI test
; Run from the Examples directory.
; Compares 16/24/32 px toolbar icon sizes using the same SVG assets.
; Resize the window and, if possible, repeat at different Windows display scales.
; This is a standalone test; it does not modify the IDE toolbar.

XIncludeFile "../Modules/ToolBarExModule.pbi"
XIncludeFile "../Modules/UseSVGImageModule.pbi"

EnableExplicit

Enumeration 1
  #Window
  #Toolbar16
  #Toolbar24
  #Toolbar32
EndEnumeration

Enumeration 100
  #IMG_New
  #IMG_Open
  #IMG_Save
  #IMG_Undo
  #IMG_Redo
  #IMG_Play
  #IMG_Bug
  #IMG_Stop
  #IMG_Paste
EndEnumeration

Enumeration 200
  #EVT_New
  #EVT_Open
  #EVT_Save
  #EVT_Undo
  #EVT_Redo
  #EVT_Play
  #EVT_Bug
  #EVT_Stop
  #EVT_Paste
EndEnumeration

Define.i Event, Loaded
Define.s BasePath
Define.i i

BasePath = "../Portable/Themes/TablerTheme/"

Procedure.i LoadTestIcon(Image.i, File.s)
  ProcedureReturn SVG::Load(Image, "../Portable/Themes/TablerTheme/" + File, #False, $FFFFFF, 32, 32)
EndProcedure

Loaded = #True
; SVG::Load() returns the image handle, not a Boolean.
; Therefore do not combine its return value with bitwise AND.
If LoadTestIcon(#IMG_New, "file-plus.svg") = 0 : Loaded = #False : EndIf
If LoadTestIcon(#IMG_Open, "file-open.svg") = 0 : Loaded = #False : EndIf
If LoadTestIcon(#IMG_Save, "save.svg") = 0 : Loaded = #False : EndIf
If LoadTestIcon(#IMG_Undo, "undo.svg") = 0 : Loaded = #False : EndIf
If LoadTestIcon(#IMG_Redo, "redo.svg") = 0 : Loaded = #False : EndIf
If LoadTestIcon(#IMG_Play, "play.svg") = 0 : Loaded = #False : EndIf
If LoadTestIcon(#IMG_Bug, "bug.svg") = 0 : Loaded = #False : EndIf
If LoadTestIcon(#IMG_Stop, "close.svg") = 0 : Loaded = #False : EndIf
If LoadTestIcon(#IMG_Paste, "clipboard.svg") = 0 : Loaded = #False : EndIf

For i = #IMG_New To #IMG_Paste
  Debug "SVG image " + Str(i) + ": " + Str(IsImage(i))
Next i

Debug "ToolBarEx IDE-like layout / DPI test"
Debug "Working directory: " + GetCurrentDirectory()

If Not Loaded
  Debug "ERROR: At least one Tabler SVG could not be loaded."
Else
  Debug "All nine SVG icons loaded successfully."
  Debug "DesktopScaledX: 16=" + Str(DesktopScaledX(16)) + ", 24=" + Str(DesktopScaledX(24)) + ", 32=" + Str(DesktopScaledX(32))
  Debug "DesktopScaledY: 16=" + Str(DesktopScaledY(16)) + ", 24=" + Str(DesktopScaledY(24)) + ", 32=" + Str(DesktopScaledY(32))
  Debug "Loaded SVG dimensions (first icon): " + Str(ImageWidth(#IMG_New)) + " x " + Str(ImageHeight(#IMG_New))

  If OpenWindow(#Window, 0, 0, 900, 330, "ToolBarEx - IDE layout / DPI test", #PB_Window_SystemMenu | #PB_Window_SizeGadget | #PB_Window_ScreenCentered)

    TextGadget(#PB_Any, 16, 12, 500, 20, "32 px - standard IDE toolbar size")
    ToolBar::Gadget(#Toolbar32, 0, 36, WindowWidth(#Window), 48, ToolBar::#ImageSize_32 | ToolBar::#AutoResize | ToolBar::#ToolTips, #Window)
    ToolBar::ImageButton(#Toolbar32, #IMG_New,   #EVT_New,   "New")
    ToolBar::ImageButton(#Toolbar32, #IMG_Open,  #EVT_Open,  "Open")
    ToolBar::ImageButton(#Toolbar32, #IMG_Save,  #EVT_Save,  "Save")
    ToolBar::Separator(#Toolbar32)
    ToolBar::ImageButton(#Toolbar32, #IMG_Undo,  #EVT_Undo,  "Undo")
    ToolBar::ImageButton(#Toolbar32, #IMG_Redo,  #EVT_Redo,  "Redo")
    ToolBar::Separator(#Toolbar32)
    ToolBar::ImageButton(#Toolbar32, #IMG_Play,  #EVT_Play,  "Compile / Run")
    ToolBar::ImageButton(#Toolbar32, #IMG_Bug,   #EVT_Bug,   "Debugger")
    ToolBar::ImageButton(#Toolbar32, #IMG_Stop,  #EVT_Stop,  "Stop")
    ToolBar::ImageButton(#Toolbar32, #IMG_Paste, #EVT_Paste, "Paste")
    ToolBar::SetPostEvent(#Toolbar32, #PB_Event_Menu)

    TextGadget(#PB_Any, 16, 104, 500, 20, "24 px - compact toolbar")
    ToolBar::Gadget(#Toolbar24, 0, 128, WindowWidth(#Window), 42, ToolBar::#ImageSize_24 | ToolBar::#AutoResize | ToolBar::#ToolTips, #Window)
    ToolBar::ImageButton(#Toolbar24, #IMG_New,   #EVT_New,   "New")
    ToolBar::ImageButton(#Toolbar24, #IMG_Open,  #EVT_Open,  "Open")
    ToolBar::ImageButton(#Toolbar24, #IMG_Save,  #EVT_Save,  "Save")
    ToolBar::Separator(#Toolbar24)
    ToolBar::ImageButton(#Toolbar24, #IMG_Undo,  #EVT_Undo,  "Undo")
    ToolBar::ImageButton(#Toolbar24, #IMG_Redo,  #EVT_Redo,  "Redo")
    ToolBar::Separator(#Toolbar24)
    ToolBar::ImageButton(#Toolbar24, #IMG_Play,  #EVT_Play,  "Compile / Run")
    ToolBar::ImageButton(#Toolbar24, #IMG_Bug,   #EVT_Bug,   "Debugger")
    ToolBar::ImageButton(#Toolbar24, #IMG_Stop,  #EVT_Stop,  "Stop")
    ToolBar::ImageButton(#Toolbar24, #IMG_Paste, #EVT_Paste, "Paste")
    ToolBar::SetPostEvent(#Toolbar24, #PB_Event_Menu)

    TextGadget(#PB_Any, 16, 190, 500, 20, "16 px - small toolbar")
    ToolBar::Gadget(#Toolbar16, 0, 214, WindowWidth(#Window), 38, ToolBar::#ImageSize_16 | ToolBar::#AutoResize | ToolBar::#ToolTips, #Window)
    ToolBar::ImageButton(#Toolbar16, #IMG_New,   #EVT_New,   "New")
    ToolBar::ImageButton(#Toolbar16, #IMG_Open,  #EVT_Open,  "Open")
    ToolBar::ImageButton(#Toolbar16, #IMG_Save,  #EVT_Save,  "Save")
    ToolBar::Separator(#Toolbar16)
    ToolBar::ImageButton(#Toolbar16, #IMG_Undo,  #EVT_Undo,  "Undo")
    ToolBar::ImageButton(#Toolbar16, #IMG_Redo,  #EVT_Redo,  "Redo")
    ToolBar::Separator(#Toolbar16)
    ToolBar::ImageButton(#Toolbar16, #IMG_Play,  #EVT_Play,  "Compile / Run")
    ToolBar::ImageButton(#Toolbar16, #IMG_Bug,   #EVT_Bug,   "Debugger")
    ToolBar::ImageButton(#Toolbar16, #IMG_Stop,  #EVT_Stop,  "Stop")
    ToolBar::ImageButton(#Toolbar16, #IMG_Paste, #EVT_Paste, "Paste")
    ToolBar::SetPostEvent(#Toolbar16, #PB_Event_Menu)

    Debug "Toolbar heights: 32px=" + Str(ToolBar::Height(#Toolbar32)) + ", 24px=" + Str(ToolBar::Height(#Toolbar24)) + ", 16px=" + Str(ToolBar::Height(#Toolbar16))
    Debug "Toolbar width before resize: 32px=" + Str(GadgetWidth(#Toolbar32)) + ", 24px=" + Str(GadgetWidth(#Toolbar24)) + ", 16px=" + Str(GadgetWidth(#Toolbar16))
    Debug "DPI check: compare DesktopScaled values and image dimensions at 100%, 125%, 150% Windows scaling."
    Debug "Window resize changes toolbar width, not the fixed icon size."

    Repeat
      Event = WaitWindowEvent()
      Select Event
        Case #PB_Event_Menu
          Debug "Toolbar event: " + Str(EventMenu())
        Case #PB_Event_CloseWindow
          Break
      EndSelect
    ForEver

    ToolBar::Free(#Toolbar16)
    ToolBar::Free(#Toolbar24)
    ToolBar::Free(#Toolbar32)
    CloseWindow(#Window)
  EndIf
EndIf

For i = #IMG_New To #IMG_Paste
  If IsImage(i) : SVG::Free(i) : EndIf
Next i
; IDE Options = PureBasic 6.50 (Windows - x64)
; CursorPosition = 151
; FirstLine = 123
; Folding = -
; EnableXP
; DPIAware