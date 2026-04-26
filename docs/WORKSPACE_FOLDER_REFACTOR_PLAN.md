# Workspace Folder Refactor Plan

## Goal

Replace the current mixed file tree model with a real workspace-folder model closer to VS Code.

After this refactor:

- `Open Folder...` becomes a real first-class feature.
- The file tree represents one actual folder selected by the user.
- Tabs, file tree, new file, rename, delete, and recent workspace behavior all point to the same root.
- External single-file open remains supported, but it is no longer the main source of truth for the explorer.

## Why This Refactor Is Needed

The current explorer is not a real workspace tree.

Today it is built from two unrelated sources:

1. The app private folder `context.filesDir`
2. A synthetic list of external files patched into the tree as flat nodes

That means the current tree is not a real directory mirror. It is a hybrid view.

This causes structural problems:

- a file can be open in tabs but not truly belong to the tree
- explorer persistence becomes fragile
- restart recovery becomes inconsistent
- external document picker permissions can leave dead shell nodes
- tree operations like rename/new/delete do not map cleanly to one root folder
- behavior diverges from VS Code in a fundamental way

## Target Model

The explorer should have exactly one active workspace root.

### Core rule

`treeNodes` must always be derived from one real folder URI, never from a mixture of:

- app private files
- remembered external file URIs
- ad hoc patched nodes

### User-facing behavior

There are two entry modes:

1. `Open Folder...`
- user selects a folder
- that folder becomes the active workspace root
- explorer shows the real contents of that folder
- new file / new folder / rename / delete all operate inside that folder

2. `Open File...`
- user selects one or more files
- if no workspace is open, the parent folder of the chosen file becomes the active workspace root
- if a workspace is already open:
  - files inside the current workspace open normally
  - files outside the current workspace open in tabs, but do not mutate the workspace root automatically

This is much closer to VS Code:

- the explorer is about the workspace folder
- tabs can contain files outside the workspace, but explorer root does not become synthetic

## Recommended Product Rules

### Rule 1

Persist `lastWorkspaceFolderUri`.

On app launch:

- if `lastWorkspaceFolderUri` is still accessible, restore it
- otherwise fall back to app private folder or welcome mode

### Rule 2

Keep `Open Folder...` in the File menu and implement it properly.

This refactor is the point where that menu item becomes valid again.

### Rule 3

Do not persist synthetic external explorer nodes anymore.

Persist:

- recent files
- recent workspaces
- current workspace folder

Do not persist:

- arbitrary flat explorer file patches

### Rule 4

Preview behavior remains file-type based.

- Markdown files: preview enabled
- non-Markdown text/code files: preview auto-collapsed

This stays independent from the workspace-folder refactor.

## Data Model Changes

### Add explicit workspace state

Introduce a dedicated workspace model, for example:

`models/workspace-folder-models.ets`

Suggested fields:

- `workspaceRootUri: string`
- `workspaceRootName: string`
- `workspaceType: 'folder' | 'private' | 'none'`
- `workspaceRestorable: boolean`

### Remove explorer-as-persistence hacks

Current `explorerFiles` style persistence should be removed after migration.

The real persisted values should be:

- `lastWorkspaceFolderUri`
- `lastWorkspaceFolderName`
- `recentWorkspaceFolders`

## Architecture Changes

### Current problem

`Index.ets` still carries too much workspace orchestration logic.

### Target split

Create dedicated workspace-folder services.

Suggested files:

- `services/workspace-folder-service.ets`
- `services/workspace-folder-persistence-service.ets`
- `services/workspace-folder-picker-service.ets`
- `services/explorer-tree-builder-service.ets`

Responsibilities:

#### `workspace-folder-service.ets`

- open a workspace folder
- switch current workspace root
- validate whether a URI belongs to workspace
- resolve fallback behavior for `Open File...`

#### `workspace-folder-persistence-service.ets`

