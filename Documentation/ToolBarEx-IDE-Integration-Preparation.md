# ToolBarEx integration preparation

Branch: develop  
Status: ToolBarEx replaces the native main IDE toolbar. Native toolbars in the File Viewer and Diff window remain unchanged.

## Findings from the current IDE source

- `Source/PureBasicIDE/ToolbarManagement.pb` owns the configured main toolbar lifecycle:
  - `InitToolbar()` reads the configurable toolbar entries and theme images.
  - `CreateIDEToolBar()` builds ToolBarEx items using the existing menu command IDs.
  - `FreeIDEToolbar()` destroys the ToolBarEx gadget and releases adapter-owned external images.
- The toolbar is configurable through the existing Preferences list. Entries include Menu actions, Tools, separators, spaces and external image files.
- Toolbar actions retain their existing menu IDs; ToolBarEx posts `#PB_Event_Menu` through the existing command routing.
- The ToolBarEx adapter ensures both SpiderBasic GitHub buttons are available and uses active-theme image handles.
- ToolBarEx uses a CanvasGadget and is freed before its parent window is destroyed; it is rebuilt after toolbar preferences or theme changes.

## Implemented integration

- Menu buttons retain their existing IDs and post one normal `#PB_Event_Menu` event.
- Tool entries resolve through the existing `ToolsList()` configuration; external image files are loaded and owned by the adapter.
- Separators and fixed-width spacers are distinct ToolBarEx items. Missing theme icons use the existing fallback image.
- Theme images are borrowed, not freed by the adapter. The toolbar is released before preference-driven theme reloads.
- Debugger state is represented by a persistent toggle; compiler and GitHub enabled states are forwarded to ToolBarEx.
- The TablerTheme preview provides an icon-size selector for 16, 24 and 32 px. The choice is stored with TablerTheme and restored on startup. Other themes always use 32 px. Existing Tabler SVG icons are reused; no duplicate icon assets are needed.
- In SpiderBasic Studio, TablerTheme is the default and existing selections of other themes are migrated to it. Other themes remain visible but disabled in preferences. If TablerTheme cannot be loaded, the IDE warns and temporarily uses the built-in theme.
- The main toolbar is explicitly freed before closing the IDE window. File Viewer and Diff native toolbar metrics remain independent.

## Manual verification checklist

- Compare 24/32 logical icon sizes at 100%, 125%, 150%.
- Compare Tabler and a non-SVG theme.
- Verify separators and spaces are distinguishable.
- Verify disabled Compile/SyntaxCheck and Debugger toggle states.
- Verify all toolbar preference arrangements, including external images and Tools.
- Verify resize, maximize/restore, theme switch, preferences rebuild and shutdown.
- Verify clicks dispatch the original menu IDs exactly once.


## Adapter implementation

- `Source/PureBasicIDE/ToolBarExAdapter.pb` builds ToolBarEx from the existing toolbar preference entries.
- Existing menu IDs are used as ToolBarEx event numbers, and the adapter posts `#PB_Event_Menu` so the existing command dispatcher can remain in use.
- Theme image handles are borrowed from `ThemeManagement.pb`; only external images loaded by the adapter are released by the adapter.
- The debugger entry is created as a persistent toggle.
- `Space` is mapped to a fixed blank spacer; `Separator` remains a visible separator.
- SpiderBasic GitHub manager/sync buttons are included and their enabled state is forwarded to the adapter.
- Command enabled/disabled updates and debugger toggle updates are forwarded to ToolBarEx when it exists.
- The adapter is included after `ThemeManagement.pb`, where the theme image services and toolbar configuration are available.
- The Windows WebView panel offers a confirmed reset for the current page on an active internal server. It clears that origin's WebView storage and service workers and reloads the page; the WebView profile's HTTP cache is cleared globally, and host cookies can also be shared with other ports. External browser profiles are unaffected.
- The SpiderBasic GitHub manager derives the repository name from a valid credential-free remote URL and stores it with the URL, preferred branch and project-relative local repository path in the `.sbp` file. Removing the IDE association leaves the local repository and its `origin` unchanged.
- Git initialization, status, commit and branch switching are explicit manager actions. Direct synchronization fetches, performs a fast-forward-only pull, then pushes; local changes block pull/push, and push failures are reported as failures. No force-push or automatic conflict resolution is used.
- The GitHub manager shows the newest Git operation results and output in its status pane, including the individual synchronization steps. Up to 100 entries are kept while the project remains open; the manager's Fetch, Pull and Push buttons clear this log before they run and bring the manager window back to the front afterwards.
- The manager lists changed files and previews staged and working-tree diffs, including untracked files. Added lines are highlighted green and removed lines red; the preview reads saved files only, not unsaved editor buffers. Individual Git outputs over 8 MB are reported instead of displayed.
- Changed files are checked for commit by default and can be included or excluded individually. A commit affects only checked paths and leaves staged changes to unchecked files untouched.
- Fetch is highlighted when a fresh comparison is needed. After a successful fetch, Pull or Push is enabled and highlighted only when the fetched branch is respectively ahead or behind the current branch. Diverged branches require manual resolution; a push or reopening the manager requires another fetch.
- Before pull, direct synchronization or branch switching, the manager offers to save modified IDE buffers; declining or any remaining unsaved buffer aborts the operation.
- Replacing an existing, different `origin` requires explicit confirmation before the remote or project association is changed.
- Authentication is delegated to Git Credential Manager or SSH; credentials are not stored in the project configuration. Git integration is available only on Windows, with toolbar actions disabled on unsupported platforms.
- An optional GitHub account can be saved in the selected repository's local Git configuration as `credential.https://github.com.username`. This selects an HTTPS account for Git Credential Manager without storing a token; clearing the field removes the local preference, while inherited Git configuration can still apply. It does not affect SSH.
- The GitHub manager can add the selected changed file as a literal, root-relative rule in the repository's `.gitignore`. A tracked file remains tracked and requires confirmation; no files or index entries are removed. Close `.gitignore` in the editor before using the action.
- Automated test runs were not performed; the checklist is for the user's manual verification.

