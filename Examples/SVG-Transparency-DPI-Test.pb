; PureBasic 6.50 - SVG transparency / DPI regression test
; Compares SVG raster output with the legacy Windows theme DPI resize path.
; Run this standalone test before changing the SVG renderer or theme loader.

EnableExplicit

XIncludeFile "../Modules/UseSVGImageModule.pbi"

#Window = 0
#PreviewW = 180
#PreviewH = 120
#IconSize = 24
#Gap = 12

#SVG$ = "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'>" +
        "<path d='M3 7.5A1.5 1.5 0 0 1 4.5 6H10l2 2h7.5A1.5 1.5 0 0 1 21 9.5v8a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 17.5z' fill='none' stroke='#526477' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'/>" +
        "<path d='M3.5 11h17l-2 7H5.5z' fill='none' stroke='#287EE1' stroke-width='1.8' stroke-linejoin='round'/>" +
        "</svg>"

Procedure.i MakeComposite(SourceImage.i, BackColor.i)
  Protected.i Preview

  Preview = CreateImage(#PB_Any, #PreviewW, #PreviewH, 32, #PB_Image_Transparent)
  If Preview
    If StartDrawing(ImageOutput(Preview))
      Box(0, 0, #PreviewW, #PreviewH, BackColor)
      DrawingMode(#PB_2DDrawing_AlphaBlend)
      DrawAlphaImage(ImageID(SourceImage), (#PreviewW - ImageWidth(SourceImage)) / 2, (#PreviewH - ImageHeight(SourceImage)) / 2)
      StopDrawing()
    EndIf
  EndIf

  ProcedureReturn Preview
EndProcedure

Procedure AddCase(Column.i, Caption.s, SourceImage.i)
  Protected.i LightPreview, DarkPreview
  Protected.i X

  X = 10 + Column * (#PreviewW + #Gap)
  TextGadget(#PB_Any, X, 10, #PreviewW, 22, Caption, #PB_Text_Center)

  LightPreview = MakeComposite(SourceImage, $00F4F4F4)
  DarkPreview  = MakeComposite(SourceImage, $00333333)

  If LightPreview
    ImageGadget(#PB_Any, X, 36, #PreviewW, #PreviewH, ImageID(LightPreview))
  EndIf
  If DarkPreview
    ImageGadget(#PB_Any, X, 166, #PreviewW, #PreviewH, ImageID(DarkPreview))
  EndIf

  TextGadget(#PB_Any, X, 148, #PreviewW, 18, "Light background", #PB_Text_Center)
  TextGadget(#PB_Any, X, 278, #PreviewW, 18, "Dark background", #PB_Text_Center)
EndProcedure

Define.i SvgImage, LegacyImage, RawResizeImage, Event

; This matches the SVG theme loader call.
SvgImage = SVG::CatchString(#PB_Any, #SVG$, SVG::#Proportional, #PB_Image_Transparent, #IconSize, #IconSize)
If SvgImage = 0
  Debug "FAIL: SVG::CatchString() could not create the source image."
  End
EndIf

; Reproduce the old Theme_LoadImage() Windows DPI operation on a copy.
LegacyImage = CopyImage(SvgImage, #PB_Any)
If LegacyImage
  If ResizeImage(LegacyImage, DesktopScaledX(ImageWidth(LegacyImage)), DesktopScaledY(ImageHeight(LegacyImage))) = 0
    Debug "WARN: legacy ResizeImage() returned 0."
  EndIf
EndIf

; Compare with PureBasic's raw resize operation on a separate copy.
RawResizeImage = CopyImage(SvgImage, #PB_Any)
If RawResizeImage
  If ResizeImage(RawResizeImage, DesktopScaledX(ImageWidth(RawResizeImage)), DesktopScaledY(ImageHeight(RawResizeImage)), #PB_Image_Raw) = 0
    Debug "WARN: raw ResizeImage() returned 0."
  EndIf
EndIf

If LegacyImage = 0 Or RawResizeImage = 0
  Debug "FAIL: Could not create resized image copies."
  End
EndIf

If OpenWindow(#Window, 0, 0, 3 * #PreviewW + 4 * #Gap + 20, 310, "SVG transparency / DPI test", #PB_Window_SystemMenu | #PB_Window_ScreenCentered)
  AddCase(0, "A - SVG original", SvgImage)
  AddCase(1, "B - Legacy ResizeImage()", LegacyImage)
  AddCase(2, "C - ResizeImage(#PB_Image_Raw)", RawResizeImage)

  Debug "SVG transparency test loaded."
  Debug "Compare the icon backgrounds in the light and dark rows."
  Debug "Any black rectangle or black matte indicates an alpha/transparency problem."
  Debug "Image dimensions: " + Str(ImageWidth(SvgImage)) + " x " + Str(ImageHeight(SvgImage))
  Debug "Legacy dimensions: " + Str(ImageWidth(LegacyImage)) + " x " + Str(ImageHeight(LegacyImage))
  Debug "Raw dimensions: " + Str(ImageWidth(RawResizeImage)) + " x " + Str(ImageHeight(RawResizeImage))
  Debug "DPI scale X/Y: " + Str(DesktopScaledX(100)) + " / " + Str(DesktopScaledY(100))

  Repeat
    Event = WaitWindowEvent()
  Until Event = #PB_Event_CloseWindow

  CloseWindow(#Window)
EndIf

; IDE Options = PureBasic 6.50 (Windows - x64)
; EnableXP
; DPIAware
