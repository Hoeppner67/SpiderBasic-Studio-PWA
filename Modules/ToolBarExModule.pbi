;/ ============================
;/ =   ToolBarExModule.pbi    =
;/ ============================
;/
;/ [ PB V6.50 / 64Bit / All OS / DPI ]
;/
;/ Extended ToolBar Gadget
;/
;/ © 2019 Thorsten1867 (03/2019)
;/

; Last Update: 25.12.26  (bug fixes / optimization for PB 6.50)
;
; Changed: TextButton() posts #EventType_TextButton
; Changed: GetIndex() / GetIndexFromID() return -1 if not found
; Changed: Height() / GetAttribute() return unscaled values
; Changed: Free() also removes gadgets and canvas
; Changed: An explicit height (or an existing canvas) is kept unless #AdjustHeight is set
;
; Fixed: internal icon procedures renamed (collided with WinAPI names)
; Fixed: SpinBox() starts with the minimum value instead of an empty field
; Fixed: SetItemText() also works for Image-/TextButtons
; Fixed: GetIndex() / GetIndexFromID() ignore separators and spacers
; Fixed: #AdjustButtons widths can shrink again
; Fixed: SetAttribute(#ButtonHeight) is no longer overwritten
; Fixed: Toolbar is reselected after a popup menu
;
; Added:   ToolBar::TextButton() [similar to ImageButton()]
; Renamed: ToolBar::TextButton() => ToolBar::Button() [ButtonGadget()]
;
; Added: ToolBar::Hide()
; Added: #UseExistingCanvas
;

;{ ===== MIT License =====
;
; Copyright (c) 2019 Thorsten Hoeppner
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

;{ ===== Additional tea & pizza license =====
; <purebasic@thprogs.de> has created this code. 
; If you find the code useful and you want to use it for your programs, 
; you are welcome to support my work with a cup of tea or a pizza
; (or the amount of money for it). 
; [ https://www.paypal.me/Hoeppner1867 ]
;}


;{ _____ ListEx - Commands _____

; ToolBar::AddItem()              - similar to 'AddGadgetItem()'
; ToolBar::AttachPopupMenu()      - attachs a popup menu to the button
; ToolBar::Button()               - simple toolbar button (text only)
; ToolBar::ButtonText()           - similar to 'ToolBarButtonText()'
; ToolBar::ComboBox()             - adds a ComboBox to the toolbar
; ToolBar::DisableButton()        - similar to 'DisableToolBarButton()'
; ToolBar::DisableReDraw()        - disable/enable redrawing
; ToolBar::Separator()            - similar to 'ToolBarSeparator()'
; ToolBar::EventNumber()          - returns the event number (integer) of the toolbar button
; ToolBar::EventID()              - returns the event ID (string) of the toolbar button
; ToolBar::EventState()           - returns the state of a toolbar gadget (e.g. ComboBox)
; ToolBar::Free()                 - similar to 'FreeToolBar()'
; ToolBar::Gadget()               - similar to 'CreateToolBar()'
; ToolBar::GetAttribute()         - similar to 'GetGadgetAttribute()'
; ToolBar::GetIndex()             - returns item index of the corresponding event number
; ToolBar::GetIndexFromID()       - returns item index of the corresponding event ID
; ToolBar::GetGadgetNumber()      - returns the gadget number of the gadget at index position
; ToolBar::GetItemState()         - similar to 'GetGadgetState()'
; ToolBar::GetItemText()          - similar to 'GetGadgetText()'
; ToolBar::ImageButton()          - similar to 'ToolBarImageButton()'
; ToolBar::HideButton()           - hide button
; ToolBar::Height()               - similar to 'ToolBarHeight()'
; ToolBar::SetAutoResizeFlags()   - [#MoveX|#MoveY|#ResizeWidth|#ResizeHeight]
; ToolBar::SetAttribute()         - similar to 'SetGadgetColor()'
; ToolBar::SetColor()             - similar to 'SetGadgetAttribute()'
; ToolBar::SetFont()              - similar to 'SetGadgetFont()'
; ToolBar::SetItemFlags()         - [#Top/#Bottom]
; ToolBar::SetPostEvent()         - changes PostEvent [#PB_Event_Gadget/#PB_Event_Menu]
; ToolBar::SetSpinAttribute()     - similar to 'SetGadgetAttribute()' for the SpinGadget [#PB_Spin_Minimum/#PB_Spin_Maximum]
; ToolBar::SetItemState()         - similar to 'SetGadgetState()'
; ToolBar::SetItemText()          - similar to 'SetGadgetText()'
; ToolBar::Spacer()               - inserts available space between buttons
; ToolBar::SpinBox()              - adds a SpinGadget to the toolbar
; ToolBar::ToolTip()              - similar to 'ToolBarToolTip()'
; ToolBar::TextButton()           - similar to 'ButtonGadget()'

;} -----------------------------

; XIncludeFile "ModuleEx.pbi"

DeclareModule ToolBar
  
  #Version  = 26122501
  #ModuleEx = 19112500
  
  #EnableToolBarGadgets = #True
  
  ;- ===========================================================================
  ;-   DeclareModule - Constants
  ;- ===========================================================================  

  ;{ ____ Constants_____
  #Top    = 1
  #Bottom = 2
  #Toggle = 16 ; persistent pressed state for ImageButton / TextButton
  
  ; Own bit values: independent of the OS specific #PB_ToolBar_xxx values
  EnumerationBinary Gadget
    #ImageSize_16
    #ImageSize_24
    #ButtonText
    #InlineText
    #ImageSize_32
    #AutoResize
    #AdjustHeight
    #AdjustButtons
    #AdjustAllButtons
    #RoundFocus
    #Border
    #PopupArrows
    #ToolTips
    #TextInside
    #UseExistingCanvas
  EndEnumeration
  
  Enumeration Attribute 1
    #Height
    #Spacing
    #ButtonHeight
    #ButtonWidth
    #ButtonSpacing
  EndEnumeration

  EnumerationBinary Resize
    #MoveX
    #MoveY
    #ResizeWidth
    #ResizeHeight
  EndEnumeration 
  
  Enumeration Color 1 
    #FrontColor
    #BackColor
    #FocusColor
    #SeparatorColor
    #BorderColor
  EndEnumeration

  #Event_Menu = #PB_Event_Menu 
  
  CompilerIf Defined(ModuleEx, #PB_Module)
    
    #Event_Gadget          = ModuleEx::#Event_Gadget
    #Event_Theme           = ModuleEx::#Event_Theme
    
    #EventType_ImageButton = ModuleEx::#EventType_ImageButton
    #EventType_TextButton  = ModuleEx::#EventType_TextButton
    #EventType_ComboBox    = ModuleEx::#EventType_ComboBox
    #EventType_SpinBox     = ModuleEx::#EventType_SpinBox
    #EventType_Button      = ModuleEx::#EventType_Button
    #EventType_TrackBar    = ModuleEx::#EventType_TrackBar

  CompilerElse
    
    Enumeration #PB_Event_FirstCustomValue
      #Event_Gadget
    EndEnumeration

    Enumeration #PB_EventType_FirstCustomValue
      #EventType_ImageButton
      #EventType_TextButton
      #EventType_Button
      #EventType_ComboBox
      #EventType_SpinBox
      #EventType_TrackBar
    EndEnumeration
    
  CompilerEndIf
  ;}
  
  ;- ===========================================================================
  ;-   DeclareModule - Procedures
  ;- ===========================================================================
  
  Declare   AttachPopupMenu(GNum.i, TB_Index.i, MenuNum.i)  
  Declare   ButtonText(GNum.i, TB_Index.i, Text.s)
  Declare   ClearItems(GNum.i)
  Declare   DisableButton(GNum.i, TB_Index.i, State.i)
  Declare   DisableRedraw(GNum.i, State.i=#False)
  Declare.s EventID(GNum.i)
  Declare.i EventNumber(GNum.i)
  Declare.i EventState(GNum.i)
  Declare   Free(GNum.i)
  Declare.i Gadget(GNum.i, X.i=#PB_Ignore, Y.i=#PB_Ignore, Width.i=#PB_Ignore, Height.i=#PB_Ignore, Flags.i=#False, WindowNum.i=#PB_Default)
  Declare.i GetAttribute(GNum.i, Attribute.i)
  Declare.i GetGadgetNumber(GNum.i, TB_Index.i)
  Declare.q GetData(GNum.i)
  Declare.s GetID(GNum.i)
  Declare.i GetIndex(GNum.i, EventNum.i)
  Declare.i GetIndexFromID(GNum.i, EventID.s) 
  Declare.i Height(GNum.i)
  Declare   HideButton(GNum.i, TB_Index.i, State.i)
  Declare   Hide(GNum.i, State.i=#True)
  Declare   ImageButton(GNum.i, ImageNum.i, EventNum.i=#False, Text.s="", EventID.s="", Flags.i=#False)
  Declare   RemoveItem(GNum.i, TB_Index.i)
  Declare   Separator(GNum.i, Width.i=#PB_Default)
  Declare   SetAutoResizeFlags(GNum.i, Flags.i)
  Declare   SetAttribute(GNum.i, Attribute.i, Value.i)
  Declare   SetColor(GNum.i, ColorType.i, Color.i)
  Declare   SetData(GNum.i, Value.q)
  Declare   SetFont(GNum.i, FontID.i)
  Declare   SetID(GNum.i, String.s)
  Declare   SetPostEvent(GNum.i, Event.i=#Event_Gadget)
  Declare.i GetButtonState(GNum.i, TB_Index.i)
  Declare   SetButtonState(GNum.i, TB_Index.i, State.i)
  Declare   Spacer(GNum.i, Width.i=#PB_Default)
  Declare   TextButton(GNum.i, Text.s="", EventNum.i=#False, EventID.s="", Flags.i=#False)
  Declare   ToolTip(GNum.i, TB_Index.i, Text.s)
  
  CompilerIf #EnableToolBarGadgets
    
    Declare   AddItem(GNum.i, TB_Index.i, Position.i, Text.s, ImageID.i=#False)
    Declare.i ComboBox(GNum.i, Width.i, Height.i, EventNum.i=#PB_Ignore, Text.s="", EventID.s="", Flags.i=#False)
    Declare.i GetItemState(GNum.i, TB_Index.i)
    Declare.s GetItemText(GNum.i, TB_Index.i)
    Declare   SetItemFlags(GNum.i, TB_Index.i, Flags.i)
    Declare   SetItemAttribute(GNum.i, TB_Index.i, Attribute.i, Value.i)
    Declare   SetItemState(GNum.i, TB_Index.i, State.i)
    Declare   SetItemText(GNum.i, TB_Index.i, Text.s)
    Declare.i SpinBox(GNum.i, Width.i, Height.i, Minimum.i, Maximum.i, EventNum.i=#PB_Ignore, Text.s="", EventID.s="", Flags.i=#False)
    Declare.i Button(GNum.i, Width.i, Height.i, Text.s, EventNum.i=#PB_Ignore, EventID.s="", Flags.i=#False)
    Declare.i TrackBar(GNum.i, Width.i, Height.i, Minimum.i, Maximum.i, EventNum.i=#PB_Ignore, EventID.s="", Flags.i=#False)
    
  CompilerEndIf
  
EndDeclareModule

Module ToolBar
  
  EnableExplicit
  
  UsePNGImageDecoder()
  
  ;- ===========================================================================
  ;-   Module - Constants / Structures
  ;- ===========================================================================  
  
  #NoIndex = -1
  #Round   = 7
  
  #Disable = 4   ; item flags (1 = #Top, 2 = #Bottom)
  #Hide    = 8
  
  Enumeration Items 1
    #ImageButton
    #TextButton
    #Button
    #ComboBox
    #Separator
    #Spacer
    #SpinGadget
    #TrackBar
  EndEnumeration
  
  Structure TBEx_Event_Structure     ;{ TBEx()\Event\...
    btIndex.i   ; pressed button
    Num.i
    ID.s
    State.i
  EndStructure ;}
  
  Structure TBEx_Color_Structure     ;{ TBEx()\Color\...
    Front.i
    Back.i
    Focus.i
    Border.i
    Separator.i
  EndStructure ;}
  
  Structure TBEx_Window_Structure    ;{ TBEx()\Window\...
    Num.i
    Width.i
    Height.i
  EndStructure ;}
  
  Structure TBEx_Size_Structure      ;{ TBEx()\Size\...  (unscaled)
    Height.i
    Spacing.i
    Flags.i
  EndStructure ;}
  
  Structure TBEx_Images_Structure    ;{ TBEx()\Images\...  (scaled)
    Width.i
    Height.i
  EndStructure ;}
  
  Structure TBEx_Items_Structure     ;{ TBEx()\Items\...  (scaled)
    Num.i
    Type.i
    X.i
    Y.i
    Width.i
    Height.i
    State.i
    Text.s
    ToolTip.s
    Event.i
    EventID.s
    PopupMenu.i
    Flags.i
    ImageNum.i
  EndStructure ;}
  
  Structure TBEx_Button_Structure    ;{ TBEx()\Buttons\...  (scaled)
    Width.i
    Height.i
    Spacing.i
    txtHeight.i
    Focus.i
    FixedHeight.i ; set by SetAttribute(#ButtonHeight)
  EndStructure ;}
  
  Structure ToolBarEx_Structure      ;{ TBEx()\...
    CanvasNum.i
    Quad.q
    ID.s
    FontID.i
    ReDraw.i
    Hide.i
    ToolTip.i
    PostEvent.i
    Flags.i
    AutoHeight.i  ; canvas height follows the content
    Event.TBEx_Event_Structure
    Color.TBEx_Color_Structure
    Window.TBEx_Window_Structure
    Size.TBEx_Size_Structure
    Buttons.TBEx_Button_Structure
    Images.TBEx_Images_Structure
    List Items.TBEx_Items_Structure()
  EndStructure ;}  
  Global NewMap TBEx.ToolBarEx_Structure()
  
  ;- ============================================================================
  ;-   Module - Internal
  ;- ============================================================================ 
  
  CompilerIf #PB_Compiler_OS = #PB_OS_MacOS
    ; Addition of mk-soft
    Procedure.i OSX_NSColorToRGB(NSColor.i)
      Protected.cgfloat red, green, blue
      Protected nscolorspace.i
      
      nscolorspace = CocoaMessage(0, NSColor, "colorUsingColorSpaceName:$", @"NSCalibratedRGBColorSpace")
      If nscolorspace
        CocoaMessage(@red,   nscolorspace, "redComponent")
        CocoaMessage(@green, nscolorspace, "greenComponent")
        CocoaMessage(@blue,  nscolorspace, "blueComponent")
        ProcedureReturn RGB(red * 255.0, green * 255.0, blue * 255.0)
      EndIf
    EndProcedure
    
  CompilerEndIf
  
  CompilerIf Defined(ModuleEx, #PB_Module)
    
    Procedure.i GetGadgetWindow()
      ProcedureReturn ModuleEx::GetGadgetWindow()
    EndProcedure
    
  CompilerElse  
    
    CompilerIf #PB_Compiler_OS = #PB_OS_Windows
      ; Thanks to mk-soft
      Import ""
        PB_Object_EnumerateStart(PB_Objects)
        PB_Object_EnumerateNext( PB_Objects, *ID.Integer )
        PB_Object_EnumerateAbort( PB_Objects )
        PB_Window_Objects.i
      EndImport
    CompilerElse
      ImportC ""
        PB_Object_EnumerateStart( PB_Objects )
        PB_Object_EnumerateNext( PB_Objects, *ID.Integer )
        PB_Object_EnumerateAbort( PB_Objects )
        PB_Window_Objects.i
      EndImport
    CompilerEndIf
    
    Procedure.i GetGadgetWindow()
      ; Thanks to mk-soft
      Protected.i WindowID, Window, Result = #PB_Default
      
      WindowID = UseGadgetList(0)
      
      PB_Object_EnumerateStart(PB_Window_Objects)
      While PB_Object_EnumerateNext(PB_Window_Objects, @Window)
        If WindowID = WindowID(Window)
          Result = Window
          Break
        EndIf
      Wend
      PB_Object_EnumerateAbort(PB_Window_Objects)
      
      ProcedureReturn Result
    EndProcedure
    
  CompilerEndIf
  
  Procedure.i SelectItem_(GNum.i, Index.i)
    ; Selects toolbar and item, checks the index range
    If FindMapElement(TBEx(), Str(GNum))
      If Index >= 0 And Index < ListSize(TBEx()\Items())
        ProcedureReturn Bool(SelectElement(TBEx()\Items(), Index) <> 0)
      EndIf
    EndIf
  EndProcedure
  
  Procedure.i NewItem_(Type.i)
    LastElement(TBEx()\Items())
    If AddElement(TBEx()\Items())
      TBEx()\Items()\Type      = Type
      TBEx()\Items()\Num       = #NoIndex
      TBEx()\Items()\PopupMenu = #NoIndex
      ProcedureReturn #True
    EndIf
  EndProcedure
  
  Procedure.i TextInside_()
    If TBEx()\Flags & #TextInside
      ProcedureReturn TBEx()\Buttons\txtHeight
    EndIf
  EndProcedure
  
  Procedure   DisableToolTip_()
    If TBEx()\ToolTip
      TBEx()\ToolTip = #False
      GadgetToolTip(TBEx()\CanvasNum, "")
    EndIf
  EndProcedure
  
  ;- __________ Drawing __________
  
  Procedure.i BlendColor_(Color1.i, Color2.i, Scale.i=50)
    Protected.f Blend = Scale / 100
    
    ProcedureReturn RGB(Red(Color1) * Blend + Red(Color2) * (1 - Blend), Green(Color1) * Blend + Green(Color2) * (1 - Blend), Blue(Color1) * Blend + Blue(Color2) * (1 - Blend))
  EndProcedure
  
  Procedure   UpdateHeight_()
    ; Updates the button height and (with automatic height) the canvas height
    Protected.i Height, ItemHeight, LabelHeight
    
    If StartDrawing(CanvasOutput(TBEx()\CanvasNum))
      
      If TBEx()\FontID : DrawingFont(TBEx()\FontID) : EndIf
      
      PushListPosition(TBEx()\Items())
      ForEach TBEx()\Items()
        Select TBEx()\Items()\Type
          Case #ImageButton
            ItemHeight = TBEx()\Images\Height
          Case #TextButton 
            ItemHeight = TextHeight(TBEx()\Items()\Text) 
          Default
            ItemHeight = TBEx()\Items()\Height 
        EndSelect
        If ItemHeight > Height : Height = ItemHeight : EndIf 
      Next
      PopListPosition(TBEx()\Items())
      
      If TBEx()\Flags & #ButtonText : LabelHeight = TextHeight("Abc") : EndIf 
      
      StopDrawing()
      
      If TBEx()\Buttons\FixedHeight
        If TBEx()\Buttons\Height > Height : Height = TBEx()\Buttons\Height : EndIf
      ElseIf Height
        Height + DesktopScaledY(8)
        TBEx()\Buttons\Height = Height
      Else
        Height = TBEx()\Buttons\Height
      EndIf
      
      If TBEx()\AutoHeight
        TBEx()\Size\Height = DesktopUnscaledY(Height + LabelHeight) + TBEx()\Size\Spacing * 2
        ResizeGadget(TBEx()\CanvasNum, #PB_Ignore, #PB_Ignore, #PB_Ignore, TBEx()\Size\Height)
      EndIf
      
    EndIf
    
  EndProcedure
  
  Procedure   AdjustWidths_()
    ; Needs an active drawing output
    Protected.i Width, MaxWidth
    
    If TBEx()\Flags & (#AdjustButtons | #AdjustAllButtons) = 0 : ProcedureReturn : EndIf
    
    ForEach TBEx()\Items()
      Select TBEx()\Items()\Type
        Case #ImageButton, #TextButton
          Width = 0
          If TBEx()\Items()\Type = #TextButton
            Width = TextWidth(TBEx()\Items()\Text) + DesktopScaledX(6)
          ElseIf TBEx()\Flags & #ButtonText
            Width = TextWidth(TBEx()\Items()\Text)
          EndIf
          If Width > MaxWidth : MaxWidth = Width : EndIf
          If TBEx()\Flags & #AdjustButtons
            If Width < TBEx()\Buttons\Width : Width = TBEx()\Buttons\Width : EndIf
            TBEx()\Items()\Width = Width
          EndIf
      EndSelect
    Next
    
    If TBEx()\Flags & #AdjustAllButtons And TBEx()\Flags & #AdjustButtons = 0
      If MaxWidth < TBEx()\Buttons\Width : MaxWidth = TBEx()\Buttons\Width : EndIf
      ForEach TBEx()\Items()
        Select TBEx()\Items()\Type
          Case #ImageButton, #TextButton
            TBEx()\Items()\Width = MaxWidth
        EndSelect
      Next
    EndIf
    
  EndProcedure
  
  Procedure.i SpacerWidth_(OutWidth.i)
    ; Available space for each visible spacer
    Protected.i Space, Spacers
    
    Space = DesktopScaledX(TBEx()\Size\Spacing * 2)
    
    PushListPosition(TBEx()\Items())
    ForEach TBEx()\Items()
      If TBEx()\Items()\Flags & #Hide : Continue : EndIf
      Select TBEx()\Items()\Type
        Case #ImageButton, #TextButton, #Separator
          Space + TBEx()\Items()\Width + TBEx()\Buttons\Spacing
        Case #Button, #ComboBox, #SpinGadget, #TrackBar
          Space + TBEx()\Items()\Width + TBEx()\Buttons\Spacing + DesktopScaledX(8)
        Case #Spacer
          If TBEx()\Items()\Width = 0
            Spacers + 1
          Else
            Space + TBEx()\Items()\Width
          EndIf
      EndSelect
    Next
    PopListPosition(TBEx()\Items())
    
    If Spacers And OutWidth > Space
      ProcedureReturn (OutWidth - Space) / Spacers
    EndIf
  EndProcedure
  
  Procedure   Arrow_(X.i, Y.i, Width.i, Height.i, Open.i)
    Protected.i aX, aY, aWidth, aHeight, Offset, Color

    aWidth  = DesktopScaledX(8)
    aHeight = DesktopScaledY(4)
    
    If TBEx()\Flags & #RoundFocus
      Offset = DesktopScaledX(4)
    Else
      Offset = DesktopScaledX(3)
    EndIf
    
    aX = X + Width  - aWidth  - Offset
    aY = Y + Height - aHeight - Offset
    
    If aWidth < Width And aHeight < Height 
      DrawingMode(#PB_2DDrawing_Default)
      If Open
        Color = BlendColor_($000000, TBEx()\Color\Focus)
        Line(aX, aY, aWidth, 1, Color)
        LineXY(aX, aY, aX + aWidth / 2, aY + aHeight, Color)
        LineXY(aX + aWidth / 2, aY + aHeight, aX + aWidth, aY, Color)
        FillArea(aX + aWidth / 2, aY + DesktopScaledY(2), Color, BlendColor_($000000, TBEx()\Color\Focus, 16))
      Else
        Color = BlendColor_($000000, TBEx()\Color\Back, 90)
        Line(aX, aY + aHeight, aWidth, 1, Color)
        LineXY(aX, aY + aHeight, aX + aWidth / 2, aY, Color)
        LineXY(aX + aWidth / 2, aY, aX + aWidth, aY + aHeight, Color)
        FillArea(aX + aWidth / 2, aY + aHeight - DesktopScaledY(2), Color, BlendColor_($000000, TBEx()\Color\Back))
      EndIf
    EndIf
    
  EndProcedure
  
  Procedure   Frame_(X.i, Y.i, Width.i, Height.i, Shade.i)
    Protected.i Fill, Edge
    
    Fill = BlendColor_(TBEx()\Color\Focus, TBEx()\Color\Back, Shade)
    Edge = BlendColor_(TBEx()\Color\Focus, TBEx()\Color\Back)
    
    If TBEx()\Flags & #RoundFocus
      DrawingMode(#PB_2DDrawing_Default)
      RoundBox(X, Y, Width, Height, #Round, #Round, Fill)
      DrawingMode(#PB_2DDrawing_Outlined)
      RoundBox(X, Y, Width, Height, #Round, #Round, Edge)
    Else
      DrawingMode(#PB_2DDrawing_Default)
      Box(X, Y, Width, Height, Fill)
      DrawingMode(#PB_2DDrawing_Outlined)
      Box(X, Y, Width, Height, Edge)
    EndIf
    
  EndProcedure
  
  Procedure   DrawItemImage_(Image.i, X.i, Y.i, Disabled.i)
    Protected.i Temp
    
    If IsImage(Image) = 0 : ProcedureReturn : EndIf
    
    DrawingMode(#PB_2DDrawing_AlphaBlend)
    
    If Disabled
      Temp = CopyImage(Image, #PB_Any)   ; never resize the caller's image
      If Temp
        ResizeImage(Temp, TBEx()\Images\Width, TBEx()\Images\Height, #PB_Image_Smooth)
        DrawAlphaImage(ImageID(Temp), X, Y, 128)
        FreeImage(Temp)
      EndIf
    Else
      DrawImage(ImageID(Image), X, Y, TBEx()\Images\Width, TBEx()\Images\Height)
    EndIf
    
  EndProcedure
  
  Procedure   Label_(Text.s, X.i, Y.i, Width.i, Height.i, Disabled.i)
    ; Centered and clipped text
    Protected.i txtX, Color = TBEx()\Color\Front
    
    If Disabled : Color = BlendColor_(TBEx()\Color\Front, TBEx()\Color\Back) : EndIf
    
    txtX = (Width - TextWidth(Text)) / 2
    If txtX < 0 : txtX = 0 : EndIf
    
    CompilerIf #PB_Compiler_OS <> #PB_OS_MacOS : ClipOutput(X, Y, Width, Height) : CompilerEndIf
    DrawingMode(#PB_2DDrawing_Transparent)
    DrawText(X + txtX, Y + (Height - TextHeight(Text)) / 2, Text, Color)
    CompilerIf #PB_Compiler_OS <> #PB_OS_MacOS : UnclipOutput() : CompilerEndIf
    
  EndProcedure
  
  Procedure   Draw_(Click.i=#NoIndex, PopupOpen.i=#False)
    Protected.i X, btY, btX, cbY, Disabled, TextInside, SpacerWidth, OutWidth, OutHeight
    Protected.i gX, gY, gW, gH
    
    If TBEx()\Hide : ProcedureReturn : EndIf
    
    If StartDrawing(CanvasOutput(TBEx()\CanvasNum))
      
      PushListPosition(TBEx()\Items())
      
      If TBEx()\FontID : DrawingFont(TBEx()\FontID) : EndIf
      
      OutWidth  = OutputWidth()
      OutHeight = OutputHeight()
      
      AdjustWidths_()
      
      If TBEx()\Flags & #ButtonText
        TBEx()\Buttons\txtHeight = TextHeight("ABC") 
      Else
        TBEx()\Buttons\txtHeight = 0
      EndIf
      
      TextInside  = TextInside_()
      SpacerWidth = SpacerWidth_(OutWidth)
      
      X   = DesktopScaledX(TBEx()\Size\Spacing)
      btY = (OutHeight - TBEx()\Buttons\Height - TBEx()\Buttons\txtHeight) / 2
      
      DrawingMode(#PB_2DDrawing_Default)
      Box(0, 0, OutWidth, OutHeight, TBEx()\Color\Back)
      
      ForEach TBEx()\Items()
        
        If TBEx()\Items()\Flags & #Hide : Continue : EndIf
        
        Disabled = Bool(TBEx()\Items()\Flags & #Disable <> 0)
        
        Select TBEx()\Items()\Type
          Case #ImageButton, #TextButton ;{ Buttons
            
            TBEx()\Items()\X = X
            TBEx()\Items()\Y = btY
            
            If ListIndex(TBEx()\Items()) = Click
              Frame_(X, btY, TBEx()\Items()\Width, TBEx()\Buttons\Height + TextInside, 32)
            ElseIf TBEx()\Items()\Flags & #Toggle And TBEx()\Items()\State
              Frame_(X, btY, TBEx()\Items()\Width, TBEx()\Buttons\Height + TextInside, 32)
            ElseIf ListIndex(TBEx()\Items()) = TBEx()\Buttons\Focus
              Frame_(X, btY, TBEx()\Items()\Width, TBEx()\Buttons\Height + TextInside, 20)
            EndIf
            
            If TBEx()\Items()\Type = #TextButton
              Label_(TBEx()\Items()\Text, X, btY, TBEx()\Items()\Width, TBEx()\Buttons\Height, Disabled)
            Else
              DrawItemImage_(TBEx()\Items()\ImageNum, X + (TBEx()\Items()\Width - TBEx()\Images\Width) / 2, btY + (TBEx()\Buttons\Height - TBEx()\Images\Height) / 2, Disabled)
              If TBEx()\Flags & #ButtonText
                Label_(TBEx()\Items()\Text, X, btY + TBEx()\Buttons\Height, TBEx()\Items()\Width, TBEx()\Buttons\txtHeight, Disabled)
              EndIf
            EndIf
            
            If TBEx()\Items()\PopupMenu <> #NoIndex And TBEx()\Flags & #PopupArrows
              Arrow_(X, btY, TBEx()\Items()\Width, TBEx()\Buttons\Height, Bool(PopupOpen And ListIndex(TBEx()\Items()) = Click))
            EndIf
            
            X + TBEx()\Items()\Width + TBEx()\Buttons\Spacing
            ;}
          Case #ComboBox, #SpinGadget, #Button, #TrackBar ;{ Gadgets
            
            If IsGadget(TBEx()\Items()\Num)
              
              X + DesktopScaledX(4)
              TBEx()\Items()\X = X
              
              If TBEx()\Items()\Flags & #Top
                cbY = btY + DesktopScaledY(4)
              ElseIf TBEx()\Items()\Flags & #Bottom
                cbY = btY + TBEx()\Buttons\Height - TBEx()\Items()\Height - DesktopScaledY(4)
              Else
                cbY = (OutHeight - TBEx()\Items()\Height - TBEx()\Buttons\txtHeight) / 2
              EndIf
              
              gX = DesktopUnscaledX(X)
              gY = DesktopUnscaledY(cbY)
              gW = DesktopUnscaledX(TBEx()\Items()\Width)
              gH = DesktopUnscaledY(TBEx()\Items()\Height)
              
              With TBEx()\Items()
                If GadgetX(\Num) <> gX Or GadgetY(\Num) <> gY Or GadgetWidth(\Num) <> gW Or GadgetHeight(\Num) <> gH
                  ResizeGadget(\Num, gX, gY, gW, gH)   ; avoids flickering on mouse move
                EndIf
              EndWith
              
              X + TBEx()\Items()\Width + DesktopScaledX(4) + TBEx()\Buttons\Spacing
            EndIf
            ;}
          Case #Separator ;{ Separator
            
            btX = (TBEx()\Items()\Width - DesktopScaledX(2)) / 2
            If btX < 0 : btX = 0 : EndIf
            
            DrawingMode(#PB_2DDrawing_Default)
            Box(X + btX + 1, btY + DesktopScaledY(4), DesktopScaledX(1), TBEx()\Buttons\Height - DesktopScaledY(8), BlendColor_(TBEx()\Color\Separator, TBEx()\Color\Back))
            Box(X + btX,     btY + DesktopScaledY(4), DesktopScaledX(1), TBEx()\Buttons\Height - DesktopScaledY(8), TBEx()\Color\Separator)
            
            X + TBEx()\Items()\Width + TBEx()\Buttons\Spacing
            ;}
          Case #Spacer
            If TBEx()\Items()\Width > 0
              X + TBEx()\Items()\Width
            Else
              X + SpacerWidth
            EndIf
        EndSelect
        
      Next
      
      If TBEx()\Flags & #Border
        DrawingMode(#PB_2DDrawing_Outlined)
        Box(0, 0, OutWidth, OutHeight, TBEx()\Color\Border)
      EndIf
      
      PopListPosition(TBEx()\Items())
      
      StopDrawing()
    EndIf
    
  EndProcedure
  
  Procedure   ReDraw_()
    If TBEx()\ReDraw : Draw_() : EndIf
  EndProcedure
  
  ;- __________ Events __________
  
  CompilerIf Defined(ModuleEx, #PB_Module)
    
    Procedure _ThemeHandler()
      PushMapPosition(TBEx())
      ForEach TBEx()
        If IsFont(ModuleEx::ThemeGUI\Font\Num)
          TBEx()\FontID = FontID(ModuleEx::ThemeGUI\Font\Num)
        EndIf
        TBEx()\Color\Front     = ModuleEx::ThemeGUI\FrontColor
        TBEx()\Color\Back      = ModuleEx::ThemeGUI\GadgetColor
        TBEx()\Color\Separator = ModuleEx::ThemeGUI\Button\BorderColor
        TBEx()\Color\Focus     = ModuleEx::ThemeGUI\Focus\BackColor
        TBEx()\Color\Border    = ModuleEx::ThemeGUI\BorderColor
        UpdateHeight_()
        ReDraw_()
      Next
      PopMapPosition(TBEx())
    EndProcedure
    
  CompilerEndIf
  
  Procedure   PostGadgetEvent_(EvType.i, State.i)
    ; Current toolbar and item
    Protected.i Object, Value
    
    If TBEx()\Items()\Event = #PB_Ignore
      Object = TBEx()\CanvasNum
      Value  = ListIndex(TBEx()\Items())
    Else
      Object = TBEx()\Items()\Event
      Value  = State
    EndIf
    
    PostEvent(#PB_Event_Gadget, TBEx()\Window\Num, Object, EvType, Value)
    PostEvent(#Event_Gadget,    TBEx()\Window\Num, Object, EvType, Value)
  EndProcedure
  
  Procedure _GadgetHandler()
    Protected.i GadgetNum = EventGadget(), State
    
    If FindMapElement(TBEx(), Str(GetGadgetData(GadgetNum))) And IsWindow(TBEx()\Window\Num)
      
      ForEach TBEx()\Items()
        
        If TBEx()\Items()\Num = GadgetNum
          
          State = GetGadgetState(GadgetNum)
          
          Select TBEx()\Items()\Type
            Case #SpinGadget, #TrackBar ; only report real changes
              If State = TBEx()\Items()\State : Break : EndIf
          EndSelect
          
          TBEx()\Items()\State = State
          TBEx()\Event\State   = State
          TBEx()\Event\Num     = TBEx()\Items()\Event
          TBEx()\Event\ID      = TBEx()\Items()\EventID
          
          Select TBEx()\Items()\Type
            Case #ComboBox
              PostGadgetEvent_(#EventType_ComboBox, State)
            Case #SpinGadget
              If GetGadgetText(GadgetNum) <> Str(State)
                SetGadgetText(GadgetNum, Str(State))
              EndIf
              PostGadgetEvent_(#EventType_SpinBox, State)
            Case #Button
              PostGadgetEvent_(#EventType_Button, State)
            Case #TrackBar
              PostGadgetEvent_(#EventType_TrackBar, State)
          EndSelect
          
          Break
        EndIf
        
      Next
      
    EndIf
    
  EndProcedure
  
  Procedure.i HitTest_(IncludeDisabled.i=#False)
    ; Include disabled buttons only for hover detection, never for click events.
    Protected.i X, Y, Index = #NoIndex
    
    X = GetGadgetAttribute(TBEx()\CanvasNum, #PB_Canvas_MouseX)
    Y = GetGadgetAttribute(TBEx()\CanvasNum, #PB_Canvas_MouseY)
    
    PushListPosition(TBEx()\Items())
    ForEach TBEx()\Items()
      If TBEx()\Items()\Flags & #Hide : Continue : EndIf
      If IncludeDisabled = #False And (TBEx()\Items()\Flags & #Disable) : Continue : EndIf
      Select TBEx()\Items()\Type
        Case #ImageButton, #TextButton
          If X >= TBEx()\Items()\X And X < TBEx()\Items()\X + TBEx()\Items()\Width
            If Y >= TBEx()\Items()\Y And Y < TBEx()\Items()\Y + TBEx()\Buttons\Height + TextInside_()
              Index = ListIndex(TBEx()\Items())
              Break
            EndIf
          EndIf
      EndSelect
    Next
    PopListPosition(TBEx()\Items())
    
    ProcedureReturn Index
  EndProcedure
  
  Procedure _MouseMoveHandler()
    Protected.i Index
    
    If FindMapElement(TBEx(), Str(EventGadget()))
      
      Index = HitTest_(#True)
      If Index = TBEx()\Buttons\Focus : ProcedureReturn : EndIf
      
      TBEx()\Buttons\Focus = Index
      DisableToolTip_()
      
      If Index <> #NoIndex And SelectElement(TBEx()\Items(), Index)
        If TBEx()\Items()\ToolTip
          TBEx()\ToolTip = #True
          GadgetToolTip(TBEx()\CanvasNum, TBEx()\Items()\ToolTip)
        EndIf
      EndIf
      
      Draw_()
    EndIf
    
  EndProcedure
  
  Procedure _MouseLeaveHandler()
    If FindMapElement(TBEx(), Str(EventGadget()))
      TBEx()\Buttons\Focus = #NoIndex
      DisableToolTip_()
      Draw_()
    EndIf
  EndProcedure
  
  Procedure _LeftButtonDownHandler()
    If FindMapElement(TBEx(), Str(EventGadget()))
      TBEx()\Event\btIndex = HitTest_()
      If TBEx()\Event\btIndex <> #NoIndex
        Draw_(TBEx()\Event\btIndex)
      EndIf
    EndIf
  EndProcedure
  
  Procedure _LeftButtonUpHandler()
    Protected.i Index, Pressed, EvType, X, Y
    Protected.s Key
    
    If FindMapElement(TBEx(), Str(EventGadget()))
      
      Pressed = TBEx()\Event\btIndex
      TBEx()\Event\btIndex = #NoIndex
      Index = HitTest_()
      
      If Index = #NoIndex Or Index <> Pressed Or SelectElement(TBEx()\Items(), Index) = 0 Or IsWindow(TBEx()\Window\Num) = 0
        Draw_()
        ProcedureReturn
      EndIf
      
      If TBEx()\Items()\PopupMenu = #NoIndex

        If TBEx()\Items()\Flags & #Toggle
          TBEx()\Items()\State ! #True
        EndIf
        TBEx()\Event\State = TBEx()\Items()\State
        
        If TBEx()\Items()\Type = #TextButton
          EvType = #EventType_TextButton
        Else
          EvType = #EventType_ImageButton
        EndIf
        
        TBEx()\Event\Num = TBEx()\Items()\Event
        TBEx()\Event\ID  = TBEx()\Items()\EventID
        
        Draw_()
        
        If TBEx()\PostEvent = #Event_Menu
          PostEvent(#PB_Event_Menu, TBEx()\Window\Num, TBEx()\Items()\Event, EvType, Index)
        Else
          PostEvent(#PB_Event_Gadget, TBEx()\Window\Num, TBEx()\CanvasNum, EvType, Index)
          PostEvent(#Event_Gadget,    TBEx()\Window\Num, TBEx()\CanvasNum, EvType, Index)
        EndIf
        
      ElseIf IsMenu(TBEx()\Items()\PopupMenu)
        
        DisableToolTip_()
        Draw_(Index, #True)
        
        X = DesktopScaledX(GadgetX(TBEx()\CanvasNum, #PB_Gadget_ScreenCoordinate)) + TBEx()\Items()\X
        Y = DesktopScaledY(GadgetY(TBEx()\CanvasNum, #PB_Gadget_ScreenCoordinate)) + TBEx()\Items()\Y + TBEx()\Buttons\Height + TextInside_() + TBEx()\Buttons\Spacing
        
        TBEx()\Buttons\Focus = #NoIndex
        Key = MapKey(TBEx())
        DisplayPopupMenu(TBEx()\Items()\PopupMenu, WindowID(TBEx()\Window\Num), X, Y)
        If FindMapElement(TBEx(), Key) : Draw_() : EndIf
        
      EndIf
      
    EndIf
    
  EndProcedure
  
  Procedure _ResizeHandler()
    PushMapPosition(TBEx())   ; may be called while another procedure iterates
    If FindMapElement(TBEx(), Str(EventGadget()))
      TBEx()\Size\Height = GadgetHeight(TBEx()\CanvasNum)
      Draw_()
    EndIf
    PopMapPosition(TBEx())
  EndProcedure
  
  Procedure _ResizeWindowHandler()
    Protected.i Window = EventWindow(), X, Y, Width, Height, OffSetX, OffSetY
    
    PushMapPosition(TBEx())
    
    ForEach TBEx()
      
      If TBEx()\Window\Num <> Window Or TBEx()\Flags & #AutoResize = 0 Or IsGadget(TBEx()\CanvasNum) = 0
        Continue
      EndIf
      
      OffSetX = WindowWidth(Window)  - TBEx()\Window\Width
      OffSetY = WindowHeight(Window) - TBEx()\Window\Height
      
      TBEx()\Window\Width  = WindowWidth(Window)
      TBEx()\Window\Height = WindowHeight(Window)
      
      If OffSetX = 0 And OffSetY = 0 : Continue : EndIf
      
      X = #PB_Ignore : Y = #PB_Ignore : Width = #PB_Ignore : Height = #PB_Ignore
      
      If TBEx()\Size\Flags
        If TBEx()\Size\Flags & #MoveX : X = GadgetX(TBEx()\CanvasNum) + OffSetX : EndIf
        If TBEx()\Size\Flags & #MoveY : Y = GadgetY(TBEx()\CanvasNum) + OffSetY : EndIf
        If TBEx()\Size\Flags & #ResizeWidth  : Width  = GadgetWidth(TBEx()\CanvasNum)  + OffSetX : EndIf
        If TBEx()\Size\Flags & #ResizeHeight : Height = GadgetHeight(TBEx()\CanvasNum) + OffSetY : EndIf
      Else
        Width = GadgetWidth(TBEx()\CanvasNum) + OffSetX
      EndIf
      
      ResizeGadget(TBEx()\CanvasNum, X, Y, Width, Height)
      Draw_()
      
    Next
    
    PopMapPosition(TBEx())
    
  EndProcedure
  
  Procedure   FreeItemGadget_()
    Select TBEx()\Items()\Type
      Case #ComboBox, #SpinGadget, #Button, #TrackBar
        If IsGadget(TBEx()\Items()\Num)
          If TBEx()\Items()\Type = #ComboBox
            UnbindGadgetEvent(TBEx()\Items()\Num, @_GadgetHandler(), #PB_EventType_Change)
          Else
            UnbindGadgetEvent(TBEx()\Items()\Num, @_GadgetHandler())
          EndIf
          FreeGadget(TBEx()\Items()\Num)
        EndIf
    EndSelect
  EndProcedure
  
  ;- ==========================================================================
  ;-   Module - Declared Procedures
  ;- ==========================================================================    
  
  Procedure   ButtonText(GNum.i, TB_Index.i, Text.s)
    If SelectItem_(GNum, TB_Index)
      If TBEx()\Flags & #ToolTips And TBEx()\Items()\ToolTip = TBEx()\Items()\Text
        TBEx()\Items()\ToolTip = Text   ; automatic tooltip follows the text
      EndIf
      TBEx()\Items()\Text = Text
      UpdateHeight_()
      ReDraw_()
    EndIf
  EndProcedure
  
  CompilerIf #EnableToolBarGadgets
    
    Procedure.i RegisterGadget_(Num.i, Width.i, Height.i, EventNum.i, EventID.s, Text.s)
      ; Closes the gadget list and completes the current item
      CloseGadgetList()
      
      TBEx()\Items()\Num     = Num
      TBEx()\Items()\Event   = EventNum
      TBEx()\Items()\EventID = EventID
      TBEx()\Items()\Text    = Text
      TBEx()\Items()\Width   = DesktopScaledX(Width)
      TBEx()\Items()\Height  = DesktopScaledY(Height)
      TBEx()\Items()\State   = GetGadgetState(Num)
      
      If TBEx()\FontID And TBEx()\Items()\Type <> #TrackBar
        SetGadgetFont(Num, TBEx()\FontID)
      EndIf
      
      SetGadgetData(Num, TBEx()\CanvasNum)
      
      If TBEx()\Items()\Type = #ComboBox
        BindGadgetEvent(Num, @_GadgetHandler(), #PB_EventType_Change)
      Else
        BindGadgetEvent(Num, @_GadgetHandler())
      EndIf
      
      UpdateHeight_()
      ReDraw_()
      
      ProcedureReturn Num
    EndProcedure
    
    Procedure.i ComboBox(GNum.i, Width.i, Height.i, EventNum.i=#PB_Ignore, Text.s="", EventID.s="", Flags.i=#False)
      If FindMapElement(TBEx(), Str(GNum))
        If NewItem_(#ComboBox)
          OpenGadgetList(TBEx()\CanvasNum)
          ProcedureReturn RegisterGadget_(ComboBoxGadget(#PB_Any, 0, 0, Width, Height, Flags), Width, Height, EventNum, EventID, Text)
        EndIf
      EndIf
    EndProcedure
    
    Procedure.i SpinBox(GNum.i, Width.i, Height.i, Minimum.i, Maximum.i, EventNum.i=#PB_Ignore, Text.s="", EventID.s="", Flags.i=#False)
      Protected.i Num
      If FindMapElement(TBEx(), Str(GNum))
        If NewItem_(#SpinGadget)
          OpenGadgetList(TBEx()\CanvasNum)
          Num = SpinGadget(#PB_Any, 0, 0, Width, Height, Minimum, Maximum, Flags)
          SetGadgetState(Num, Minimum)
          SetGadgetText(Num, Str(Minimum))
          ProcedureReturn RegisterGadget_(Num, Width, Height, EventNum, EventID, Text)
        EndIf
      EndIf
    EndProcedure
    
    Procedure.i Button(GNum.i, Width.i, Height.i, Text.s, EventNum.i=#PB_Ignore, EventID.s="", Flags.i=#False)
      If FindMapElement(TBEx(), Str(GNum))
        If NewItem_(#Button)
          OpenGadgetList(TBEx()\CanvasNum)
          ProcedureReturn RegisterGadget_(ButtonGadget(#PB_Any, 0, 0, Width, Height, Text, Flags), Width, Height, EventNum, EventID, Text)
        EndIf
      EndIf
    EndProcedure
    
    Procedure.i TrackBar(GNum.i, Width.i, Height.i, Minimum.i, Maximum.i, EventNum.i=#PB_Ignore, EventID.s="", Flags.i=#False)
      If FindMapElement(TBEx(), Str(GNum))
        If NewItem_(#TrackBar)
          OpenGadgetList(TBEx()\CanvasNum)
          ProcedureReturn RegisterGadget_(TrackBarGadget(#PB_Any, 0, 0, Width, Height, Minimum, Maximum, Flags), Width, Height, EventNum, EventID, "")
        EndIf
      EndIf
    EndProcedure
    
    Procedure   AddItem(GNum.i, TB_Index.i, Position.i, Text.s, ImageID.i=#False)
      If SelectItem_(GNum, TB_Index)
        If IsGadget(TBEx()\Items()\Num)
          AddGadgetItem(TBEx()\Items()\Num, Position, Text, ImageID)
        EndIf
      EndIf
    EndProcedure
    
    Procedure.i GetItemState(GNum.i, TB_Index.i)
      If SelectItem_(GNum, TB_Index)
        If IsGadget(TBEx()\Items()\Num)
          ProcedureReturn GetGadgetState(TBEx()\Items()\Num)
        EndIf
      EndIf
    EndProcedure
    
    Procedure.s GetItemText(GNum.i, TB_Index.i)
      If SelectItem_(GNum, TB_Index)
        If IsGadget(TBEx()\Items()\Num)
          ProcedureReturn GetGadgetText(TBEx()\Items()\Num)
        EndIf
        ProcedureReturn TBEx()\Items()\Text
      EndIf
      ProcedureReturn ""
    EndProcedure
    
    Procedure   SetItemFlags(GNum.i, TB_Index.i, Flags.i)
      ; #Top / #Bottom 
      If SelectItem_(GNum, TB_Index)
        TBEx()\Items()\Flags & ~(#Top | #Bottom)
        TBEx()\Items()\Flags | (Flags & (#Top | #Bottom))
        ReDraw_()
      EndIf
    EndProcedure
    
    Procedure   SetItemAttribute(GNum.i, TB_Index.i, Attribute.i, Value.i)
      If SelectItem_(GNum, TB_Index)
        If IsGadget(TBEx()\Items()\Num)
          SetGadgetAttribute(TBEx()\Items()\Num, Attribute, Value)
        EndIf
      EndIf
    EndProcedure
    
    Procedure   SetItemState(GNum.i, TB_Index.i, State.i)
      If SelectItem_(GNum, TB_Index)
        If IsGadget(TBEx()\Items()\Num)
          SetGadgetState(TBEx()\Items()\Num, State)
          If TBEx()\Items()\Type = #SpinGadget
            SetGadgetText(TBEx()\Items()\Num, Str(State))
          EndIf
          TBEx()\Items()\State = GetGadgetState(TBEx()\Items()\Num)
        EndIf
      EndIf
    EndProcedure
    
    Procedure   SetItemText(GNum.i, TB_Index.i, Text.s)
      If SelectItem_(GNum, TB_Index)
        If IsGadget(TBEx()\Items()\Num)
          SetGadgetText(TBEx()\Items()\Num, Text)
        Else
          ButtonText(GNum, TB_Index, Text)
        EndIf
      EndIf
    EndProcedure
    
  CompilerEndIf  
  
  Procedure   AttachPopupMenu(GNum.i, TB_Index.i, MenuNum.i) 
    If SelectItem_(GNum, TB_Index)
      TBEx()\Items()\PopupMenu = MenuNum
      ReDraw_()
    EndIf
  EndProcedure  
  
  Procedure   ClearItems(GNum.i)
    If FindMapElement(TBEx(), Str(GNum))
      ForEach TBEx()\Items()
        FreeItemGadget_()
      Next
      ClearList(TBEx()\Items())
      TBEx()\Buttons\Focus = #NoIndex
      TBEx()\Event\btIndex = #NoIndex
      DisableToolTip_()
      UpdateHeight_()
      ReDraw_()
    EndIf
  EndProcedure
  
  Procedure   DisableButton(GNum.i, TB_Index.i, State.i)
    If SelectItem_(GNum, TB_Index)
      If State
        TBEx()\Items()\Flags | #Disable
      Else
        TBEx()\Items()\Flags & ~#Disable
      EndIf
      If IsGadget(TBEx()\Items()\Num) : DisableGadget(TBEx()\Items()\Num, Bool(State <> 0)) : EndIf
      ReDraw_()
    EndIf
  EndProcedure  
  
  Procedure   DisableRedraw(GNum.i, State.i=#False)
    If FindMapElement(TBEx(), Str(GNum))
      TBEx()\ReDraw = Bool(Not State)
      ReDraw_()
    EndIf
  EndProcedure   
  
  Procedure.i EventNumber(GNum.i)
    If FindMapElement(TBEx(), Str(GNum))
      ProcedureReturn TBEx()\Event\Num
    EndIf
  EndProcedure
  
  Procedure.s EventID(GNum.i)
    If FindMapElement(TBEx(), Str(GNum))
      ProcedureReturn TBEx()\Event\ID
    EndIf
    ProcedureReturn ""
  EndProcedure
  
  Procedure.i EventState(GNum.i)
    If FindMapElement(TBEx(), Str(GNum))
      ProcedureReturn TBEx()\Event\State
    EndIf
  EndProcedure
  
  Procedure   Free(GNum.i)
    ; Removes gadgets, event bindings and the canvas (not an existing canvas)
    Protected.i Window, AutoResize, Others
    
    If FindMapElement(TBEx(), Str(GNum))
      
      Window     = TBEx()\Window\Num
      AutoResize = TBEx()\Flags & #AutoResize
      
      ForEach TBEx()\Items()
        FreeItemGadget_()
      Next
      
      If IsGadget(GNum)
        DisableToolTip_()
        UnbindGadgetEvent(GNum, @_MouseMoveHandler(),      #PB_EventType_MouseMove)
        UnbindGadgetEvent(GNum, @_LeftButtonDownHandler(), #PB_EventType_LeftButtonDown)
        UnbindGadgetEvent(GNum, @_LeftButtonUpHandler(),   #PB_EventType_LeftButtonUp)
        UnbindGadgetEvent(GNum, @_ResizeHandler(),         #PB_EventType_Resize)
        UnbindGadgetEvent(GNum, @_MouseLeaveHandler(),     #PB_EventType_MouseLeave)
        If TBEx()\Flags & #UseExistingCanvas = 0
          FreeGadget(GNum)
        EndIf
      EndIf
      
      DeleteMapElement(TBEx())
      
      If AutoResize And IsWindow(Window)
        ForEach TBEx()
          If TBEx()\Window\Num = Window And TBEx()\Flags & #AutoResize : Others = #True : EndIf
        Next
        If Not Others
          UnbindEvent(#PB_Event_SizeWindow, @_ResizeWindowHandler(), Window)
        EndIf
      EndIf
      
    EndIf
    
  EndProcedure
  
  Procedure.i Gadget(GNum.i, X.i=#PB_Ignore, Y.i=#PB_Ignore, Width.i=#PB_Ignore, Height.i=#PB_Ignore, Flags.i=#False, WindowNum.i=#PB_Default)
    ; #ImageSize_16|#ImageSize_24|#ImageSize_32|#ButtonText|#Border|#PopupArrows|#ToolTips
    ; #AutoResize|#AdjustButtons|#AdjustAllButtons|#AdjustHeight|#RoundFocus|#TextInside|#UseExistingCanvas
    Protected.i Result, ImageSize, AdjustHeight
    
    CompilerIf Defined(ModuleEx, #PB_Module)
      If ModuleEx::#Version < #ModuleEx : Debug "Please update ModuleEx.pbi" : EndIf 
    CompilerEndIf
    
    If WindowNum = #PB_Default : WindowNum = GetGadgetWindow() : EndIf
    
    If Flags & #ImageSize_16
      ImageSize = 16
    ElseIf Flags & #ImageSize_24
      ImageSize = 24
    Else
      ImageSize = 32
    EndIf
    
    If X = #PB_Ignore : X = 0 : EndIf
    If Y = #PB_Ignore : Y = 0 : EndIf
    If Width = #PB_Ignore
      Width = 0
      If IsWindow(WindowNum) : Width = WindowWidth(WindowNum, #PB_Window_InnerCoordinate) : EndIf
    EndIf
    
    If Height = #PB_Ignore
      Height = ImageSize + 14
      AdjustHeight = #True
      If Flags & #Border : Height + 4 : EndIf
    EndIf
    
    If Flags & #UseExistingCanvas
      If GNum = #PB_Any Or IsGadget(GNum) = 0 : ProcedureReturn #False : EndIf
      If GadgetType(GNum) <> #PB_GadgetType_Canvas : ProcedureReturn #False : EndIf
      Height = GadgetHeight(GNum)
      AdjustHeight = #False
    Else
      Result = CanvasGadget(GNum, X, Y, Width, Height, #PB_Canvas_Container)
      If Result = 0 : ProcedureReturn #False : EndIf
      If GNum = #PB_Any : GNum = Result : EndIf
      CloseGadgetList()
    EndIf
    
    If AddMapElement(TBEx(), Str(GNum))
      
      TBEx()\CanvasNum  = GNum
      TBEx()\Window\Num = WindowNum
      TBEx()\Flags      = Flags
      
      CompilerIf Defined(ModuleEx, #PB_Module)
        If ModuleEx::AddWindow(TBEx()\Window\Num, ModuleEx::#Tabulator)
          ModuleEx::AddGadget(GNum, TBEx()\Window\Num, ModuleEx::#IgnoreTabulator)
        EndIf
      CompilerEndIf
      
      TBEx()\Size\Height  = Height
      TBEx()\Size\Spacing = 3
      TBEx()\AutoHeight   = Bool(AdjustHeight Or Flags & #AdjustHeight)
      
      TBEx()\Event\btIndex   = #NoIndex
      TBEx()\Buttons\Focus   = #NoIndex
      TBEx()\Buttons\Width   = DesktopScaledX(ImageSize + 8)
      TBEx()\Buttons\Height  = DesktopScaledY(ImageSize + 8)
      TBEx()\Buttons\Spacing = DesktopScaledX(2)
      TBEx()\Images\Width    = DesktopScaledX(ImageSize)
      TBEx()\Images\Height   = DesktopScaledY(ImageSize)
      
      TBEx()\Color\Front     = $000000
      TBEx()\Color\Back      = $EDEDED
      TBEx()\Color\Separator = $A0A0A0
      TBEx()\Color\Focus     = $FF8000
      TBEx()\Color\Border    = $C7C7C7
      
      CompilerSelect #PB_Compiler_OS ;{ system colors
        CompilerCase #PB_OS_Windows
          TBEx()\Color\Back      = GetSysColor_(#COLOR_MENU)
          TBEx()\Color\Separator = GetSysColor_(#COLOR_3DSHADOW)
          TBEx()\Color\Focus     = GetSysColor_(#COLOR_MENUHILIGHT)
        CompilerCase #PB_OS_MacOS
          TBEx()\Color\Back      = OSX_NSColorToRGB(CocoaMessage(0, 0, "NSColor controlBackgroundColor"))
          TBEx()\Color\Separator = OSX_NSColorToRGB(CocoaMessage(0, 0, "NSColor separatorColor"))
          TBEx()\Color\Focus     = OSX_NSColorToRGB(CocoaMessage(0, 0, "NSColor selectedControlColor"))
          TBEx()\Color\Border    = OSX_NSColorToRGB(CocoaMessage(0, 0, "NSColor grayColor"))
      CompilerEndSelect ;}
      
      BindGadgetEvent(GNum, @_MouseMoveHandler(),      #PB_EventType_MouseMove)
      BindGadgetEvent(GNum, @_LeftButtonDownHandler(), #PB_EventType_LeftButtonDown)
      BindGadgetEvent(GNum, @_LeftButtonUpHandler(),   #PB_EventType_LeftButtonUp)
      BindGadgetEvent(GNum, @_ResizeHandler(),         #PB_EventType_Resize)
      BindGadgetEvent(GNum, @_MouseLeaveHandler(),     #PB_EventType_MouseLeave)
      
      If Flags & #AutoResize And IsWindow(WindowNum)
        TBEx()\Window\Width  = WindowWidth(WindowNum)
        TBEx()\Window\Height = WindowHeight(WindowNum)
        UnbindEvent(#PB_Event_SizeWindow, @_ResizeWindowHandler(), WindowNum) ; bind only once
        BindEvent(#PB_Event_SizeWindow, @_ResizeWindowHandler(), WindowNum)
      EndIf
      
      CompilerIf Defined(ModuleEx, #PB_Module)
        UnbindEvent(#Event_Theme, @_ThemeHandler())
        BindEvent(#Event_Theme, @_ThemeHandler())
      CompilerEndIf
      
      UpdateHeight_()
      
      TBEx()\ReDraw = #True
      Draw_()
      
    EndIf
    
    ProcedureReturn GNum
  EndProcedure    
  
  Procedure.i GetAttribute(GNum.i, Attribute.i)
    If FindMapElement(TBEx(), Str(GNum))
      Select Attribute
        Case #Height
          ProcedureReturn TBEx()\Size\Height
        Case #Spacing
          ProcedureReturn TBEx()\Size\Spacing
        Case #ButtonHeight
          ProcedureReturn DesktopUnscaledY(TBEx()\Buttons\Height)
        Case #ButtonWidth
          ProcedureReturn DesktopUnscaledX(TBEx()\Buttons\Width)
        Case #ButtonSpacing
          ProcedureReturn DesktopUnscaledX(TBEx()\Buttons\Spacing)
      EndSelect
    EndIf
  EndProcedure
  
  Procedure.i GetGadgetNumber(GNum.i, TB_Index.i)
    If SelectItem_(GNum, TB_Index)
      If IsGadget(TBEx()\Items()\Num)
        ProcedureReturn TBEx()\Items()\Num
      EndIf
    EndIf
  EndProcedure
  
  Procedure.q GetData(GNum.i)
    If FindMapElement(TBEx(), Str(GNum))
      ProcedureReturn TBEx()\Quad
    EndIf
  EndProcedure
  
  Procedure.s GetID(GNum.i)
    If FindMapElement(TBEx(), Str(GNum))
      ProcedureReturn TBEx()\ID
    EndIf
    ProcedureReturn ""
  EndProcedure
  
  Procedure.i GetIndex(GNum.i, EventNum.i) 
    ; -1 if not found
    If FindMapElement(TBEx(), Str(GNum))
      ForEach TBEx()\Items()
        If TBEx()\Items()\Type = #Separator Or TBEx()\Items()\Type = #Spacer : Continue : EndIf
        If TBEx()\Items()\Event = EventNum
          ProcedureReturn ListIndex(TBEx()\Items())
        EndIf
      Next
    EndIf
    ProcedureReturn #NoIndex
  EndProcedure  
  
  Procedure.i GetIndexFromID(GNum.i, EventID.s) 
    ; -1 if not found
    If FindMapElement(TBEx(), Str(GNum))
      ForEach TBEx()\Items()
        If TBEx()\Items()\Type = #Separator Or TBEx()\Items()\Type = #Spacer : Continue : EndIf
        If TBEx()\Items()\EventID = EventID
          ProcedureReturn ListIndex(TBEx()\Items())
        EndIf
      Next
    EndIf
    ProcedureReturn #NoIndex
  EndProcedure 
  
  Procedure.i Height(GNum.i)
    If FindMapElement(TBEx(), Str(GNum))
      ProcedureReturn TBEx()\Size\Height
    EndIf
  EndProcedure
  
  Procedure   Hide(GNum.i, State.i=#True)
    If FindMapElement(TBEx(), Str(GNum))
      TBEx()\Hide = Bool(State <> 0)
      HideGadget(GNum, TBEx()\Hide)
      Draw_()
    EndIf
  EndProcedure 
  
  Procedure   HideButton(GNum.i, TB_Index.i, State.i)
    If SelectItem_(GNum, TB_Index)
      If State
        TBEx()\Items()\Flags | #Hide
      Else
        TBEx()\Items()\Flags & ~#Hide
      EndIf
      If IsGadget(TBEx()\Items()\Num) : HideGadget(TBEx()\Items()\Num, Bool(State <> 0)) : EndIf
      ReDraw_()
    EndIf
  EndProcedure
  
  Procedure   AddButton_(Type.i, ImageNum.i, EventNum.i, Text.s, EventID.s, Flags.i)
    If NewItem_(Type)
      TBEx()\Items()\Event    = EventNum
      TBEx()\Items()\EventID  = EventID
      TBEx()\Items()\Text     = Text
      TBEx()\Items()\ImageNum = ImageNum
      TBEx()\Items()\Width    = TBEx()\Buttons\Width
      TBEx()\Items()\Flags    = Flags
      If TBEx()\Flags & #ToolTips : TBEx()\Items()\ToolTip = Text : EndIf
      UpdateHeight_()
      ReDraw_()
    EndIf
  EndProcedure
  
  Procedure   ImageButton(GNum.i, ImageNum.i, EventNum.i=#False, Text.s="", EventID.s="", Flags.i=#False)
    If FindMapElement(TBEx(), Str(GNum))
      AddButton_(#ImageButton, ImageNum, EventNum, Text, EventID, Flags)
    EndIf
  EndProcedure
  
  Procedure   TextButton(GNum.i, Text.s="", EventNum.i=#False, EventID.s="", Flags.i=#False)
    If FindMapElement(TBEx(), Str(GNum))
      AddButton_(#TextButton, #NoIndex, EventNum, Text, EventID, Flags)
    EndIf
  EndProcedure
  
  Procedure   RemoveItem(GNum.i, TB_Index.i)
    If SelectItem_(GNum, TB_Index)
      FreeItemGadget_()
      DeleteElement(TBEx()\Items())
      TBEx()\Buttons\Focus = #NoIndex
      TBEx()\Event\btIndex = #NoIndex
      DisableToolTip_()
      UpdateHeight_()
      ReDraw_()
    EndIf
  EndProcedure
  
  Procedure   Separator(GNum.i, Width.i=#PB_Default)
    If FindMapElement(TBEx(), Str(GNum))
      If Width = #PB_Default : Width = 10 : EndIf
      If NewItem_(#Separator)
        TBEx()\Items()\Width = DesktopScaledX(Width)
        ReDraw_()
      EndIf
    EndIf
  EndProcedure  
  
  Procedure   SetAutoResizeFlags(GNum.i, Flags.i)
    If FindMapElement(TBEx(), Str(GNum))
      TBEx()\Size\Flags = Flags
    EndIf
  EndProcedure
  
  Procedure   SetAttribute(GNum.i, Attribute.i, Value.i)
    If FindMapElement(TBEx(), Str(GNum))
      Select Attribute
        Case #Height
          TBEx()\AutoHeight  = #False
          TBEx()\Size\Height = Value
          ResizeGadget(TBEx()\CanvasNum, #PB_Ignore, #PB_Ignore, #PB_Ignore, Value)
        Case #Spacing
          TBEx()\Size\Spacing    = Value
          UpdateHeight_()
        Case #ButtonHeight
          TBEx()\Buttons\Height  = DesktopScaledY(Value)
          TBEx()\Buttons\FixedHeight = #True
          UpdateHeight_()
        Case #ButtonWidth
          TBEx()\Buttons\Width   = DesktopScaledX(Value)
        Case #ButtonSpacing
          TBEx()\Buttons\Spacing = DesktopScaledX(Value)
      EndSelect
      ReDraw_()
    EndIf
  EndProcedure
  
  Procedure   SetColor(GNum.i, ColorType.i, Color.i)
    If FindMapElement(TBEx(), Str(GNum))
      Select ColorType
        Case #FrontColor
          TBEx()\Color\Front     = Color
        Case #BackColor
          TBEx()\Color\Back      = Color
        Case #FocusColor
          TBEx()\Color\Focus     = Color
        Case #SeparatorColor
          TBEx()\Color\Separator = Color
        Case #BorderColor
          TBEx()\Color\Border    = Color
      EndSelect
      ReDraw_()
    EndIf
  EndProcedure
  
  Procedure   SetData(GNum.i, Value.q)
    If FindMapElement(TBEx(), Str(GNum))
      TBEx()\Quad = Value
    EndIf
  EndProcedure
  
  Procedure   SetFont(GNum.i, FontID.i)
    If FindMapElement(TBEx(), Str(GNum))
      If FontID = #PB_Default
        TBEx()\FontID = 0          ; DrawingFont() needs a real font
      Else
        TBEx()\FontID = FontID
      EndIf
      ForEach TBEx()\Items()
        Select TBEx()\Items()\Type
          Case #ComboBox, #SpinGadget, #Button
            If IsGadget(TBEx()\Items()\Num) : SetGadgetFont(TBEx()\Items()\Num, FontID) : EndIf
        EndSelect
      Next
      UpdateHeight_()
      ReDraw_()
    EndIf
  EndProcedure
  
  Procedure   SetID(GNum.i, String.s)
    If FindMapElement(TBEx(), Str(GNum))
      TBEx()\ID = String
    EndIf
  EndProcedure   
  
  Procedure   SetPostEvent(GNum.i, Event.i=#Event_Gadget)
    If FindMapElement(TBEx(), Str(GNum))
      TBEx()\PostEvent = Event
    EndIf
  EndProcedure
  
  Procedure.i GetButtonState(GNum.i, TB_Index.i)
    If SelectItem_(GNum, TB_Index)
      If TBEx()\Items()\Flags & #Toggle
        ProcedureReturn TBEx()\Items()\State
      EndIf
    EndIf
    ProcedureReturn -1
  EndProcedure

  Procedure   SetButtonState(GNum.i, TB_Index.i, State.i)
    If SelectItem_(GNum, TB_Index)
      If TBEx()\Items()\Flags & #Toggle
        TBEx()\Items()\State = Bool(State <> 0)
        ReDraw_()
      EndIf
    EndIf
  EndProcedure

  ; Adds flexible space when Width is omitted, or a fixed blank gap when Width is supplied.
  Procedure   Spacer(GNum.i, Width.i=#PB_Default)
    If FindMapElement(TBEx(), Str(GNum))
      If NewItem_(#Spacer)
        If Width <> #PB_Default
          TBEx()\Items()\Width = DesktopScaledX(Width)
        EndIf
        ReDraw_()
      EndIf
    EndIf
  EndProcedure
  
  Procedure   ToolTip(GNum.i, TB_Index.i, Text.s) 
    If SelectItem_(GNum, TB_Index)
      If IsGadget(TBEx()\Items()\Num)
        GadgetToolTip(TBEx()\Items()\Num, Text)
      Else
        TBEx()\Items()\ToolTip = Text
      EndIf
    EndIf
  EndProcedure
  
EndModule

;- ========  Module - Example ========

CompilerIf #PB_Compiler_IsMainFile
  
  UsePNGImageDecoder()
  
  Enumeration 1
    #Window
    #ToolBar
    #Font
    #Popup
    #ComboBox
    #SpinBox
    #Button
    #TrackBar
  EndEnumeration
  
  Enumeration 1
    #IMG_Save
    #IMG_Copy
    #IMG_Cut
    #IMG_Paste
    #IMG_Help
    #IMG_Star
    #IMG_World
  EndEnumeration
  
  Enumeration 10
    #Menu_Item1
    #Menu_Item2
    #TB_New
    #TB_Save
    #TB_Copy
    #TB_Cut
    #TB_Paste
    #TB_Help
  EndEnumeration
  
  Procedure LoadDemoIcon_(Image.i, File.s)
    ; Placeholder if the file is missing
    If Not LoadImage(Image, File)
      CreateImage(Image, 16, 16, 32, RGBA(0, 128, 255, 255))
    EndIf
  EndProcedure
  
  LoadDemoIcon_(#IMG_Save,  "Save.png")
  LoadDemoIcon_(#IMG_Copy,  "Copy.png")
  LoadDemoIcon_(#IMG_Cut,   "Cut.png")
  LoadDemoIcon_(#IMG_Paste, "Paste.png")
  LoadDemoIcon_(#IMG_Help,  "Help.png")
  LoadDemoIcon_(#IMG_Star,  "Star16.png")
  LoadDemoIcon_(#IMG_World, "World16.png")
  
  LoadFont(#Font, "Arial", 9)
  
  If OpenWindow(#Window, 0, 0, 600, 300, "Example", #PB_Window_SystemMenu|#PB_Window_ScreenCentered|#PB_Window_SizeGadget)
    
    If CreatePopupImageMenu(#Popup)
      MenuItem(#Menu_Item1, "Star", ImageID(#IMG_Star))
      MenuItem(#Menu_Item2, "World", ImageID(#IMG_World))
    EndIf
    
    ToolBar::Gadget(#ToolBar, #PB_Ignore, #PB_Ignore, #PB_Ignore, #PB_Ignore, ToolBar::#Border|ToolBar::#AutoResize|ToolBar::#ButtonText|ToolBar::#AdjustButtons|ToolBar::#RoundFocus|ToolBar::#PopupArrows|ToolBar::#ToolTips, #Window)
    ; |ToolBar::#TextInside|ToolBar::#AdjustHeight
    
    ToolBar::DisableRedraw(#ToolBar, #True)
    
    ToolBar::TextButton(#ToolBar, "New", #TB_New, "newID", ToolBar::#Toggle) 
    ToolBar::ImageButton(#ToolBar, #IMG_Save,  #TB_Save,  "Save",  "saveID")
    ToolBar::Separator(#ToolBar)
    ToolBar::ImageButton(#ToolBar, #IMG_Copy,  #TB_Copy,  "Copy",  "copyID")
    ToolBar::ImageButton(#ToolBar, #IMG_Cut,   #TB_Cut,   "Cut",   "cutID")
    ToolBar::ImageButton(#ToolBar, #IMG_Paste, #TB_Paste, "Paste", "pasteID")
    ToolBar::Separator(#ToolBar)
    CompilerIf ToolBar::#EnableToolBarGadgets
      ToolBar::ComboBox(#ToolBar, 60, 24, #ComboBox, "", "comboID")
      ToolBar::Separator(#ToolBar)
      ToolBar::SpinBox(#ToolBar,  40, 22, 1, 18, #SpinBox, "", "spinID", #PB_Spin_ReadOnly)
      ToolBar::Separator(#ToolBar)
      ToolBar::Button(#ToolBar, 60, 24, "Button", #Button, "buttonID", #PB_Button_Toggle)
      ToolBar::TrackBar(#ToolBar, 95, 34, 0, 10, #TrackBar, "trackID", #PB_TrackBar_Ticks)
    CompilerEndIf
    ToolBar::Spacer(#ToolBar)
    ToolBar::ImageButton(#ToolBar, #IMG_Help,  #TB_Help,  "Help",  "helpID")
    
    ToolBar::SetFont(#ToolBar, FontID(#Font))
    
    ToolBar::ToolTip(#ToolBar, 7, "ComboBox")
    ToolBar::ToolTip(#ToolBar, 9, "SpinBox")
    ToolBar::ToolTip(#ToolBar, 11, "Button")
    
    ToolBar::DisableRedraw(#ToolBar, #False)
    
    ToolBar::AttachPopupMenu(#ToolBar, 5, #Popup) ; "Paste"
    
    ToolBar::SetColor(#ToolBar, ToolBar::#FrontColor, $571313)
    
    ToolBar::DisableButton(#ToolBar, 3, #True)
    
    ToolBar::SetPostEvent(#ToolBar, #PB_Event_Menu)
    
    CompilerIf ToolBar::#EnableToolBarGadgets
      ToolBar::AddItem(#ToolBar, 7, -1, "Item 1")
      ToolBar::AddItem(#ToolBar, 7, -1, "Item 2")
      ToolBar::AddItem(#ToolBar, 7, -1, "Item 3")
      ToolBar::SetItemState(#ToolBar, 7, 0)
      ToolBar::SetItemState(#ToolBar, 9, 9)
    CompilerEndIf
    
    Define Event.i
    
    Repeat
      Event = WaitWindowEvent()
      Select Event
        Case #PB_Event_Gadget
          Select EventGadget()
            Case #ComboBox
              Debug "ComboBox State: " + Str(EventData())
            Case #SpinBox  
              Debug "SpinBox State: " + Str(EventData())
            Case #Button
              Debug "Button state: " + Str(EventData())
            Case #TrackBar
              Debug "TrackBar State: " + Str(EventData())  
          EndSelect
        Case #PB_Event_Menu
          Select EventMenu()
            Case #TB_New To #TB_Help
              Debug "Toolbar: " + ToolBar::EventID(#ToolBar) + " (" + Str(ToolBar::EventNumber(#ToolBar)) + ")"
            Case #Menu_Item1, #Menu_Item2
              Debug "Popup menu: " + Str(EventMenu())
          EndSelect
      EndSelect
    Until Event = #PB_Event_CloseWindow
    
  EndIf
  
CompilerEndIf

; IDE Options = PureBasic 6.50 (Windows - x64)
; CursorPosition = 223
; FirstLine = 208
; Folding = -------------------
; EnableXP
; DPIAware