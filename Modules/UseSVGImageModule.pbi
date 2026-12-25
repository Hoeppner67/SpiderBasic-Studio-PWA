;/ ===============================
;/ =    UseSVGImageModule.pbi    =
;/ ===============================
;/
;/ [ PB V6.50 / 64Bit / All OS / DPI ]
;/ 
;/ based on "VectorGraphic.pbi" of STARGÅTE
;/ (https://www.purebasic.fr/german/viewtopic.php?f=4&t=22593)
;/ 
;/ © 2020 Thorsten Hoeppner (04/2020)
;/ 

; Last Update: 24.12.2026 (Fehlerbereinigung / Optimierung für PB 6.50)
;
; Fixed: currentColor, Deckkraft (opacity) bei Gruppen und Elementen
; Added: Free(), Pfadbefehle Q/T, font-size, display:none
;
; Added: CreateIcon()
; Added: Center proportional resized image (#CenterImage)
;

;{ ===== MIT License =====

; Copyright (c) 2019 Martin Guttmann (alias STARGÅTE)
; Copyright (c) 2020 Thorsten Hoeppner
;
; Permission is hereby granted, free of charge, to any person obtaining a copy
; of this software and associated documentation files (the "Software"), to deal
; in the Software without restriction, including without limitation the rights
; to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
; copies of the Software, and to permit persons to whom the Software is
; furnished to do so, subject to the following conditions:
;
; The above copyright notice and this permission notice shall be included in all
; copies or substantial portions of the Software.
;
; THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
; IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
; FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
; AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
; LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
; OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
; SOFTWARE.
;}

;{ _____ Module - Commands _____

; SVG::Load()        - similar to LoadImage()
; SVG::Resize()      - similar to ResizeImage()
;
; SVG::Catch()       - uses an already loaded SVG file (XML) 
; SVG::CatchMemory() - uses a SVG file (XML) loaded into memory
; SVG::CatchString() - reads the SVG data from a string
;
; SVG::DrawVector()  - converts a loaded SVG file to 'VectorDrawing' commands
;
; SVG::CreateIcon()  - create an icon file from an SVG image
; SVG::Free()        - releases the SVG data and its image

;}

; ***** If CreateIcon is not required, this line can be commented out. *****
CompilerIf Not Defined(Icon, #PB_Module) : XIncludeFile "UseIconModule.pbi" : CompilerEndIf

DeclareModule SVG
  
  #Version  = 26122400
  #ModuleEx = 20041700
  
  EnumerationBinary ; Image Flags
    #Proportional    ; scales the image proportionally
    #ForceSizeRatio  ; uses the specified aspect ratio (even if #Proportional has been set)
    #KeepImage       ; keeps the previous image after resizing (only if #PB_Any was used)
    #CenterImage     ; 
    #CreateNoImage   ; loads the SVG file without creating an image [=> 'SVG::DrawVector()']
    #Windows         ; Icon: *.ico
    #MacOS           ; Icon: *.icns
  EndEnumeration

  ;- ===========================================================================
  ;-   DeclareModule
  ;- ===========================================================================

  Declare.i Load(Image.i, File.s, Flags.i=#False, BackColor.q=#PB_Image_Transparent, Width.d=0.0, Height.d=0.0, Font.i=#False)
  Declare.i Catch(Image.i, svgXML.i, Flags.i=#False, BackColor.q=#PB_Image_Transparent, Width.d=0, Height.d=0, Font.i=#False) 
  Declare.i CatchMemory(Image.i, *MemorySVG, SizeSVG.i, Flags.i=#False, BackColor.q=#PB_Image_Transparent, Width.d=0, Height.d=0, Font.i=#False)
  Declare.i CatchString(Image.i, StringSVG.s, Flags.i=#False, BackColor.q=#PB_Image_Transparent, Width.d=0, Height.d=0, Font.i=#False)
  Declare.i Resize(Image.i, Width.d, Height.d, Flags.i=#False)
  Declare   DrawVector(Image.i, Width.d=0, Height.d=0, Flags.i=#False)
  Declare   Free(Image.i)
  
  CompilerIf Defined(Icon, #PB_Module)
    Declare.i CreateIcon(Image.i, File.s, Flags.i=#False)
  CompilerEndIf  
  
EndDeclareModule

Module SVG
  
  EnableExplicit
  
  ;- ============================================================================
  ;-   Module - Constants / Structures
  ;- ============================================================================
  
  #DPI = 96.0              ; CSS-/SVG-Einheiten: 96 px pro Zoll
  #DefaultFontSize = 16.0
  #CurrentColor    = -2   ; Platzhalter für 'currentColor' (#PB_Default = -1)
  
  Structure ViewBox_Structure
    X.d
    Y.d
    Width.d
    Height.d
    State.i
  EndStructure
  
  Structure Style_Structure
    Opacity.d              ; gilt je Element/Gruppe, wird nicht vererbt
    Color.i                ; Wert für 'currentColor'
    Fill.i
    FillRule.i
    FillOpacity.d
    Stroke.i
    StrokeWidth.d
    StrokeOpacity.d
    StrokeLineCap.i
    StrokeLineJoin.i
    Array StrokeDashArray.d(0)
    StrokeDashOffset.d
    FontSize.d
    Hidden.i
  EndStructure
  
  Structure SVG_Structure
    Width.d
    Height.d
    strgXML.s
    Font.i
    Flags.i
    PB_Any.i
    BackColor.q
    DrawWidth.d
    DrawHeight.d
    CurrentStyle.Style_Structure
    ViewBox.ViewBox_Structure
    Map CSS.s()            ; Schlüssel: "element", ".class" oder "element.class"
  EndStructure
  Global NewMap SVG.SVG_Structure()
  
  ; Reguläre Ausdrücke einmalig beim Programmstart erzeugen
  Global RegEx_Color   = CreateRegularExpression(#PB_Any, "^\s*(?:#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{3})\b|rgb\(\s*([\d.]+)(%?)\s*,\s*([\d.]+)%?\s*,\s*([\d.]+)%?\s*\))")
  Global RegEx_Command = CreateRegularExpression(#PB_Any, "(\w+)\s*\(([^\)]*)\)")
  Global RegEx_Value   = CreateRegularExpression(#PB_Any, "[+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?")
  Global RegEx_Style   = CreateRegularExpression(#PB_Any, "([\w\-]+)\s*:\s*([^;]*)")
  Global RegEx_Length  = CreateRegularExpression(#PB_Any, "(\d+\.?\d*|\.\d+)\s*(px|in|cm|mm|pt|%)?", #PB_RegularExpression_NoCase)
  Global RegEx_Comment = CreateRegularExpression(#PB_Any, "/\*.*?\*/", #PB_RegularExpression_DotAll)
  Global RegEx_Rule    = CreateRegularExpression(#PB_Any, "([^\{\}]+)\{([^\}]*)\}")
  
  Global DefaultFont.i
  
  Declare Draw(*Node)
  
  Procedure.i X11Color_(Name.s)
    Select LCase(Name)
      Case "aliceblue"
        ProcedureReturn $FFF8F0
      Case "antiquewhite"
        ProcedureReturn $D7EBFA
      Case "aqua"
        ProcedureReturn $FFFF00
      Case "aquamarine"
        ProcedureReturn $D4FF7F
      Case "azure"
        ProcedureReturn $FFFFF0
      Case "beige"
        ProcedureReturn $DCF5F5
      Case "bisque"
        ProcedureReturn $C4E4FF
      Case "black"
        ProcedureReturn $000000
      Case "blanchedalmond"
        ProcedureReturn $CDEBFF
      Case "blue"
        ProcedureReturn $FF0000
      Case "blueviolet"
        ProcedureReturn $E22B8A
      Case "brown"
        ProcedureReturn $2A2AA5
      Case "burlywood"
        ProcedureReturn $87B8DE
      Case "cadetblue"
        ProcedureReturn $A09E5F
      Case "chartreuse"
        ProcedureReturn $00FF7F
      Case "chocolate"
        ProcedureReturn $1E69D2
      Case "coral"
        ProcedureReturn $507FFF
      Case "cornflowerblue"
        ProcedureReturn $ED9564
      Case "cornsilk"
        ProcedureReturn $DCF8FF
      Case "crimson"
        ProcedureReturn $3C14DC
      Case "cyan"
        ProcedureReturn $FFFF00
      Case "darkblue"
        ProcedureReturn $8B0000
      Case "darkcyan"
        ProcedureReturn $8B8B00
      Case "darkgoldenrod"
        ProcedureReturn $0B86B8
      Case "darkgray", "darkgrey"
        ProcedureReturn $A9A9A9
      Case "darkgreen"
        ProcedureReturn $006400
      Case "darkkhaki"
        ProcedureReturn $6BB7BD
      Case "darkmagenta"
        ProcedureReturn $8B008B
      Case "darkolivegreen"
        ProcedureReturn $2F6B55
      Case "darkorange"
        ProcedureReturn $008CFF
      Case "darkorchid"
        ProcedureReturn $CC3299
      Case "darkred"
        ProcedureReturn $00008B
      Case "darksalmon"
        ProcedureReturn $7A96E9
      Case "darkseagreen"
        ProcedureReturn $8FBC8F
      Case "darkslateblue"
        ProcedureReturn $8B3D48
      Case "darkslategrey", "darkslategray"
        ProcedureReturn $4F4F2F
      Case "darkturquoise"
        ProcedureReturn $D1CE00
      Case "darkviolet"
        ProcedureReturn $D30094
      Case "deeppink"
        ProcedureReturn $9314FF
      Case "deepskyblue"
        ProcedureReturn $FFBF00
      Case "dimgray", "dimgrey"
        ProcedureReturn $696969
      Case "dodgerblue"
        ProcedureReturn $FF901E
      Case "firebrick"
        ProcedureReturn $2222B2
      Case "floralwhite"
        ProcedureReturn $F0FAFF
      Case "forestgreen"
        ProcedureReturn $228B22
      Case "fuchsia"
        ProcedureReturn $FF00FF
      Case "gainsboro"
        ProcedureReturn $DCDCDC
      Case "ghostwhite"
        ProcedureReturn $FFF8F8
      Case "gold"
        ProcedureReturn $00D7FF
      Case "goldenrod"
        ProcedureReturn $20A5DA
      Case "gray", "grey"
        ProcedureReturn $808080
      Case "green"
        ProcedureReturn $008000
      Case "greenyellow"
        ProcedureReturn $2FFFAD
      Case "honeydew"
        ProcedureReturn $F0FFF0
      Case "hotpink"
        ProcedureReturn $B469FF
      Case "indianred"
        ProcedureReturn $5C5CCD
      Case "indigo"
        ProcedureReturn $82004B
      Case "ivory"
        ProcedureReturn $F0FFFF
      Case "khaki"
        ProcedureReturn $8CE6F0
      Case "lavender"
        ProcedureReturn $FAE6E6
      Case "lavenderblush"
        ProcedureReturn $F5F0FF
      Case "lawngreen"
        ProcedureReturn $00FC7C
      Case "lemonchiffon"
        ProcedureReturn $CDFAFF
      Case "lightblue"
        ProcedureReturn $E6D8AD
      Case "lightcoral"
        ProcedureReturn $8080F0
      Case "lightcyan"
        ProcedureReturn $FFFFE0 
      Case "lightgoldenrodyellow"
        ProcedureReturn $D2FAFA 
      Case "lightgray","lightgrey"
        ProcedureReturn $D3D3D3
      Case "lightgreen"
        ProcedureReturn $90EE90
      Case "lightpink"
        ProcedureReturn $C1B6FF
      Case "lightsalmon"
        ProcedureReturn $7AA0FF
      Case "lightseagreen"
        ProcedureReturn $AAB220
      Case "lightskyblue"
        ProcedureReturn $FACE87
      Case "lightslategray", "lightslategrey"
        ProcedureReturn $998877
      Case "lightsteelblue"
        ProcedureReturn $DEC4B0
      Case "lightyellow"
        ProcedureReturn $E0FFFF
      Case "lime"
        ProcedureReturn $00FF00
      Case "limegreen"
        ProcedureReturn $32CD32
      Case "linen"
        ProcedureReturn $E6F0FA
      Case "magenta"
        ProcedureReturn $FF00FF
      Case "maroon"
        ProcedureReturn $000080
      Case "mediumaquamarine"
        ProcedureReturn $AACD66
      Case "mediumblue"
        ProcedureReturn $CD0000
      Case "mediumorchid"
        ProcedureReturn $D355BA
      Case "mediumpurple"
        ProcedureReturn $DB7093
      Case "mediumseagreen"
        ProcedureReturn $71B33C
      Case "mediumslateblue"
        ProcedureReturn $EE687B
      Case "mediumspringgreen"
        ProcedureReturn $9AFA00
      Case "mediumturquoise"
        ProcedureReturn $CCD148
      Case "mediumvioletred"
        ProcedureReturn $8515C7
      Case "midnightblue"
        ProcedureReturn $701919
      Case "mintcream"
        ProcedureReturn $FAFFF5
      Case "mistyrose"
        ProcedureReturn $E1E4FF
      Case "moccasin"
        ProcedureReturn $B5E4FF
      Case "navajowhite"
        ProcedureReturn $ADDEFF
      Case "navy"
        ProcedureReturn $800000
      Case "oldlace"
        ProcedureReturn $E6F5FD
      Case "olive"
        ProcedureReturn $008080  
      Case "olivedrab"
        ProcedureReturn $238E6B
      Case "orange"
        ProcedureReturn $00A5FF
      Case "orangered"
        ProcedureReturn $0045FF
      Case "orchid"
        ProcedureReturn $D670DA
      Case "palegoldenrod"
        ProcedureReturn $AAE8EE
      Case "palegreen"
        ProcedureReturn $98FB98
      Case "paleturquoise"
        ProcedureReturn $EEEEAF
      Case "palevioletred"
        ProcedureReturn $9370DB
      Case "papayawhip"
        ProcedureReturn $D5EFFF
      Case "peachpuff"
        ProcedureReturn $B9DAFF
      Case "peru"
        ProcedureReturn $3F85CD
      Case "pink"
        ProcedureReturn $CBC0FF
      Case "plum"
        ProcedureReturn $DDA0DD
      Case "powderblue"
        ProcedureReturn $E6E0B0
      Case "purple"
        ProcedureReturn $800080
      Case "red"
        ProcedureReturn $0000FF
      Case "rosybrown"
        ProcedureReturn $8F8FBC
      Case "royalblue"
        ProcedureReturn $E16941
      Case "saddlebrown"
        ProcedureReturn $13458B
      Case "salmon"
        ProcedureReturn $7280FA
      Case "sandybrown"
        ProcedureReturn $60A4F4
      Case "seagreen"
        ProcedureReturn $578B2E
      Case "seashell"
        ProcedureReturn $EEF5FF
      Case "sienna"
        ProcedureReturn $2D52A0
      Case "silver"
        ProcedureReturn $C0C0C0
      Case "skyblue"
        ProcedureReturn $EBCE87
      Case "slateblue"
        ProcedureReturn $CD5A6A
      Case "slategray", "slategrey"
        ProcedureReturn $908070
      Case "snow"
        ProcedureReturn $FAFAFF
      Case "springgreen"
        ProcedureReturn $7FFF00
      Case "steelblue"
        ProcedureReturn $B48246
      Case "tan"
        ProcedureReturn $8CB4D2
      Case "teal"
        ProcedureReturn $808000
      Case "thistle"
        ProcedureReturn $D8BFD8
      Case "tomato"
        ProcedureReturn $4763FF
      Case "turquoise"
        ProcedureReturn $D0E040
      Case "violet"
        ProcedureReturn $EE82EE
      Case "wheat"
        ProcedureReturn $B3DEF5
      Case "white"
        ProcedureReturn $FFFFFF
      Case "whitesmoke"
        ProcedureReturn $F5F5F5
      Case "yellow"
        ProcedureReturn $00FFFF
      Case "yellowgreen"
        ProcedureReturn $32CD9A 
      Default
        ProcedureReturn #PB_Default
    EndSelect    
  EndProcedure  
  
  Procedure   TransformCoordinates(A.d, B.d, C.d, D.d, E.d, F.d, System.i=#PB_Coordinate_User)
	
  	; Single matrices:
  	;   Translation: {{1, 0, Tx}, {0, 1, Ty}, {0, 0, 1}}
  	;   Rotation:    {{Cos[Phi], -Sin[Phi], 0}, {Sin[Phi], Cos[Phi], 0}, {0, 0, 1}}
  	;   Skew:        {{1+Tan[ThetaX]*Tan[ThetaY], Tan[ThetaX], 0}, {Tan[ThetaY], 1, 0}, {0, 0, 1}}
  	;   Scale:       {{Sx, 0, 0}, {0, Sy, 0}, {0, 0, 1}}
  	; Transformation = Translation * Rotation * Skew * Scale
  	
  	; Transformation(A,B,C,D,E,F) -> Translation(Tx,Ty) * Rotation(Phi) * Skew(ThetaX,ThetaY) * Scale(Sx,Sy)
  	;   Simplification: ThetaY = 0, because ThetaY can be represented with ThetaX together with Scale and Rotation
  	
  	Protected Tx.d, Ty.d, Phi.d, ThetaX.d, Sx.d, Sy.d
  	Protected Column.d
  	
  	If A*D - B*C = 0.0 : ProcedureReturn : EndIf ; singuläre Matrix
  	Column = 1.0 / Sqr(A*A + B*B)
  	
  	Tx       = E
  	Ty       = F
  	Sx       = A*A*Column + B*B*Column
  	Sy       = A*D*Column - B*C*Column
  	Phi.d    = Degree(ATan2(A*Column, B*Column))
  	ThetaX.d = Degree(ATan((-A*C-B*D)/(B*C-A*D)))
  	
  	TranslateCoordinates(Tx, Ty, System)
  	RotateCoordinates(0.0, 0.0, Phi, System)
  	SkewCoordinates(ThetaX, 0.0, System)
  	ScaleCoordinates(Sx, Sy, System)
  	
  EndProcedure
  
  ;- __________ Parsing __________
  
  Procedure.i GetNumbers(String.s, Array Values.d(1))
    Protected Count.i
    If ExamineRegularExpression(RegEx_Value, String)
      While NextRegularExpressionMatch(RegEx_Value)
        ReDim Values(Count)
        Values(Count) = ValD(RegularExpressionMatchString(RegEx_Value))
        Count + 1
      Wend
    EndIf
    ProcedureReturn Count
  EndProcedure
  
  Procedure.i Parse_Color(String.s)
    Protected Hex.s, Factor.d
    
    String = Trim(String)
    If LCase(String) = "currentcolor" : ProcedureReturn #CurrentColor : EndIf
    If Left(LCase(String), 4) = "url(" : ProcedureReturn #PB_Default : EndIf ; Verläufe: nicht unterstützt
    
    If ExamineRegularExpression(RegEx_Color, String) And NextRegularExpressionMatch(RegEx_Color)
      Hex = RegularExpressionGroup(RegEx_Color, 1)
      If Len(Hex) = 3
        ProcedureReturn RGB(Val("$"+Mid(Hex,1,1))*17, Val("$"+Mid(Hex,2,1))*17, Val("$"+Mid(Hex,3,1))*17)
      ElseIf Len(Hex) = 6
        ProcedureReturn RGB(Val("$"+Mid(Hex,1,2)), Val("$"+Mid(Hex,3,2)), Val("$"+Mid(Hex,5,2)))
      EndIf
      Factor = 1.0
      If RegularExpressionGroup(RegEx_Color, 3) = "%" : Factor = 2.55 : EndIf
      ProcedureReturn RGB(Factor * ValD(RegularExpressionGroup(RegEx_Color, 2)), Factor * ValD(RegularExpressionGroup(RegEx_Color, 4)), Factor * ValD(RegularExpressionGroup(RegEx_Color, 5)))
    EndIf
    
    ProcedureReturn X11Color_(String)
  EndProcedure
  
  Procedure.d Parse_Length(String.s, Reference.d=0.0)
    Protected Value.d
    
    If ExamineRegularExpression(RegEx_Length, String) And NextRegularExpressionMatch(RegEx_Length)
      Value = ValD(RegularExpressionGroup(RegEx_Length, 1))
      Select LCase(RegularExpressionGroup(RegEx_Length, 2))
        Case "in" : Value = Value * #DPI
        Case "cm" : Value = Value * #DPI / 2.54
        Case "mm" : Value = Value * #DPI / 25.4
        Case "pt" : Value = Value * #DPI / 72.0
        Case "%"  : Value = Value * Reference / 100.0
      EndSelect
    EndIf
    
    ProcedureReturn Value
  EndProcedure
  
  Procedure Parse_Transform(String.s)
    Protected Count.i, Command.s
    Dim V.d(0)
    
    If ExamineRegularExpression(RegEx_Command, String)
      While NextRegularExpressionMatch(RegEx_Command)
        Command = LCase(RegularExpressionGroup(RegEx_Command, 1))
        Dim V.d(5)
        Count = GetNumbers(RegularExpressionGroup(RegEx_Command, 2), V())
        If Count = 0 : Continue : EndIf
        If ArraySize(V()) < 5 : ReDim V(5) : EndIf
        Select Command
          Case "matrix"    : If Count = 6 : TransformCoordinates(V(0), V(1), V(2), V(3), V(4), V(5)) : EndIf
          Case "translate"
            If Count < 2 : V(1) = 0 : EndIf
            TranslateCoordinates(V(0), V(1))
          Case "scale"
            If Count < 2 : V(1) = V(0) : EndIf
            ScaleCoordinates(V(0), V(1))
          Case "rotate"
            If Count < 3 : V(1) = 0 : V(2) = 0 : EndIf
            RotateCoordinates(V(1), V(2), V(0))
          Case "skewx"     : SkewCoordinates(V(0), 0)
          Case "skewy"     : SkewCoordinates(0, V(0))
        EndSelect
      Wend
    EndIf
  EndProcedure
  
  Declare Parse_Style(String.s)
  
  ; Eine Stelle für Attribute UND CSS-Eigenschaften
  Procedure Set_Property(Name.s, Value.s)
    Protected Count.i, i.i
    
    Value = Trim(Value)
    If LCase(Value) = "inherit" : ProcedureReturn : EndIf
    
    With SVG()\CurrentStyle
      Select LCase(Name)
        Case "opacity"           : \Opacity       = ValD(Value)
        Case "color"             : If LCase(Value) <> "currentcolor" : \Color = Parse_Color(Value) : EndIf
        Case "fill"              : \Fill          = Parse_Color(Value)
        Case "fill-opacity"      : \FillOpacity   = ValD(Value)
        Case "stroke"            : \Stroke        = Parse_Color(Value)
        Case "stroke-opacity"    : \StrokeOpacity = ValD(Value)
        Case "stroke-width"      : \StrokeWidth   = Parse_Length(Value)
        Case "stroke-dashoffset" : \StrokeDashOffset = ValD(Value)
        Case "font-size"         : \FontSize      = Parse_Length(Value, \FontSize)
        Case "display"           : If LCase(Value) = "none" : \Hidden = #True : EndIf
        Case "fill-rule"
          Select LCase(Value)
            Case "nonzero" : \FillRule = #PB_Path_Winding
            Case "evenodd" : \FillRule = #PB_Path_Default
          EndSelect
        Case "stroke-linecap"
          Select LCase(Value)
            Case "butt"   : \StrokeLineCap = #PB_Path_Default
            Case "round"  : \StrokeLineCap = #PB_Path_RoundEnd
            Case "square" : \StrokeLineCap = #PB_Path_SquareEnd
          EndSelect
        Case "stroke-linejoin"
          Select LCase(Value)
            Case "miter" : \StrokeLineJoin = #PB_Path_Default
            Case "round" : \StrokeLineJoin = #PB_Path_RoundCorner
            Case "bevel" : \StrokeLineJoin = #PB_Path_DiagonalCorner
          EndSelect
        Case "stroke-dasharray"
          Dim Dash.d(0)
          Count = GetNumbers(Value, Dash())
          FreeArray(\StrokeDashArray())
          If Count
            Dim \StrokeDashArray(Count - 1)
            For i = 0 To Count - 1
              \StrokeDashArray(i) = Dash(i)
            Next
          EndIf
      EndSelect
    EndWith
  EndProcedure
  
  Procedure Parse_Style(String.s)
    Protected NewList Names.s(), NewList Values.s()
    
    ; erst sammeln: Set_Property() benutzt selbst reguläre Ausdrücke
    If ExamineRegularExpression(RegEx_Style, String)
      While NextRegularExpressionMatch(RegEx_Style)
        AddElement(Names())  : Names()  = RegularExpressionGroup(RegEx_Style, 1)
        AddElement(Values()) : Values() = RegularExpressionGroup(RegEx_Style, 2)
      Wend
    EndIf
    
    FirstElement(Values())
    ForEach Names()
      Set_Property(Names(), Values())
      NextElement(Values())
    Next
  EndProcedure
  
  Procedure Apply_CSS(Key.s)
    If FindMapElement(SVG()\CSS(), Key)
      Parse_Style(SVG()\CSS())
    EndIf
  EndProcedure
  
  ; Reihenfolge wie in CSS: Attribute < Stylesheet < style="..."
  Procedure Apply_Style(*Node, Element.s)
    Protected Style.s, Classes.s, Class.s, i.i
    
    If ExamineXMLAttributes(*Node)
      While NextXMLAttribute(*Node)
        Select LCase(XMLAttributeName(*Node))
          Case "transform" : Parse_Transform(XMLAttributeValue(*Node))
          Case "style"     : Style   = XMLAttributeValue(*Node)
          Case "class"     : Classes = Trim(LCase(XMLAttributeValue(*Node)))
          Default          : Set_Property(XMLAttributeName(*Node), XMLAttributeValue(*Node))
        EndSelect
      Wend
    EndIf
    
    If MapSize(SVG()\CSS())
      Apply_CSS(Element)
      For i = 1 To CountString(Classes, " ") + 1
        Class = StringField(Classes, i, " ")
        If Class
          Apply_CSS("." + Class)
          Apply_CSS(Element + "." + Class)
        EndIf
      Next
    EndIf
    
    If Style : Parse_Style(Style) : EndIf
  EndProcedure
  
  Procedure Collect_StyleSheets(*Node)
    Protected *Child, Text.s, Selectors.s, Body.s, Key.s, i.i
    
    If XMLNodeType(*Node) <> #PB_XML_Normal : ProcedureReturn : EndIf
    
    If LCase(GetXMLNodeName(*Node)) = "style"
      Text = GetXMLNodeText(*Node)
      *Child = ChildXMLNode(*Node)
      If Text = "" And *Child : Text = GetXMLNodeText(*Child) : EndIf
      Text = ReplaceRegularExpression(RegEx_Comment, Text, "")
      If ExamineRegularExpression(RegEx_Rule, Text)
        While NextRegularExpressionMatch(RegEx_Rule)
          Selectors = ReplaceString(ReplaceString(ReplaceString(RegularExpressionGroup(RegEx_Rule, 1), #CR$, " "), #LF$, " "), #TAB$, " ")
          Body = RegularExpressionGroup(RegEx_Rule, 2)
          For i = 1 To CountString(Selectors, ",") + 1
            Key = LCase(Trim(StringField(Selectors, i, ",")))
            If Key : SVG()\CSS(Key) = SVG()\CSS(Key) + ";" + Body : EndIf
          Next
        Wend
      EndIf
    Else
      *Child = ChildXMLNode(*Node)
      While *Child
        Collect_StyleSheets(*Child)
        *Child = NextXMLNode(*Child)
      Wend
    EndIf
  EndProcedure
  
  ; SVG elliptical arc helper. Converts one SVG A/a segment to cubic Bezier
  ; segments in the active VectorDrawing path. The caller must move to X1/Y1
  ; before the first arc segment and keep the current point in sync.
  Procedure Draw_SVG_Arc(X1.d, Y1.d, RadiusX.d, RadiusY.d, RotationDeg.d, LargeArc.i, Sweep.i, X2.d, Y2.d)
    Protected Phi.d, CosPhi.d, SinPhi.d
    Protected Dx.d, Dy.d, X1p.d, Y1p.d, Lambda.d
    Protected Rx2.d, Ry2.d, Numerator.d, Denominator.d, Factor.d
    Protected Cxp.d, Cyp.d, Cx.d, Cy.d
    Protected Ux.d, Uy.d, Vx.d, Vy.d
    Protected StartAngle.d, DeltaAngle.d
    Protected Segments.i, Index.i
    Protected StepAngle.d, K.d, T0.d, T1.d
    Protected P0X.d, P0Y.d, P1X.d, P1Y.d, P2X.d, P2Y.d, P3X.d, P3Y.d
    Protected D0X.d, D0Y.d, D1X.d, D1Y.d
    Protected TempX.d, TempY.d

    RadiusX = Abs(RadiusX) : RadiusY = Abs(RadiusY)
    If RadiusX = 0 Or RadiusY = 0
      AddPathLine(X2, Y2)
      ProcedureReturn
    EndIf
    If X1 = X2 And Y1 = Y2
      ProcedureReturn
    EndIf

    Phi = RotationDeg * #PI / 180.0
    CosPhi = Cos(Phi) : SinPhi = Sin(Phi)
    Dx = (X1 - X2) / 2.0 : Dy = (Y1 - Y2) / 2.0
    X1p = CosPhi * Dx + SinPhi * Dy
    Y1p = -SinPhi * Dx + CosPhi * Dy
    Rx2 = RadiusX * RadiusX : Ry2 = RadiusY * RadiusY
    Lambda = X1p * X1p / Rx2 + Y1p * Y1p / Ry2
    If Lambda > 1.0
      RadiusX = RadiusX * Sqr(Lambda) : RadiusY = RadiusY * Sqr(Lambda)
      Rx2 = RadiusX * RadiusX : Ry2 = RadiusY * RadiusY
    EndIf

    Numerator = Rx2 * Ry2 - Rx2 * Y1p * Y1p - Ry2 * X1p * X1p
    Denominator = Rx2 * Y1p * Y1p + Ry2 * X1p * X1p
    If Denominator = 0
      AddPathLine(X2, Y2)
      ProcedureReturn
    EndIf

    Factor = Numerator / Denominator
    If Factor < 0 : Factor = 0 : EndIf
    Factor = Sqr(Factor)
    If LargeArc = Sweep : Factor = -Factor : EndIf
    Cxp = Factor * (RadiusX * Y1p / RadiusY)
    Cyp = Factor * (-RadiusY * X1p / RadiusX)
    Cx = CosPhi * Cxp - SinPhi * Cyp + (X1 + X2) / 2.0
    Cy = SinPhi * Cxp + CosPhi * Cyp + (Y1 + Y2) / 2.0

    Ux = (X1p - Cxp) / RadiusX : Uy = (Y1p - Cyp) / RadiusY
    Vx = (-X1p - Cxp) / RadiusX : Vy = (-Y1p - Cyp) / RadiusY
    ; PureBasic ATan2 argument order is ATan2(X, Y).
    StartAngle = ATan2(Ux, Uy)
    DeltaAngle = ATan2(Ux * Vx + Uy * Vy, Ux * Vy - Uy * Vx)
    If Sweep = 0 And DeltaAngle > 0 : DeltaAngle = DeltaAngle - 2.0 * #PI : EndIf
    If Sweep <> 0 And DeltaAngle < 0 : DeltaAngle = DeltaAngle + 2.0 * #PI : EndIf

    Segments = Int(Abs(DeltaAngle) / (#PI / 2.0))
    If Segments * (#PI / 2.0) < Abs(DeltaAngle) : Segments = Segments + 1 : EndIf
    If Segments < 1 : Segments = 1 : EndIf
    StepAngle = DeltaAngle / Segments

    For Index = 0 To Segments - 1
      T0 = StartAngle + Index * StepAngle : T1 = T0 + StepAngle
      K = 4.0 / 3.0 * Tan((T1 - T0) / 4.0)

      TempX = RadiusX * Cos(T0) : TempY = RadiusY * Sin(T0)
      P0X = Cx + CosPhi * TempX - SinPhi * TempY
      P0Y = Cy + SinPhi * TempX + CosPhi * TempY
      TempX = RadiusX * Cos(T1) : TempY = RadiusY * Sin(T1)
      P3X = Cx + CosPhi * TempX - SinPhi * TempY
      P3Y = Cy + SinPhi * TempX + CosPhi * TempY

      TempX = -RadiusX * Sin(T0) : TempY = RadiusY * Cos(T0)
      D0X = CosPhi * TempX - SinPhi * TempY
      D0Y = SinPhi * TempX + CosPhi * TempY
      TempX = -RadiusX * Sin(T1) : TempY = RadiusY * Cos(T1)
      D1X = CosPhi * TempX - SinPhi * TempY
      D1Y = SinPhi * TempX + CosPhi * TempY

      P1X = P0X + K * D0X : P1Y = P0Y + K * D0Y
      P2X = P3X - K * D1X : P2Y = P3Y - K * D1Y
      AddPathCurve(P1X, P1Y, P2X, P2Y, P3X, P3Y)
    Next
  EndProcedure

  ;- __________ Path data __________
  
  ; Liest direkt über Zeiger: kein Mid() je Zeichen und kein ReDim je Token
  Global *Cursor.Character
  
  Procedure Path_SkipSeparators()
    While *Cursor\c = ' ' Or *Cursor\c = ',' Or *Cursor\c = 9 Or *Cursor\c = 10 Or *Cursor\c = 13
      *Cursor + SizeOf(Character)
    Wend
  EndProcedure
  
  Procedure Path_Digits()
    While *Cursor\c >= '0' And *Cursor\c <= '9'
      *Cursor + SizeOf(Character)
    Wend
  EndProcedure
  
  Procedure.i Path_HasNumber()
    Path_SkipSeparators()
    ProcedureReturn Bool((*Cursor\c >= '0' And *Cursor\c <= '9') Or *Cursor\c = '+' Or *Cursor\c = '-' Or *Cursor\c = '.')
  EndProcedure
  
  Procedure.d Path_Number()
    Protected *Start
    Path_SkipSeparators()
    *Start = *Cursor
    If *Cursor\c = '+' Or *Cursor\c = '-' : *Cursor + SizeOf(Character) : EndIf
    Path_Digits()
    If *Cursor\c = '.' : *Cursor + SizeOf(Character) : Path_Digits() : EndIf
    If *Cursor\c = 'e' Or *Cursor\c = 'E'
      *Cursor + SizeOf(Character)
      If *Cursor\c = '+' Or *Cursor\c = '-' : *Cursor + SizeOf(Character) : EndIf
      Path_Digits()
    EndIf
    ProcedureReturn ValD(PeekS(*Start, (*Cursor - *Start) / SizeOf(Character)))
  EndProcedure
  
  ; Bogen-Flags sind einzelne Zeichen und dürfen ohne Trennzeichen folgen ("011")
  Procedure.i Path_Flag()
    Protected Flag.i
    Path_SkipSeparators()
    If *Cursor\c = '0' Or *Cursor\c = '1'
      Flag = *Cursor\c - '0'
      *Cursor + SizeOf(Character)
    EndIf
    ProcedureReturn Flag
  EndProcedure
  
  Procedure Draw_PathData(Path.s)
    Protected X.d, Y.d, StartX.d, StartY.d, BaseX.d, BaseY.d
    Protected X1.d, Y1.d, X2.d, Y2.d, NewX.d, NewY.d
    Protected CubicX.d, CubicY.d, QuadX.d, QuadY.d
    Protected RX.d, RY.d, Rotation.d, LargeArc.i, Sweep.i
    Protected Command.i, Lower.s, Previous.s, First.i
    
    If Path = "" : ProcedureReturn : EndIf
    *Cursor = @Path
    
    Repeat
      Path_SkipSeparators()
      If *Cursor\c = 0 : Break : EndIf
      Command = *Cursor\c
      Lower = LCase(Chr(Command))
      If FindString("mzlhvcsqta", Lower) = 0 : Break : EndIf
      *Cursor + SizeOf(Character)
      
      If Lower = "z"
        ClosePath()
        X = StartX : Y = StartY
        MovePathCursor(X, Y)
        Previous = Lower
        Continue
      EndIf
      
      First = #True
      While Path_HasNumber()
        BaseX = 0 : BaseY = 0
        If Command >= 'a' : BaseX = X : BaseY = Y : EndIf ; relativ
        NewX = X : NewY = Y
        
        Select Lower
          Case "m", "l"
            NewX = BaseX + Path_Number() : NewY = BaseY + Path_Number()
            If Lower = "m" And First
              MovePathCursor(NewX, NewY) : StartX = NewX : StartY = NewY
            Else
              AddPathLine(NewX, NewY)
            EndIf
          Case "h"
            NewX = BaseX + Path_Number()
            AddPathLine(NewX, NewY)
          Case "v"
            NewY = BaseY + Path_Number()
            AddPathLine(NewX, NewY)
          Case "c", "s"
            If Lower = "c"
              X1 = BaseX + Path_Number() : Y1 = BaseY + Path_Number()
            ElseIf Previous = "c" Or Previous = "s"
              X1 = 2 * X - CubicX : Y1 = 2 * Y - CubicY
            Else
              X1 = X : Y1 = Y
            EndIf
            X2 = BaseX + Path_Number() : Y2 = BaseY + Path_Number()
            NewX = BaseX + Path_Number() : NewY = BaseY + Path_Number()
            AddPathCurve(X1, Y1, X2, Y2, NewX, NewY)
            CubicX = X2 : CubicY = Y2
          Case "q", "t"
            If Lower = "q"
              QuadX = BaseX + Path_Number() : QuadY = BaseY + Path_Number()
            ElseIf Previous = "q" Or Previous = "t"
              QuadX = 2 * X - QuadX : QuadY = 2 * Y - QuadY
            Else
              QuadX = X : QuadY = Y
            EndIf
            NewX = BaseX + Path_Number() : NewY = BaseY + Path_Number()
            AddPathCurve(X + 2.0/3.0 * (QuadX - X), Y + 2.0/3.0 * (QuadY - Y), NewX + 2.0/3.0 * (QuadX - NewX), NewY + 2.0/3.0 * (QuadY - NewY), NewX, NewY)
          Case "a"
            RX = Path_Number() : RY = Path_Number() : Rotation = Path_Number()
            LargeArc = Path_Flag() : Sweep = Path_Flag()
            NewX = BaseX + Path_Number() : NewY = BaseY + Path_Number()
            Draw_SVG_Arc(X, Y, RX, RY, Rotation, LargeArc, Sweep, NewX, NewY)
        EndSelect
        
        X = NewX : Y = NewY
        Previous = Lower
        First = #False
        If Lower = "m" : Lower = "l" : EndIf
      Wend
    ForEver
  EndProcedure
  
  ;- __________ Drawing __________
  
  Procedure.i Resolve_Color(Color.i)
    If Color = #CurrentColor : ProcedureReturn SVG()\CurrentStyle\Color : EndIf
    ProcedureReturn Color
  EndProcedure
  
  Procedure Paint()
    Protected Fill.i = Resolve_Color(SVG()\CurrentStyle\Fill)
    Protected Stroke.i = Resolve_Color(SVG()\CurrentStyle\Stroke)
    
    With SVG()\CurrentStyle
      If Fill <> #PB_Default
        VectorSourceColor(RGBA(Red(Fill), Green(Fill), Blue(Fill), Int(255 * \FillOpacity)))
        FillPath(\FillRule | #PB_Path_Preserve)
      EndIf
      If Stroke <> #PB_Default And \StrokeWidth > 0
        VectorSourceColor(RGBA(Red(Stroke), Green(Stroke), Blue(Stroke), Int(255 * \StrokeOpacity)))
        If ArraySize(\StrokeDashArray()) <> -1
          CustomDashPath(\StrokeWidth, \StrokeDashArray(), \StrokeLineCap | \StrokeLineJoin | #PB_Path_Preserve, \StrokeDashOffset)
        Else
          StrokePath(\StrokeWidth, \StrokeLineCap | \StrokeLineJoin | #PB_Path_Preserve)
        EndIf
      EndIf
    EndWith
  EndProcedure
  
  Procedure Rendering()
    Paint()
    ResetPath()
  EndProcedure
  
  Procedure.d Attr(*Node, Name.s)
    ProcedureReturn ValD(GetXMLAttribute(*Node, Name))
  EndProcedure
  
  Procedure Add_Rectangle(*Node)
    Protected X.d = Attr(*Node, "x"), Y.d = Attr(*Node, "y")
    Protected Width.d = Attr(*Node, "width"), Height.d = Attr(*Node, "height")
    Protected RX.d = Attr(*Node, "rx"), RY.d = Attr(*Node, "ry")
    
    If Width <= 0 Or Height <= 0 : ProcedureReturn : EndIf
    If RX <= 0 : RX = RY : EndIf
    If RY <= 0 : RY = RX : EndIf
    
    If RX <= 0
      AddPathBox(X, Y, Width, Height)
    Else
      If RX > Width/2  : RX = Width/2  : EndIf
      If RY > Height/2 : RY = Height/2 : EndIf
      MovePathCursor(X, Y+RY)
      AddPathEllipse(RX, 0, RX, RY, 180, 270, #PB_Path_Relative)
      AddPathEllipse(Width-2*RX, RY, RX, RY, 270, 360, #PB_Path_Relative|#PB_Path_Connected)
      AddPathEllipse(-RX, Height-2*RY, RX, RY, 0, 90, #PB_Path_Relative|#PB_Path_Connected)
      AddPathEllipse(-Width+2*RX, -RY, RX, RY, 90, 180, #PB_Path_Relative|#PB_Path_Connected)
      ClosePath()
    EndIf
  EndProcedure
  
  Procedure Add_Polygon(*Node, Close.i)
    Protected Count.i, i.i
    Dim P.d(0)
    
    Count = GetNumbers(GetXMLAttribute(*Node, "points"), P())
    If Count < 4 : ProcedureReturn : EndIf
    MovePathCursor(P(0), P(1))
    For i = 2 To Count - 2 Step 2
      AddPathLine(P(i), P(i+1))
    Next
    If Close : ClosePath() : EndIf
  EndProcedure
  
  Procedure Add_Text(*Node)
    Protected Text.s = GetXMLNodeText(*Node), Font.i = SVG()\Font
    
    If Text = "" Or SVG()\CurrentStyle\FontSize <= 0 : ProcedureReturn : EndIf
    If Not IsFont(Font)
      If Not IsFont(DefaultFont) : DefaultFont = LoadFont(#PB_Any, "Arial", 16) : EndIf
      Font = DefaultFont
    EndIf
    If Not IsFont(Font) : ProcedureReturn : EndIf
    
    VectorFont(FontID(Font), SVG()\CurrentStyle\FontSize)
    ; SVG-Koordinate y ist die Grundlinie, PureBasic erwartet die Oberkante
    MovePathCursor(Attr(*Node, "x"), Attr(*Node, "y") - VectorTextHeight(Text, #PB_VectorText_Baseline))
    AddPathText(Text)
  EndProcedure
  
  Procedure Draw_Children(*Node)
    Protected *Child = ChildXMLNode(*Node)
    While *Child
      Draw(*Child)
      *Child = NextXMLNode(*Child)
    Wend
  EndProcedure
  
  Procedure Draw(*Node)
    Protected Name.s, PushedStyle.Style_Structure, Opacity.d, Layer.i
    
    If XMLNodeType(*Node) <> #PB_XML_Normal : ProcedureReturn : EndIf
    Name = LCase(GetXMLNodeName(*Node))
    
    Select Name
      Case "defs", "style", "clippath", "mask", "symbol", "pattern", "marker", "lineargradient", "radialgradient", "title", "desc", "metadata"
        ProcedureReturn ; wird nicht direkt gezeichnet
    EndSelect
    
    PushedStyle = SVG()\CurrentStyle
    SaveVectorState() ; statt einer Ebene je Gruppe
    SVG()\CurrentStyle\Opacity = 1.0 ; opacity wird nicht vererbt
    Apply_Style(*Node, Name)
    
    Opacity = SVG()\CurrentStyle\Opacity
    
    If Not SVG()\CurrentStyle\Hidden And Opacity > 0.0
      ; Element bzw. Gruppe als Ganzes zeichnen und erst dann transparent überlagern
      If Opacity < 1.0
        BeginVectorLayer(Int(255 * Opacity))
        Layer = #True
      EndIf
      
      Select Name
        Case "circle"   : AddPathCircle(Attr(*Node, "cx"), Attr(*Node, "cy"), Attr(*Node, "r")) : Rendering()
        Case "ellipse"  : AddPathEllipse(Attr(*Node, "cx"), Attr(*Node, "cy"), Attr(*Node, "rx"), Attr(*Node, "ry")) : Rendering()
        Case "rect"     : Add_Rectangle(*Node) : Rendering()
        Case "line"     : MovePathCursor(Attr(*Node, "x1"), Attr(*Node, "y1")) : AddPathLine(Attr(*Node, "x2"), Attr(*Node, "y2")) : Rendering()
        Case "polyline" : Add_Polygon(*Node, #False) : Rendering()
        Case "polygon"  : Add_Polygon(*Node, #True)  : Rendering()
        Case "path"     : Draw_PathData(GetXMLAttribute(*Node, "d")) : Rendering()
        Case "text"     : Add_Text(*Node) : Rendering()
        Default         : Draw_Children(*Node) ; svg, g, a, ...
      EndSelect
      
      If Layer : EndVectorLayer() : EndIf
    EndIf
    
    RestoreVectorState()
    SVG()\CurrentStyle = PushedStyle
  EndProcedure
  
  ; OffsetX/Y sind Ausgabepixel und müssen VOR der Skalierung verschoben werden
  Procedure DrawSVGImage_(XML.i, OffsetX.d=0, OffsetY.d=0)
    Protected *MainNode, X.d, Y.d, Width.d, Height.d
    
    With SVG()\CurrentStyle
      \Opacity          = 1.0
      \Color            = $000000
      \Fill             = $000000
      \FillRule         = #PB_Path_Winding
      \FillOpacity      = 1.0
      \Stroke           = #PB_Default
      \StrokeWidth      = 1.0
      \StrokeLineCap    = #PB_Path_Default
      \StrokeLineJoin   = #PB_Path_Default
      FreeArray(\StrokeDashArray())
      \StrokeDashOffset = 0.0
      \StrokeOpacity    = 1.0
      \FontSize         = #DefaultFontSize
      \Hidden           = #False
    EndWith
    
    *MainNode = MainXMLNode(XML)
    If *MainNode = 0 : ProcedureReturn : EndIf
    
    If SVG()\ViewBox\State
      X = SVG()\ViewBox\X : Y = SVG()\ViewBox\Y
      Width = SVG()\ViewBox\Width : Height = SVG()\ViewBox\Height
    Else
      Width = SVG()\Width : Height = SVG()\Height
    EndIf
    
    ClearMap(SVG()\CSS())
    Collect_StyleSheets(*MainNode)
    
    SaveVectorState()
    TranslateCoordinates(OffsetX, OffsetY)
    ScaleCoordinates(SVG()\DrawWidth / Width, SVG()\DrawHeight / Height)
    TranslateCoordinates(-X, -Y)
    AddPathBox(X, Y, Width, Height)
    ClipPath()
    Draw(*MainNode)
    RestoreVectorState()
  EndProcedure
  
  ;- __________ Tools __________
  
  Procedure ParseViewBox(XML.i)
    Protected *MainNode = MainXMLNode(XML), Count.i
    Dim V.d(0)
    
    If *MainNode
      Count = GetNumbers(GetXMLAttribute(*MainNode, "viewBox"), V()) ; Leerzeichen und/oder Kommas
      If Count = 4
        SVG()\ViewBox\X = V(0) : SVG()\ViewBox\Y = V(1)
        SVG()\ViewBox\Width = V(2) : SVG()\ViewBox\Height = V(3)
        SVG()\ViewBox\State = Bool(V(2) > 0 And V(3) > 0)
      EndIf
      SVG()\Width  = Parse_Length(GetXMLAttribute(*MainNode, "width"),  SVG()\ViewBox\Width)
      SVG()\Height = Parse_Length(GetXMLAttribute(*MainNode, "height"), SVG()\ViewBox\Height)
    EndIf
    
    If SVG()\Width <= 0 Or SVG()\Height <= 0 ; verhindert Division durch 0
      If SVG()\ViewBox\State
        SVG()\Width = SVG()\ViewBox\Width : SVG()\Height = SVG()\ViewBox\Height
      Else
        SVG()\Width = 300 : SVG()\Height = 150 ; Standardgröße nach CSS
      EndIf
    EndIf
  EndProcedure
  
  ; Setzt Zeichengröße und liefert die Zentrierung (alles in Pixeln)
  Procedure Layout(Width.d, Height.d, Flags.i, *OffsetX.Double, *OffsetY.Double)
    Protected Factor.d
    
    SVG()\DrawWidth  = Width
    SVG()\DrawHeight = Height
    *OffsetX\d = 0 : *OffsetY\d = 0
    
    If Flags & #Proportional And Flags & #ForceSizeRatio = 0
      Factor = Width / SVG()\Width
      If Height / SVG()\Height < Factor : Factor = Height / SVG()\Height : EndIf
      SVG()\DrawWidth  = SVG()\Width  * Factor
      SVG()\DrawHeight = SVG()\Height * Factor
      If Flags & #CenterImage
        *OffsetX\d = (Width  - SVG()\DrawWidth)  / 2
        *OffsetY\d = (Height - SVG()\DrawHeight) / 2
      EndIf
    EndIf
  EndProcedure
  
  ; Erzeugt Image in exakter Pixelgröße und zeichnet das aktuelle SVG() hinein.
  ; Rückgabe wie CreateImage(): bei #PB_Any die neue Nummer, sonst ungleich 0 bei Erfolg.
  ; CreateImage() darf nur EINMAL und nie mit einer dynamischen Nummer aufgerufen werden.
  Procedure.i Render(Image.i, Width.i, Height.i, Flags.i)
    Protected Result.i, XML.i, OffsetX.d, OffsetY.d
    
    If Width < 1 Or Height < 1 : ProcedureReturn #False : EndIf
    
    Layout(Width, Height, Flags, @OffsetX, @OffsetY)
    
    ; Ohne #CenterImage wird das Bild auf die Zeichengröße verkleinert
    If Flags & #CenterImage = 0
      Width  = Round(SVG()\DrawWidth,  #PB_Round_Nearest)
      Height = Round(SVG()\DrawHeight, #PB_Round_Nearest)
      If Width < 1 : Width = 1 : EndIf
      If Height < 1 : Height = 1 : EndIf
    EndIf
    
    Result = CreateImage(Image, Width, Height, 32, #PB_Image_Transparent)
    If Result = 0 : ProcedureReturn #False : EndIf
    If Image = #PB_Any : Image = Result : EndIf
    
    XML = ParseXML(#PB_Any, SVG()\strgXML)
    If XML
      If StartVectorDrawing(ImageVectorOutput(Image))
        If SVG()\BackColor <> #PB_Image_Transparent
          VectorSourceColor(SVG()\BackColor)
          FillVectorOutput()
        EndIf
        DrawSVGImage_(XML, OffsetX, OffsetY)
        StopVectorDrawing()
      EndIf
      FreeXML(XML)
    EndIf
    
    ProcedureReturn Result
  EndProcedure
  
  ; Legt die Daten des aktuellen SVG() unter der Nummer Image ab
  Procedure Rekey(Image.i, KeepOld.i)
    Protected OldKey.s = MapKey(SVG()), *Old.SVG_Structure, *New.SVG_Structure
    
    If OldKey = Str(Image) : ProcedureReturn : EndIf
    *Old = @SVG()
    *New = AddMapElement(SVG(), Str(Image))
    CopyStructure(*Old, *New, SVG_Structure)
    If KeepOld = #False
      DeleteMapElement(SVG(), OldKey)
      FindMapElement(SVG(), Str(Image))
    EndIf
  EndProcedure
  
  ;- ==========================================================================
  ;-   Module - Declared Procedures
  ;- ==========================================================================
  
  Procedure DrawVector(Image.i, Width.d=0, Height.d=0, Flags.i=#False)
    ; Flags: #Proportional / #ForceSizeRatio / #CenterImage
    Protected XML.i, OffsetX.d, OffsetY.d
    
    If FindMapElement(SVG(), Str(Image))
      If Width  <= 0 : Width  = SVG()\Width  : EndIf
      If Height <= 0 : Height = SVG()\Height : EndIf
      Layout(Width, Height, SVG()\Flags | Flags, @OffsetX, @OffsetY)
      XML = ParseXML(#PB_Any, SVG()\strgXML)
      If XML
        DrawSVGImage_(XML, OffsetX, OffsetY)
        FreeXML(XML)
      EndIf
    EndIf
  EndProcedure
  
  Procedure.i Resize(Image.i, Width.d, Height.d, Flags.i=#False)
    ; Flags: #Proportional / #ForceSizeRatio / #CenterImage / #KeepImage
    Protected Result.i, NewImage.i
    
    If Not FindMapElement(SVG(), Str(Image)) : ProcedureReturn #False : EndIf
    
    If SVG()\PB_Any
      NewImage = Render(#PB_Any, DesktopScaledX(Width), DesktopScaledY(Height), SVG()\Flags | Flags)
      If NewImage = 0 : ProcedureReturn #False : EndIf
      ; Die SVG-Daten müssen unter der neuen Nummer erreichbar sein
      Rekey(NewImage, Flags & #KeepImage)
      If Flags & #KeepImage = 0 And IsImage(Image) : FreeImage(Image) : EndIf
    Else
      Result = Render(Image, DesktopScaledX(Width), DesktopScaledY(Height), SVG()\Flags | Flags)
      If Result = 0 : ProcedureReturn #False : EndIf
      NewImage = Image
    EndIf
    
    ProcedureReturn NewImage
  EndProcedure
  
  Procedure.i Catch(Image.i, svgXML.i, Flags.i=#False, BackColor.q=#PB_Image_Transparent, Width.d=0, Height.d=0, Font.i=#False)
    ; Flags:     #Proportional / #CenterImage / #CreateNoImage
    ; BackColor: #PB_Image_Transparent
    ; Hinweis:   svgXML wird (wie bisher) freigegeben
    Protected Result.i, IsAny.i, Key.s, XMLString.s
    
    If Not IsXML(svgXML) : ProcedureReturn #False : EndIf
    If XMLStatus(svgXML) <> #PB_XML_Success Or MainXMLNode(svgXML) = 0
      FreeXML(svgXML)
      ProcedureReturn #False
    EndIf
    
    XMLString = ComposeXML(svgXML)
    
    ; Bei #PB_Any steht die Nummer erst nach CreateImage() fest
    If Image = #PB_Any
      IsAny = #True
      Key = "new"
    Else
      Key = Str(Image)
    EndIf
    
    AddMapElement(SVG(), Key)
    SVG()\strgXML = XMLString
    SVG()\Font    = Font
    SVG()\Flags   = Flags
    SVG()\PB_Any  = IsAny
    ParseViewBox(svgXML)
    FreeXML(svgXML)
    
    If BackColor = #PB_Image_Transparent
      SVG()\BackColor = #PB_Image_Transparent
    ElseIf Alpha(BackColor) = 0
      SVG()\BackColor = BackColor | $FF000000
    Else
      SVG()\BackColor = BackColor
    EndIf
    
    If Width <= 0 Or Height <= 0
      Width = SVG()\Width : Height = SVG()\Height
    EndIf
    
    If Flags & #CreateNoImage
      SVG()\DrawWidth = Width : SVG()\DrawHeight = Height
      If IsAny
        ; 1x1-Bild liefert eine eindeutige Nummer
        Result = CreateImage(#PB_Any, 1, 1, 32, #PB_Image_Transparent)
        If Result : Rekey(Result, #False) : EndIf
        ProcedureReturn Result
      EndIf
      ProcedureReturn #True
    EndIf
    
    Result = Render(Image, DesktopScaledX(Width), DesktopScaledY(Height), Flags)
    If Result = 0
      DeleteMapElement(SVG())
    ElseIf IsAny
      Rekey(Result, #False)
    EndIf
    
    ProcedureReturn Result
  EndProcedure
  
  Procedure.i CatchString(Image.i, StringSVG.s, Flags.i=#False, BackColor.q=#PB_Image_Transparent, Width.d=0, Height.d=0, Font.i=#False)
    ProcedureReturn Catch(Image, ParseXML(#PB_Any, StringSVG), Flags, BackColor, Width, Height, Font)
  EndProcedure
  
  Procedure.i CatchMemory(Image.i, *MemorySVG, SizeSVG.i, Flags.i=#False, BackColor.q=#PB_Image_Transparent, Width.d=0, Height.d=0, Font.i=#False)
    ProcedureReturn Catch(Image, CatchXML(#PB_Any, *MemorySVG, SizeSVG), Flags, BackColor, Width, Height, Font)
  EndProcedure
  
  Procedure.i Load(Image.i, File.s, Flags.i=#False, BackColor.q=#PB_Image_Transparent, Width.d=0, Height.d=0, Font.i=#False)
    ProcedureReturn Catch(Image, LoadXML(#PB_Any, File), Flags, BackColor, Width, Height, Font)
  EndProcedure
  
  Procedure Free(Image.i)
    If FindMapElement(SVG(), Str(Image))
      DeleteMapElement(SVG())
    EndIf
    If IsImage(Image) : FreeImage(Image) : EndIf
  EndProcedure
  
  CompilerIf Defined(Icon, #PB_Module)
    
    Procedure.i CreateIcon(Image.i, File.s, Flags.i=#False)
      Protected i.i, Size.i, IconID.i, Platform.i
      Protected NewList Temp.i()
      
      If Not FindMapElement(SVG(), Str(Image)) : ProcedureReturn #False : EndIf
      
      If Flags & #MacOS : Platform = Icon::#MacOS : EndIf
      If Flags & #Windows Or Platform = 0 : Platform = Platform | Icon::#Windows : EndIf
      
      IconID = Icon::Create(#PB_Any, File, Platform)
      If Not IconID : ProcedureReturn #False : EndIf
      
      Restore IconSize
      For i = 1 To 9
        Read.i Size
        AddElement(Temp())
        ; exakte Pixelgrößen ohne DPI-Skalierung; das Bild des Aufrufers bleibt unverändert
        Temp() = Render(#PB_Any, Size, Size, #Proportional | #CenterImage)
        If Temp() : Icon::AddImage(IconID, Temp()) : EndIf
      Next
      Icon::Close(IconID)
      
      ForEach Temp()
        If IsImage(Temp()) : FreeImage(Temp()) : EndIf
      Next
      
      ProcedureReturn Image
    EndProcedure
    
    DataSection
      IconSize:
      Data.i 16, 24, 32, 48, 64, 128, 256, 512, 1024
    EndDataSection
    
  CompilerEndIf
  
EndModule

;- ========  Module - Example ========

CompilerIf #PB_Compiler_IsMainFile
  Define.i Image, Width, Height, xmlSVG
  Define *Buffer
  Define.i quitWindow = #False
  
  #Example = 1
  
  ;  0: Load a SVG to the image gadget
  ;  1: Load a SVG to the image gadget (transparent)
  ;  2: Load adjusted image
  ;  3: Load & resize
  ;  4: Load & resize (#PB_Any)
  ;  5: Adjust size ratio 
  ;  6: Catch already loaded SVG (XML)
  ;  7: Load image form URL
  ; 10: Draw SVG directly on a CanvasGadget
  ; 20: Create Icons from SVG
  
  Enumeration
  	#Window
  	#Gadget
  	#Canvas
  	#Font
  	#Image
  	#Frame
  	#SVG
  EndEnumeration

  LoadFont(#Font, "Arial", 8)
  
  If OpenWindow(#Window, 0, 0, 600, 600, "SVG Example", #PB_Window_MinimizeGadget|#PB_Window_ScreenCentered)
    
    ImageGadget(#Gadget, 10, 10, 580, 580, #False)
    FrameGadget(#Frame,   9,  9, 582, 582, "", #PB_Frame_Flat)
    
    CompilerSelect #Example
      CompilerCase 1 
        
        SVG::Load(#Image, "folder-open.svg", #False, #PB_Image_Transparent)
        SetGadgetState(#Gadget, ImageID(#Image))
        
      CompilerCase 2
        
        SVG::Load(#Image, "folder-open.svg", #False, $FFFFFF, 580, 580) ; SVG::#Proportional
        SetGadgetState(#Gadget, ImageID(#Image))
        
      CompilerCase 3
        
        SVG::Load(#Image, "folder-open.svg", #False, $FFFFFF)
        SVG::Resize(#Image, 480, 480)
        SetGadgetState(#Gadget, ImageID(#Image))
        
      CompilerCase 4  
        
        Image = SVG::Load(#PB_Any, "Test.svg", #False, $FFFFFF)
        Image = SVG::Resize(Image, 480, 480)
        SetGadgetState(#Gadget, ImageID(Image))
        
      CompilerCase 5   
        
        ; SVG::Load(#Image, "ReadingGirl.svg", #False, $FFFFFF, 580, 580) ; no adjust
        SVG::Load(#Image, "ReadingGirl.svg", SVG::#Proportional|SVG::#CenterImage, $FFFFFF, 580, 580)
        
        SetGadgetState(#Gadget, ImageID(#Image))
        
      CompilerCase 6
        
        xmlSVG = LoadXML(#PB_Any, "Test.svg")
        If IsXML(xmlSVG)
          
          SVG::Catch(#Image, xmlSVG, #False, #PB_Image_Transparent)
          
          SetGadgetState(#Gadget, ImageID(#Image))
        EndIf  
        
      CompilerCase 7
        
        HideGadget(#Frame, #True)

        *Buffer = ReceiveHTTPMemory("https://upload.wikimedia.org/wikipedia/commons/0/02/SVG_logo.svg")
        If *Buffer
          SVG::CatchMemory(#Image, *Buffer, MemorySize(*Buffer), #False, #PB_Image_Transparent, 580, 580)
          FreeMemory(*Buffer)
        EndIf
        
        SetGadgetState(#Gadget, ImageID(#Image))  
        
      CompilerCase 10
        
        HideGadget(#Gadget, #True)
        
        CanvasGadget(#Canvas, 10, 10, 580, 580)
        
        SVG::Load(#SVG, "ReadingGirl.svg", SVG::#CreateNoImage)
        
        If StartVectorDrawing(CanvasVectorOutput(#Canvas))
          
          SVG::DrawVector(#SVG, 580, 580, SVG::#Proportional|SVG::#CenterImage)
        
          StopVectorDrawing()
        EndIf
        
      CompilerCase 20
        
        If SVG::Load(#SVG, "Test.svg", SVG::#CreateNoImage)
          SVG::CreateIcon(#SVG, "Test.ico", SVG::#Windows|SVG::#MacOS)
          quitWindow = #True
        EndIf
        
      CompilerDefault
        
        SVG::Load(#Image, "Test.svg", #False, $FFFFFFFF)
        SetGadgetState(#Gadget, ImageID(#Image))

    CompilerEndSelect
   
    Repeat
    	
    	Select WaitWindowEvent()
    		Case #PB_Event_CloseWindow
    			quitWindow = #True
    	EndSelect
    	
    Until quitWindow
    
    CloseWindow(#Window)
  EndIf
  
CompilerEndIf
; IDE Options = PureBasic 6.50 (Windows - x64)
; CursorPosition = 1371
; FirstLine = 1360
; Folding = ---------
; EnableXP
; DPIAware