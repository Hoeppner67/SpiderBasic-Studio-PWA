; SVG path regression test – PureBasic 6.50
; Run with the working directory set to the Examples directory.
; Compares individual SVG paths with the combined Tabler folder icon.
; No toolbar code is involved.

XIncludeFile "../Modules/UseSVGImageModule.pbi"

EnableExplicit

Enumeration 1
  #Window
EndEnumeration

Enumeration 10
  #IMG_FolderBack
  #IMG_FolderFront
  #IMG_FolderCombined
  #IMG_BugGray
  #IMG_BugBlue
  #IMG_BugCombined
EndEnumeration

Enumeration 20
  #Gadget_FolderBack
  #Gadget_FolderFront
  #Gadget_FolderCombined
  #Gadget_BugGray
  #Gadget_BugBlue
  #Gadget_BugCombined
EndEnumeration

Define.s FolderBack, FolderFront, FolderCombined
Define.s BugGray, BugBlue, BugCombined
Define.i Event

; Exact path data and paint attributes copied from the current TablerTheme SVGs.
FolderBack = "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'><path d='M3 7.5A1.5 1.5 0 0 1 4.5 6H10l2 2h7.5A1.5 1.5 0 0 1 21 9.5v8a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 17.5z' fill='none' stroke='#526477' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'/></svg>"
FolderFront = "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'><path d='M3.5 11h17l-2 7H5.5z' fill='none' stroke='#287EE1' stroke-width='1.8' stroke-linejoin='round'/></svg>"
FolderCombined = "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'>" + Mid(FolderBack, FindString(FolderBack, "<path"), Len(FolderBack))
FolderCombined = Left(FolderCombined, Len(FolderCombined) - 6) + Mid(FolderFront, FindString(FolderFront, "<path"), Len(FolderFront))
FolderCombined = Left(FolderCombined, Len(FolderCombined) - 6) + "</svg>"
FolderCombined = "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'><path d='M3 7.5A1.5 1.5 0 0 1 4.5 6H10l2 2h7.5A1.5 1.5 0 0 1 21 9.5v8a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 17.5z' fill='none' stroke='#526477' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'/><path d='M3.5 11h17l-2 7H5.5z' fill='none' stroke='#287EE1' stroke-width='1.8' stroke-linejoin='round'/></svg>"

BugGray = "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'><path d='M9 8 7 5M15 8l2-3M4 13H2m20 0h-2M5 8 3.5 6.5M19 8l1.5-1.5M5 18l-1.5 1.5M19 18l1.5 1.5' fill='none' stroke='#526477' stroke-width='1.8' stroke-linecap='round'/></svg>"
BugBlue = "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'><rect x='7' y='7' width='10' height='14' rx='5' fill='none' stroke='#287EE1' stroke-width='1.8'/><path d='M7 12h10M7 16h10M12 7V4' fill='none' stroke='#287EE1' stroke-width='1.8' stroke-linecap='round'/></svg>"
BugCombined = "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'>" + Mid(BugGray, FindString(BugGray, "<path"), Len(BugGray))
BugCombined = Left(BugCombined, Len(BugCombined) - 6) + Mid(BugBlue, FindString(BugBlue, "<rect"), Len(BugBlue))
BugCombined = Left(BugCombined, Len(BugCombined) - 6) + "</svg>"
BugCombined = "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'><path d='M9 8 7 5M15 8l2-3M4 13H2m20 0h-2M5 8 3.5 6.5M19 8l1.5-1.5M5 18l-1.5 1.5M19 18l1.5 1.5' fill='none' stroke='#526477' stroke-width='1.8' stroke-linecap='round'/><rect x='7' y='7' width='10' height='14' rx='5' fill='none' stroke='#287EE1' stroke-width='1.8'/><path d='M7 12h10M7 16h10M12 7V4' fill='none' stroke='#287EE1' stroke-width='1.8' stroke-linecap='round'/></svg>"

Debug "SVG path regression test"
Debug "Working directory: " + GetCurrentDirectory()

Debug "Folder back: " + Str(SVG::CatchString(#IMG_FolderBack, FolderBack, #False, #PB_Image_Transparent, 96, 96))
Debug "Folder front: " + Str(SVG::CatchString(#IMG_FolderFront, FolderFront, #False, #PB_Image_Transparent, 96, 96))
Debug "Folder combined: " + Str(SVG::CatchString(#IMG_FolderCombined, FolderCombined, #False, #PB_Image_Transparent, 96, 96))
Debug "Bug gray: " + Str(SVG::CatchString(#IMG_BugGray, BugGray, #False, #PB_Image_Transparent, 96, 96))
Debug "Bug blue: " + Str(SVG::CatchString(#IMG_BugBlue, BugBlue, #False, #PB_Image_Transparent, 96, 96))
Debug "Bug combined: " + Str(SVG::CatchString(#IMG_BugCombined, BugCombined, #False, #PB_Image_Transparent, 96, 96))

If OpenWindow(#Window, 0, 0, 900, 420, "SVG path regression test", #PB_Window_SystemMenu | #PB_Window_ScreenCentered)

  TextGadget(#PB_Any, 20, 15, 260, 24, "Folder – rear path only")
  TextGadget(#PB_Any, 315, 15, 260, 24, "Folder – front path only")
  TextGadget(#PB_Any, 610, 15, 260, 24, "Folder – both paths")
  ImageGadget(#Gadget_FolderBack, 20, 45, 240, 130, 0)
  ImageGadget(#Gadget_FolderFront, 315, 45, 240, 130, 0)
  ImageGadget(#Gadget_FolderCombined, 610, 45, 240, 130, 0)

  TextGadget(#PB_Any, 20, 220, 260, 24, "Bug – gray path only")
  TextGadget(#PB_Any, 315, 220, 260, 24, "Bug – blue paths only")
  TextGadget(#PB_Any, 610, 220, 260, 24, "Bug – all paths")
  ImageGadget(#Gadget_BugGray, 20, 250, 240, 130, 0)
  ImageGadget(#Gadget_BugBlue, 315, 250, 240, 130, 0)
  ImageGadget(#Gadget_BugCombined, 610, 250, 240, 130, 0)

  If IsImage(#IMG_FolderBack) : SetGadgetState(#Gadget_FolderBack, ImageID(#IMG_FolderBack)) : EndIf
  If IsImage(#IMG_FolderFront) : SetGadgetState(#Gadget_FolderFront, ImageID(#IMG_FolderFront)) : EndIf
  If IsImage(#IMG_FolderCombined) : SetGadgetState(#Gadget_FolderCombined, ImageID(#IMG_FolderCombined)) : EndIf
  If IsImage(#IMG_BugGray) : SetGadgetState(#Gadget_BugGray, ImageID(#IMG_BugGray)) : EndIf
  If IsImage(#IMG_BugBlue) : SetGadgetState(#Gadget_BugBlue, ImageID(#IMG_BugBlue)) : EndIf
  If IsImage(#IMG_BugCombined) : SetGadgetState(#Gadget_BugCombined, ImageID(#IMG_BugCombined)) : EndIf

  Repeat
    Event = WaitWindowEvent()
  Until Event = #PB_Event_CloseWindow
EndIf

SVG::Free(#IMG_FolderBack)
SVG::Free(#IMG_FolderFront)
SVG::Free(#IMG_FolderCombined)
SVG::Free(#IMG_BugGray)
SVG::Free(#IMG_BugBlue)
SVG::Free(#IMG_BugCombined)
