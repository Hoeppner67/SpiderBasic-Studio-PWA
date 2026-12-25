# ToolBarEx integration preparation

Branch: develop  
Status: adapter infrastructure added; the native IDE toolbar remains active. The adapter is included but is not called yet.

## Findings from the current IDE source

- `Source/PureBasicIDE/ToolbarManagement.pb` owns the native toolbar lifecycle:
  - `InitToolbar()` reads the configurable toolbar entries and theme images.
  - `CreateIDEToolBar()` creates native toolbar buttons using the existing menu command IDs.
  - `FreeIDEToolbar()` destroys the native toolbar and releases external image files.
- The toolbar is configurable through the existing Preferences list. Entries include Menu actions, Tools, separators, spaces and external image files.
- The native toolbar posts the existing menu IDs. ToolBarEx can post `#PB_Event_Menu`, so the same command routing can be retained.
- The IDE has conditional SpiderBasic-specific toolbar buttons (`GitHub_AddToolbarButtons()`). These must be preserved or explicitly migrated.
- ToolBarEx uses a CanvasGadget and owns a separate lifecycle. It must be freed before its parent window is destroyed and recreated after toolbar preferences/theme changes.

## Safe integration strategy

1. Keep the native implementation intact as a fallback.
2. Add a compile-time or runtime experimental switch, default OFF.
3. Build an adapter in a separate source file. The adapter translates each configured `Toolbar(i)` entry into ToolBarEx calls while preserving the original MenuID and ToolTip.
4. Reuse existing menu IDs for ToolBarEx event posting (`ToolBar::SetPostEvent(..., #PB_Event_Menu)`). Do not introduce a second command dispatcher.
5. Map:
   - `Separator` -> `ToolBar::Separator()`
   - `Space` -> fixed-width spacer/separator after verifying desired behavior
   - `Menu:...` -> menu ID resolved by the existing `ToolbarMenuID/ToolbarMenuName$` arrays
   - `Tool:...` -> existing `#MENU_AddTools_Start + ListIndex(ToolsList())`
   - `External:...` -> load image and track ownership for cleanup
6. For theme icons, load the SVG from the active theme's resolved icon path. Do not assume every theme uses Tabler filenames.
7. For disabled commands, use `ToolBar::DisableButton()` based on the same readiness state as the native toolbar.
8. Preserve debugger toggle state using `ToolBar::SetButtonState()` if supported; otherwise add a small adapter-level state update.
9. Rebuild the experimental toolbar whenever the native toolbar is currently rebuilt (startup, toolbar preference changes, theme changes, compiler readiness changes, and shutdown).
10. Keep all experimental code isolated until Windows compile and interaction tests pass.

## Important implementation risks to resolve before switching

- Existing toolbar preferences can contain external raster images, not only SVG.
- ToolBarEx image buttons accept image handles; the adapter must load SVG only for SVG files and retain a raster fallback for other image types.
- `Space` currently uses a disabled blank native button. ToolBarEx spacer behavior must be visually equivalent, not silently replaced by a separator.
- Menu command IDs must remain unchanged so existing event handling, keyboard shortcuts and menu state logic continue to work.
- The IDE's theme manager can change icon paths at runtime; image handles must be released and reloaded on theme changes.
- Avoid freeing theme-owned images from the adapter. Track which images the adapter itself loaded.
- DPI scaling has passed the current 100/125/150% measurements for the SVG image dimensions. Toolbar height remains in logical units; do not double-scale it.

## Visual test criteria during integration

- Compare 16/24/32 logical icon sizes at 100%, 125%, 150%.
- Compare Tabler and a non-SVG theme.
- Verify separators and spaces are distinguishable.
- Verify disabled Compile/SyntaxCheck and Debugger toggle states.
- Verify all toolbar preference arrangements, including external images and Tools.
- Verify resize, maximize/restore, theme switch, preferences rebuild and shutdown.
- Verify clicks dispatch the original menu IDs exactly once.


## Adapter infrastructure added

- `Source/PureBasicIDE/ToolBarExAdapter.pb` builds ToolBarEx from the existing toolbar preference entries.
- Existing menu IDs are used as ToolBarEx event numbers, and the adapter posts `#PB_Event_Menu` so the existing command dispatcher can remain in use.
- Theme image handles are borrowed from `ThemeManagement.pb`; only external images loaded by the adapter are released by the adapter.
- The debugger entry is created as a persistent toggle.
- `Space` is mapped to a fixed blank spacer; `Separator` remains a visible separator.
- SpiderBasic GitHub manager/sync buttons are included and their enabled state is forwarded to the adapter.
- Command enabled/disabled updates and debugger toggle updates are forwarded to ToolBarEx when it exists.
- The adapter is included after `ThemeManagement.pb`, where the theme image services and toolbar configuration are already available.

## Remaining before activation

- Compile the IDE with the adapter included on the supported Windows build.
- Resolve any compiler diagnostics before changing the toolbar creation path.
- Then wire a default-OFF experimental switch into `CreateIDEToolBar()` and `FreeIDEToolbar()`.
- Handle layout explicitly: the native toolbar is managed by the window system, while ToolBarEx is a CanvasGadget and must occupy the same client-area strip. Do not infer this from the native toolbar height.
- Verify resize, preference rebuild, theme reload, external image ownership and shutdown before enabling the switch.

The native toolbar path has not been removed or replaced.

