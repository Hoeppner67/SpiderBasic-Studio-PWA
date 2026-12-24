; PureBasic 6.50 - SVG transparency constant comparison
; Compares PB transparent background modes using the same SVG source.
; Run standalone with the project's current PureBasic compiler.

EnableExplicit

XIncludeFile "../Modules/UseSVGImageModule.pbi"

UsePNGImageEncoder()

#Window = 0
#Canvas = 0
#CanvasW = 820
#CanvasH = 190
#IconSize = 64
#CellW = 200
#CellGap = 4

#SVG$ = "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24'>" +
        "<path d='M3 7.5A1.5 1.5 0 0 1 4.5 6H10l2 2h7.5A1.5 1.5 0 0 1 21 9.5v8a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 17.5z' fill='none' stroke='#526477' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'/>" +
        "<path d='M3.5 11h17l-2 7H5.5z' fill='none' stroke='#287EE1' stroke-width='1.8' stroke-linejoin='round'/>" +
        "</svg>"

Procedure DrawCheckerboard(X.i, Y.i, W.i, H.i)
  Protected.i Tile = 12, TX, TY, Color
  TY = 0
  While TY < H
    TX = 0
    While TX < W
      If ((TX / Tile) + (TY / Tile)) % 2
        Color = $00D8D8D8
      Else
        Color = $00FFFFFF
      EndIf
      Box(X + TX, Y + TY, Tile, Tile, Color)
      TX + Tile
    Wend
    TY + Tile
  Wend
EndProcedure

