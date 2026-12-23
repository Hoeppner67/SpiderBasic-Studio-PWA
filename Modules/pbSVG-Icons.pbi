; pbSVG-Icons - PureBasic SVG icon renderer prototype
; Version: 0.1.0-prototype
; Target: PureBasic 6.50 x64 / Windows
;
; Scope:
;   Render icon path data from SVG files (SVG Tiny path syntax) directly through
;   PureBasic VectorDrawing. No browser engine and no intermediate PNG files.
;
; This first prototype deliberately accepts the SVG path "d" attribute rather
; than parsing complete SVG/XML documents. Full icon-file loading and the
; Canvas-based icon button are later steps.
;
; Public module namespace: SVG::

DeclareModule SVG
  #Version$ = "0.1.0-prototype"
  
  Declare.i DrawCanvasPath(Gadget.i, Path.s, Size.d, Color.i, StrokeWidth.d = 2.0)
  Declare.i DrawImagePath(Image.i, Path.s, Size.d, Color.i, StrokeWidth.d = 2.0)
EndDeclareModule

Module SVG
  Procedure.i DrawCanvasPath(Gadget.i, Path.s, Size.d, Color.i, StrokeWidth.d)
    Protected Result.i = #False
    
    If IsGadget(Gadget) And Size > 0 And StrokeWidth > 0 And Path <> ""
      If StartVectorDrawing(CanvasVectorOutput(Gadget))
        ScaleCoordinates(Size / 24.0, Size / 24.0)
        AddPathSegments(Path)
        VectorSourceColor(Color)
        StrokePath(StrokeWidth, #PB_Path_RoundCorner | #PB_Path_RoundEnd)
        StopVectorDrawing()
        Result = #True
      EndIf
    EndIf
    
    ProcedureReturn Result
  EndProcedure
  
  Procedure.i DrawImagePath(Image.i, Path.s, Size.d, Color.i, StrokeWidth.d)
    Protected Result.i = #False
    
    If IsImage(Image) And Size > 0 And StrokeWidth > 0 And Path <> ""
      If StartVectorDrawing(ImageVectorOutput(Image))
        ScaleCoordinates(Size / 24.0, Size / 24.0)
        AddPathSegments(Path)
        VectorSourceColor(Color)
        StrokePath(StrokeWidth, #PB_Path_RoundCorner | #PB_Path_RoundEnd)
        StopVectorDrawing()
        Result = #True
      EndIf
    EndIf
    
    ProcedureReturn Result
  EndProcedure
EndModule
