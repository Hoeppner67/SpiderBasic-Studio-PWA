; pbSVG-Icons - first rendering feasibility test
; Compile with PureBasic 6.50 x64 on Windows.
XIncludeFile "../Modules/pbSVG-Icons.pbi"

EnableExplicit

#Window = 0
#CanvasPlay = 0
#CanvasFolder = 1
#CanvasGitHub = 2

; Tabler Icons, outline, 24x24 viewBox.
; The path strings are the original SVG path "d" values.
#PathPlayerPlay = "M7 4v16l13 -8l-13 -8"
#PathFolderOpen = "M5 19l2.757 -7.351a1 1 0 0 1 .936 -.649h12.307a1 1 0 0 1 .986 1.164l-.996 5.211a2 2 0 0 1 -1.964 1.625h-14.026a2 2 0 0 1 -2 -2v-11a2 2 0 0 1 2 -2h4l3 3h7a2 2 0 0 1 2 2v2"
#PathGitHub = "M9 19c-4.3 1.4 -4.3 -2.5 -6 -3m12 5v-3.5c0 -1 .1 -1.4 -.5 -2c2.8 -.3 5.5 -1.4 5.5 -6a4.6 4.6 0 0 0 -1.3 -3.2a4.2 4.2 0 0 0 -.1 -3.2s-1.1 -.3 -3.5 1.3a12.3 12.3 0 0 0 -6.2 0c-2.4 -1.6 -3.5 -1.3 -3.5 -1.3a4.2 4.2 0 0 0 -.1 3.2a4.6 4.6 0 0 0 -1.3 3.2c0 4.6 2.7 5.7 5.5 6c-.6 .6 -.6 1.2 -.5 2v3.5"

If OpenWindow(#Window, 0, 0, 420, 170, "pbSVG-Icons - VectorDrawing feasibility test", #PB_Window_SystemMenu | #PB_Window_ScreenCentered)
  CanvasGadget(#CanvasPlay, 20, 20, 100, 100, #PB_Canvas_Border)
  CanvasGadget(#CanvasFolder, 160, 20, 100, 100, #PB_Canvas_Border)
  CanvasGadget(#CanvasGitHub, 300, 20, 100, 100, #PB_Canvas_Border)
  
  Debug "pbSVG-Icons " + SVG::#Version$
  Debug "player-play: " + Str(SVG::DrawCanvasPath(#CanvasPlay, #PathPlayerPlay, 64, RGBA(40, 126, 225, 255), 2.0))
  Debug "folder-open: " + Str(SVG::DrawCanvasPath(#CanvasFolder, #PathFolderOpen, 64, RGBA(40, 126, 225, 255), 2.0))
  Debug "brand-github: " + Str(SVG::DrawCanvasPath(#CanvasGitHub, #PathGitHub, 64, RGBA(40, 126, 225, 255), 2.0))
  
  Repeat
    Define Event = WaitWindowEvent()
  Until Event = #PB_Event_CloseWindow
EndIf
