# 2-in-1 Explorer Plan

## Goal

Bring the `2-in-1` file tree and workspace behavior in MarkFlow much closer to VS Code and mainstream desktop IDEs.

This plan only targets `2-in-1`.

Phone and tablet keep the current imported-copy model.

## Product Direction

On `2-in-1`, MarkFlow should behave like a desktop editor:

- a real workspace folder can be opened
- the explorer is a real directory tree, not a synthetic merge
- tabs and explorer both refer to the same filesystem model
- file operations happen on actual workspace files
- file tree behavior should match user expectations from VS Code

This means `2-in-1` must stop sharing the mobile explorer model.

## Current Gaps

Current behavior on `2-in-1` is still limited by the old hybrid model:

- explorer root is still based on `MarkFlow Files`
- external files and explorer items are still partially stitched together
- `Open Folder...` is not yet a real desktop-style workspace entry
- recent workspace, reveal-in-explorer, and root switching are incomplete
- tree state and tab state are not yet driven by one single workspace model

These limitations are acceptable on mobile, but not on `2-in-1`.

## Target UX

### Workspace Model

`2-in-1` should use one active workspace root:

- `workspaceRootUri`
- `workspaceRootName`
- `workspaceRootType = 'folder'`

Explorer should render only that workspace folder tree.

Tabs may still open files outside the workspace, but:

- workspace tree must not become a mixed synthetic tree
- out-of-workspace files should not silently pollute the explorer

### File Menu

On `2-in-1`, `File` should support:

- `New File`
- `Open File...`
- `Open Folder...`
- `Open Recent Workspace`
- `Save`
- `Save As...`
- `Export PDF / Print...`

This should be real behavior, not placeholder UI.

### Explorer Behavior

Explorer should behave like a desktop IDE:

- show the real workspace directory tree
- allow expand / collapse of nested folders
- preserve expanded state when practical
- highlight the active file
- support opening files from tree without special casing
- support context actions on real tree nodes
- support root replacement when opening another folder

### Tree Operations

Required tree operations on `2-in-1`:

- new file
- new folder
- rename
- delete
- copy
- paste
- reveal active file

The behavior must be based on the real workspace path, not a synthetic imported section.

## VS Code Alignment Rules

To keep the desktop behavior coherent, use these rules:

1. Explorer is the current workspace folder tree.
2. Opening a new tab does not rebuild explorer unless workspace root changes.
3. Files outside workspace may open in tabs, but do not automatically become explorer nodes.
4. `Open Folder...` replaces the current workspace root.
5. `Open Recent Workspace` restores the workspace root, not just one file.
6. Active file selection should reveal and highlight the matching node when the file is inside workspace.

## Architecture Direction

`2-in-1` should get a dedicated workspace-folder pipeline instead of reusing the mobile hybrid pipeline.

### Recommended State

Suggested core state:

- `workspaceRootUri`
- `workspaceRootName`
- `workspaceExpandedDirs: string[]`
- `workspaceRecentFolders: RecentWorkspaceItem[]`
- `workspaceExplorerMode: 'folder-root'`

### Recommended Separation

Keep logic split by responsibility:

- `workspace-folder-service.ets`
  - open folder
  - switch workspace
  - restore workspace

- `workspace-folder-persistence-service.ets`
  - persist and restore workspace root
  - persist expanded directory state
  - persist recent workspaces

- `workspace-folder-tree-service.ets`
  - build tree from workspace root
  - reveal active file
  - refresh affected subtree

- `workspace-folder-actions-service.ets`
  - rename
  - new file / folder
  - delete
  - copy / paste

- `workspace-folder-picker-service.ets`
  - wrap `Open Folder...`
  - hide capability checks from page code

`Index.ets` should only orchestrate these services.

## HarmonyOS Considerations

This plan assumes `2-in-1` can use the system folder-selection and persistent file-access capabilities that are not reliable on phone/tablet.

Implementation should still check capability availability explicitly.

Required areas to validate:

- folder selection support
- persisted URI permission support
- restart-time permission activation

If a specific `2-in-1` device lacks part of the capability chain, the app should fail clearly and not fall back to the mobile fake explorer model silently.

## Implementation Phases

### Phase 1: Real Workspace Root

Goal:

- introduce a real `workspaceRootUri` on `2-in-1`
- connect `Open Folder...`
- rebuild explorer strictly from workspace root

Tasks:

- add `2-in-1` folder-open service
- persist workspace root
- restore workspace root on startup
- remove synthetic external-node merging from `2-in-1`

Definition of done:

- selecting a folder replaces the explorer root
- restarting the app restores the same workspace
- explorer no longer depends on `explorerFiles` for `2-in-1`

### Phase 2: Explorer Operations

Goal:

- make tree operations behave like a normal desktop IDE

Tasks:

- rename
- new file / new folder
- delete
- copy / paste
- refresh subtree instead of full tree when possible

Definition of done:

- tree actions work on real workspace nodes
- active file remains stable after operations
- tree no longer loses state after ordinary edits

### Phase 3: VS Code-like Navigation

Goal:

- improve workspace navigation behavior

Tasks:

- reveal active file
- preserve expanded state
- restore selected node when switching tabs
- recent workspace switching

Definition of done:

- active file can be found in explorer reliably
- workspace feels stable during normal editing

### Phase 4: Permission Hardening

Goal:

- make linked-file editing and workspace restore more robust on `2-in-1`

Tasks:

- persist file permissions where supported
- activate permissions on startup
- add failure handling for revoked access

Definition of done:

- restart behavior is stable on supported `2-in-1` devices
- revoked access is surfaced clearly to the user

## Non-Goals

This plan does not change phone/tablet explorer behavior.

This plan does not reintroduce the old mixed tree:

- no `Linked` / `Imported` dual sections on `2-in-1`
- no synthetic external file injection into the desktop explorer

This plan does not attempt to make desktop and mobile tree models identical.

## Migration Strategy

When `2-in-1` folder-root mode lands:

- keep existing mobile preferences untouched
- add new `2-in-1` workspace preferences separately
- ignore mobile imported-copy sections on `2-in-1`
- migrate existing recent workspace data if format is compatible

## Validation Checklist

After implementation, validate on a real `2-in-1` device:

1. `Open Folder...` selects a folder and replaces explorer root.
2. Restart restores the last workspace.
3. `Open Recent Workspace` switches back to a prior folder.
4. Creating, renaming, and deleting files updates tree correctly.
5. Active tab highlights the matching workspace node.
6. Files outside workspace open in tabs without corrupting explorer root.
7. Expanded folders remain stable across normal edits and tab switches.
8. Permission loss on restart is handled clearly when it happens.

## Immediate Next Step

Before coding:

1. confirm this plan as the `2-in-1` direction
2. start with `Phase 1` only
3. do not mix `Phase 1` with mobile explorer changes

This keeps the desktop refactor bounded and reduces the chance of breaking the now-stable phone/tablet model.
