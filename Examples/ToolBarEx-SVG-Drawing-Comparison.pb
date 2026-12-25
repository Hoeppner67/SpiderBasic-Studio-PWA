; ToolBarEx SVG drawing comparison
; Run from the Examples directory.
; Compares one identical SVG image in an ImageGadget, on a CanvasGadget,
; and inside ToolBarEx. This isolates the drawing path from SVG loading.

XIncludeFile "../Modules/ToolBarExModule.pbi"
XIncludeFile "../Modules/UseSVGImageModule.pbi"

EnableExplicit

Enumeration 1
  #Window
  #ToolBar
  #PreviewImage
  #PreviewCanvas
  #SVGImage
EndEnumeration

Enumeration 100
  #TB_Test
EndEnumeration

Define.i Event
Define.s BasePath
Define.i Loaded

BasePath = "../Portable/Themes/TablerTheme/"

; Use the exact same load pattern as the proven standalone module test.
Loaded = SVG::Load(#SVGImage, BasePath + "file-open.svg", #False, $FFFFFF, 32, 32)

Debug "ToolBarEx SVG comparison test"
Debug "Working directory: " + GetCurrentDirectory()
Debug "SVG loaded: " + Str(Loaded)
Debug "Image handle valid: " + Str(IsImage(#SVGImage))

If Loaded = 0 Or IsImage(#SVGImage) = 0
  Debug "ERROR: file-open.svg could not be loaded from Portable/Themes/TablerTheme/."
ElseIf OpenWindow(#Window, 0, 0, 520, 220, "ToolBarEx – SVG drawing comparison", #PB_Window_SystemMenu | #PB_Window_ScreenCentered | #PB_Window_SizeGadget)

  ToolBar::Gadget(#ToolBar, 0, 0, WindowWidth(#Window), 52, ToolBar::#ImageSize_32 | ToolBar::#AutoResize | ToolBar::#ToolTips, #Window)
  ToolBar::ImageButton(#ToolBar, #SVGImage, #TB_Test, "SVG test", "svg-test")
  ToolBar::SetPostEvent(#ToolBar, #PB_Event_Menu)

  TextGadget(#PB_Any, 20, 72, 140, 20, "ImageGadget")
  TextGadget(#PB_Any, 190, 72, 140, 20, "Canvas / DrawImage")
  TextGadget(#PB_Any, 360, 72, 140, 20, "ToolBarEx")

  ImageGadget(#PreviewImage, 20, 98, 120, 100, 0)
  SetGadgetState(#PreviewImage, ImageID(#SVGImage))

  CanvasGadget(#PreviewCanvas, 190, 98, 120, 100)
  If StartDrawing(CanvasOutput(#PreviewCanvas))
    DrawingMode(#PB_2DDrawing_AlphaBlend)
    DrawImage(ImageID(#SVGImage), 44, 34, 32, 32)
    StopDrawing()
  EndIf

  Repeat
    Event = WaitWindowEvent()
    Select Event
      Case #PB_Event_Menu
        If EventMenu() = #TB_Test
          Debug "ToolBarEx SVG button clicked"
        EndIf
      Case #PB_Event_SizeWindow
        ; Keep the comparison image positions stable; toolbar auto-resizes.
      Case #PB_Event_CloseWindow
        Break
    EndSelect
  ForEver

  ToolBar::Free(#ToolBar)
  CloseWindow(#Window)
EndIf

SVG::Free(#SVGImage)