Procedure.i MakeSvg(BackColor.i)
  ProcedureReturn SVG::CatchString(#PB_Any, #SVG$, SVG::#Proportional, BackColor, #IconSize, #IconSize)
EndProcedure

Procedure DumpImageAlphaStats(Caption.s, Image.i)
  Protected.i X, Y, PixelColor, A
  Protected.q TransparentCount, PartialCount, OpaqueCount
  Protected.i W = ImageWidth(Image), H = ImageHeight(Image)

  TransparentCount = 0
  PartialCount = 0
  OpaqueCount = 0

  If StartDrawing(ImageOutput(Image))
    For Y = 0 To H - 1
      For X = 0 To W - 1
        PixelColor = Point(X, Y)
        A = Alpha(PixelColor)
        Select A
          Case 0
            TransparentCount + 1
          Case 255
            OpaqueCount + 1
          Default
            PartialCount + 1
        EndSelect
      Next
    Next

    Debug Caption + " alpha histogram:"
    Debug "  transparent (A=0):   " + Str(TransparentCount)
    Debug "  partial (1..254):    " + Str(PartialCount)
    Debug "  opaque (A=255):      " + Str(OpaqueCount)
    Debug "  total pixels:        " + Str(W * H)
    Debug "  samples (x,y => RGBA):"

    ; Sample points cover empty margins, path strokes and the icon interior.
    For Y = 0 To 4
      For X = 0 To 4
        Select X
          Case 0 : PixelColor = Point(0, Y * (H - 1) / 4)
          Case 1 : PixelColor = Point(W / 4, Y * (H - 1) / 4)
          Case 2 : PixelColor = Point(W / 2, Y * (H - 1) / 4)
          Case 3 : PixelColor = Point(3 * W / 4, Y * (H - 1) / 4)
          Case 4 : PixelColor = Point(W - 1, Y * (H - 1) / 4)
        EndSelect
        Debug "    y=" + RSet(Str(Y * (H - 1) / 4), 3, " ") + " x=" + RSet(Str(X * (W - 1) / 4), 3, " ") + " $" + RSet(Hex(PixelColor), 8, "0") + " A=" + Str(Alpha(PixelColor))
      Next
    Next
    StopDrawing()
  Else
    Debug "FAIL: Could not inspect image pixels for " + Caption
  EndIf
EndProcedure

Define.i ImageWhite, ImageBlack, ImageRGBAWhite, ImageRGBABlack
Define.i VectorControl, Event, X, Y, PixelColor

; Pure PureBasic VectorDrawing control: no SVG parser involved.
VectorControl = CreateImage(#PB_Any, #IconSize, #IconSize, 32, #PB_Image_Transparent)
If VectorControl
  If StartVectorDrawing(ImageVectorOutput(VectorControl))
    AddPathCircle(#IconSize / 2, #IconSize / 2, 22)
    VectorSourceColor(RGBA(40, 126, 225, 255))
    FillPath()
    StopVectorDrawing()
  Else
    Debug "FAIL: StartVectorDrawing() failed for the pure vector control."
  EndIf
  If SaveImage(VectorControl, GetCurrentDirectory() + "SVG-Transparency-Control-Vector.png", #PB_ImagePlugin_PNG)
    Debug "PNG control saved: " + GetCurrentDirectory() + "SVG-Transparency-Control-Vector.png"
  Else
    Debug "FAIL: Could not save pure VectorDrawing control PNG."
  EndIf
Else
  Debug "FAIL: Could not create pure VectorDrawing control image."
EndIf

ImageWhite    = MakeSvg(#PB_Image_Transparent)
ImageBlack    = MakeSvg(#PB_Image_TransparentBlack)
ImageRGBAWhite = MakeSvg(RGBA(255, 255, 255, 0))
ImageRGBABlack = MakeSvg(RGBA(0, 0, 0, 0))

If ImageWhite = 0 Or ImageBlack = 0 Or ImageRGBAWhite = 0 Or ImageRGBABlack = 0
  Debug "FAIL: At least one SVG image could not be created."
  End
EndIf

Debug "SVG transparency constant comparison - PB 6.50"
Debug "Image size: " + Str(ImageWidth(ImageWhite)) + " x " + Str(ImageHeight(ImageWhite))

; Export the raw renderer results. Inspect these files in an image viewer
; that displays transparency as a checkerboard.
If SaveImage(ImageWhite, GetCurrentDirectory() + "SVG-Transparency-A.png", #PB_ImagePlugin_PNG)
  Debug "PNG A saved: " + GetCurrentDirectory() + "SVG-Transparency-A.png"
Else
  Debug "FAIL: Could not save PNG A."
EndIf
If SaveImage(ImageBlack, GetCurrentDirectory() + "SVG-Transparency-B.png", #PB_ImagePlugin_PNG)
  Debug "PNG B saved: " + GetCurrentDirectory() + "SVG-Transparency-B.png"
Else
  Debug "FAIL: Could not save PNG B."
EndIf
If SaveImage(ImageRGBAWhite, GetCurrentDirectory() + "SVG-Transparency-C.png", #PB_ImagePlugin_PNG)
  Debug "PNG C saved: " + GetCurrentDirectory() + "SVG-Transparency-C.png"
Else
  Debug "FAIL: Could not save PNG C."
EndIf
If SaveImage(ImageRGBABlack, GetCurrentDirectory() + "SVG-Transparency-D.png", #PB_ImagePlugin_PNG)
  Debug "PNG D saved: " + GetCurrentDirectory() + "SVG-Transparency-D.png"
Else
  Debug "FAIL: Could not save PNG D."
EndIf
Debug "Pixel analysis is performed before the Canvas composition."
DumpImageAlphaStats("A #PB_Image_Transparent", ImageWhite)
DumpImageAlphaStats("B #PB_Image_TransparentBlack", ImageBlack)
DumpImageAlphaStats("C RGBA(255,255,255,0)", ImageRGBAWhite)
DumpImageAlphaStats("D RGBA(0,0,0,0)", ImageRGBABlack)
Debug "Legacy corner-only alpha checks follow:"

If StartDrawing(ImageOutput(ImageWhite))
  PixelColor = Point(0, 0)
  Debug "A #PB_Image_Transparent: " + Str(Alpha(PixelColor)) + " (RGBA=$" + Hex(PixelColor) + ")"
  StopDrawing()
EndIf
If StartDrawing(ImageOutput(ImageBlack))
  PixelColor = Point(0, 0)
  Debug "B #PB_Image_TransparentBlack: " + Str(Alpha(PixelColor)) + " (RGBA=$" + Hex(PixelColor) + ")"
  StopDrawing()
EndIf
If StartDrawing(ImageOutput(ImageRGBAWhite))
  PixelColor = Point(0, 0)
  Debug "C RGBA(255,255,255,0): " + Str(Alpha(PixelColor)) + " (RGBA=$" + Hex(PixelColor) + ")"
  StopDrawing()
EndIf
If StartDrawing(ImageOutput(ImageRGBABlack))
  PixelColor = Point(0, 0)
  Debug "D RGBA(0,0,0,0): " + Str(Alpha(PixelColor)) + " (RGBA=$" + Hex(PixelColor) + ")"
  StopDrawing()
EndIf

If OpenWindow(#Window, 0, 0, #CanvasW, #CanvasH, "SVG transparency constants - checkerboard test", #PB_Window_SystemMenu | #PB_Window_ScreenCentered)
  CanvasGadget(#Canvas, 0, 0, #CanvasW, #CanvasH)

  If StartDrawing(CanvasOutput(#Canvas))
    Box(0, 0, #CanvasW, #CanvasH, $00F0F0F0)

    For X = 0 To 3
      Select X
        Case 0
          DrawText(10 + X * (#CellW + #CellGap), 8, "A - #PB_Image_Transparent", $000000, $00F0F0F0)
        Case 1
          DrawText(10 + X * (#CellW + #CellGap), 8, "B - #PB_Image_TransparentBlack", $000000, $00F0F0F0)
        Case 2
          DrawText(10 + X * (#CellW + #CellGap), 8, "C - RGBA(255,255,255,0)", $000000, $00F0F0F0)
        Case 3
          DrawText(10 + X * (#CellW + #CellGap), 8, "D - RGBA(0,0,0,0)", $000000, $00F0F0F0)
      EndSelect

      DrawCheckerboard(10 + X * (#CellW + #CellGap), 38, #CellW - 20, 130)
    Next

    DrawingMode(#PB_2DDrawing_AlphaBlend)
    DrawAlphaImage(ImageID(ImageWhite), 10 + (#CellW - #IconSize) / 2, 70)
    DrawAlphaImage(ImageID(ImageBlack), 10 + (#CellW + #CellGap) + (#CellW - #IconSize) / 2, 70)
    DrawAlphaImage(ImageID(ImageRGBAWhite), 10 + 2 * (#CellW + #CellGap) + (#CellW - #IconSize) / 2, 70)
    DrawAlphaImage(ImageID(ImageRGBABlack), 10 + 3 * (#CellW + #CellGap) + (#CellW - #IconSize) / 2, 70)
    StopDrawing()
  EndIf

  Debug "Compare all four icons on the checkerboard."
  Debug "A transparent background should show the checkerboard through the icon's empty areas."
  Debug "If A/C and B/D differ, the PB transparent constants are not behaving like their RGBA equivalents."

  Repeat
    Event = WaitWindowEvent()
  Until Event = #PB_Event_CloseWindow

  CloseWindow(#Window)
EndIf

; IDE Options = PureBasic 6.50 (Windows - x64)
; EnableXP
; DPIAware