- save/load last workspace folder
- save/load recent workspace folders
- validate restore on launch

#### `workspace-folder-picker-service.ets`

- wrap real folder selection logic
- isolate platform-specific picker behavior

#### `explorer-tree-builder-service.ets`

- build explorer nodes strictly from one root folder
- no synthetic external file injection

## Explorer Rules After Refactor

### Explorer source of truth

`treeNodes = listTreeNodes(workspaceRootUri)`

That is the whole rule.

### Tree refresh

Tree refresh should always rebuild from:

- `workspaceRootUri`

Never from:

- open tabs
- remembered files
- temporary external URIs

### File opening behavior

When user opens a file from the tree:

- it must already belong to `workspaceRootUri`
- no special explorer sync is needed

### External file opening behavior

If user opens a file outside the active workspace:

Option A, recommended:

- open it in a tab
- keep explorer rooted at current workspace

Option B:

- prompt user whether to switch workspace root to that file's parent folder

Option A is closer to VS Code and lower risk.

## Launch Flow

### Current launch flow

- always bootstrap app private folder
- always create/show `welcome.md`
- explorer starts from `filesDir`

### Target launch flow

1. load preferences
2. try restore `lastWorkspaceFolderUri`
3. if valid:
- set workspace root to restored folder
- build explorer from it
- optionally restore previous open tabs later
4. if invalid:
- fall back to app private folder welcome workspace

This means the private app folder becomes a fallback workspace, not the permanent explorer root.

## `Open Folder...` Plan

### Requirement

Folder selection must not reuse the current fake flow of picking a file and stealing its parent directory.

Need a real folder-selection path.

### Implementation note

HarmonyOS picker capability must be wrapped and validated in one service first.

If true folder selection is unavailable on the current target device class:

- degrade explicitly
- do not label fake file-selection behavior as `Open Folder...`

But the architecture should still be built around a real `workspaceRootUri`.

## Migration Plan

### Phase 1: Introduce workspace root state

- add workspace root model
- add persistence for current workspace root
- keep existing tree rendering path
- stop persisting synthetic explorer file entries

### Phase 2: Move explorer build to single-root logic

- replace hybrid tree builder
- make explorer derive only from `workspaceRootUri`
- remove `explorerFiles` persistence and recovery

### Phase 3: Restore `Open Folder...`

- implement folder picker service
- switch workspace root through dedicated service
- update File menu and recent workspace entries

### Phase 4: Align file actions

- new file / folder
- rename
- delete
- tree refresh
- active file reveal in explorer

All must operate relative to `workspaceRootUri`.

### Phase 5: Polish

- active file highlight in tree
- reveal active file
- preserve expanded directories
- recent workspaces submenu

## Risks

### Risk 1

Folder picker capability may differ by device class.

Mitigation:

- isolate picker behind one service
- keep fallback behavior explicit

### Risk 2

Existing restart behavior may regress during migration.

Mitigation:

- migrate persistence in one step
- remove synthetic explorer restore once workspace root restore exists

### Risk 3

`Index.ets` may become even larger if refactor is done ad hoc.

Mitigation:

- force new workspace-folder logic into dedicated services
- keep `Index.ets` as orchestration only

## Acceptance Criteria

The refactor is complete when all of these are true:

- explorer always maps to one real folder root
- `Open Folder...` sets the workspace root explicitly
- restart restores the last valid workspace folder
- tree refresh never depends on open tabs
- tabs can open files outside workspace without corrupting explorer
- file tree no longer contains synthetic dead-shell nodes
- rename/new/delete behavior is defined relative to one folder root

## Recommended Next Step

Do not continue patching the current hybrid explorer.

The next implementation step should be:

1. add a real workspace-root state model
2. add persistence for `lastWorkspaceFolderUri`
3. remove `explorerFiles` from the explorer source-of-truth path

That is the minimum structural change needed before doing more explorer polish.
