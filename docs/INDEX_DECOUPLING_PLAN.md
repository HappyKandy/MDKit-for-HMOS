# Index Decoupling Plan

## Goal

Reduce the size and coupling of `Index.ets` before the next `2-in-1` explorer/workspace refactor.

The key requirement is:

- do not keep mixing phone/tablet logic with desktop logic in one page
- keep the now-stable phone/tablet model intact
- create explicit separation so the later `2-in-1` workspace-folder implementation has a clean landing point

This is not a cosmetic cleanup.

It is a prerequisite for the next desktop phase.

## Current Status

This plan is now partially completed and intentionally paused before release.

### Already Extracted

The following low-risk areas have already been split out of `Index.ets`:

- `services/mobile/mobile-file-access-ui-service.ets`
  - first-launch notice decision
  - import notice state helpers
  - active file origin status text
  - file menu label/shortcut selection

- `services/mobile/mobile-imported-copy-service.ets`
  - imported-link persistence helpers
  - imported metadata application
  - file-origin classification helper

- `services/mobile/mobile-explorer-sync-service.ets`
  - remember/remove explorer file
  - merge explorer files with current open files

- `services/mobile/mobile-explorer-delete-ui-service.ets`
  - imported delete warning detail

### Not Extracted Yet

The following higher-risk areas remain in `Index.ets` on purpose:

- `saveFileAt`
- `saveFileBackToOriginalAt`
- `saveFileAsAt`
- `saveImportedCopyIfNeeded`
- `markImportedFileSyncState`
- `openFilePicker`
- `continueImportCopyOpen`
- `openPickedFiles`
- `openFileFromTree`
- `openRecentFile`
- `handleWorkspaceConsoleMessage`

These were intentionally left in place because touching them already caused regressions in the save-back-to-original path.

### Release Decision

For the current release cycle:

- keep the extracted low-risk service split
- keep the remaining high-risk file-access mainline in `Index.ets`
- do not continue decoupling the save/open core before release

The remaining extraction work should be treated as a post-release optimization update.

## Why This Is Needed

`Index.ets` has grown back into a large mixed controller.

Current problems:

- phone/tablet file-access rules live directly in the page
- save logic, import logic, explorer sync, and help-state logic are still page-owned
- desktop and mobile behavior are still partially intertwined
- later `2-in-1` workspace-folder work would otherwise expand the page even further

If this continues, `Index.ets` becomes the permanent dumping ground for file model logic again.

## Design Principle

Separate by device domain first, then by responsibility.

Do not create one new mega-service that simply replaces `Index.ets`.

Instead:

- mobile services own phone/tablet imported-copy behavior
- desktop services own `2-in-1` linked/workspace behavior
- a thin facade routes by runtime device type
- `Index.ets` only orchestrates UI state and calls the facade

## Target Folder Structure

Add explicit device-specific service folders:

- `entry/src/main/ets/services/mobile/`
- `entry/src/main/ets/services/desktop/`
- `entry/src/main/ets/services/device-file-access/`

## Planned New Files

### Mobile Domain

#### `services/mobile/mobile-file-access-service.ets`

Responsibility:

- phone/tablet open/import behavior
- phone/tablet save routing
- imported-copy save flow orchestration

Expected scope:

- import-copy open path
- `Save Back to This Copy`
- `Save Back to Original...`
- `Save As...`
- imported sync-state transitions

#### `services/mobile/mobile-imported-copy-service.ets`

Responsibility:

- imported-copy metadata
- imported-link persistence helpers
- original-sync-state updates

Expected scope:

- remember/remove imported links
- imported metadata application
- imported copy state normalization

#### `services/mobile/mobile-file-access-ui-service.ets`

Responsibility:

- mobile save-mode labels
- mobile status text
- mobile help semantics
- import/first-launch notice state helpers

Expected scope:

- file menu label selection
- active file origin status text
- first-launch and import notice decisions

#### `services/mobile/mobile-explorer-sync-service.ets`

Responsibility:

- mobile explorer merge rules
- linked/imported section behavior
- delete-message specialization for imported copies

Expected scope:

- remember/remove explorer file
- sync explorer with current open files
- imported delete warning detail

### Desktop Domain

#### `services/desktop/desktop-file-access-service.ets`

Responsibility:

- `2-in-1` file open/save behavior

Scope for first phase:

- current linked-file save/open logic
- no workspace-folder implementation yet

Purpose:

- create a real desktop landing zone before the full explorer/workspace phase

#### `services/desktop/desktop-workspace-shell-service.ets`

Responsibility:

- workspace-folder API shell for later work

Scope for now:

- interface placeholders only
- no heavy implementation yet

Later this will hold:

- `Open Folder...`
- `workspaceRootUri`
- recent workspace
- workspace restore

#### `services/desktop/desktop-file-access-ui-service.ets`

Responsibility:

- desktop help text
- desktop menu text
- desktop status text

Purpose:

- prevent later desktop wording from leaking back into mobile code

### Shared Routing Layer

#### `services/device-file-access/device-file-access-facade-service.ets`

Responsibility:

- route operations by `RuntimeDeviceType`
- provide one narrow interface for `Index.ets`

This facade should:

- not contain business logic itself
- call mobile services for phone/tablet
- call desktop services for `2-in-1`

## Logic To Extract From `Index.ets`

### Move To `mobile-file-access-service`

Current candidates:

- `saveFileAt`
- `saveFileBackToOriginalAt`
- `saveFileAsAt`
- `saveImportedCopyIfNeeded`
- `markImportedFileSyncState`

Reason:

- these are the core mobile save-flow rules
- they should not stay page-bound

### Move To `mobile-imported-copy-service`

Current candidates:

- `rememberImportedFileLink`
- `removeImportedFileLink`
- `removeImportedFileLinksByPrefix`
- `applyImportedMetadata`

Reason:

- these are imported-copy domain rules
- they are not page concerns

### Move To `mobile-file-access-ui-service`

Current candidates:

- `maybeShowFileModeNotice`
- `toggleSkipFileModeNotice`
- `dismissFileModeNotice`
- `openImportCopyNotice`
- `closeImportCopyNotice`
- `toggleSkipImportCopyNotice`
- `getActiveFileOriginStatus`
- `shouldUseImportedCopyActions`
- `getCurrentFileMenuSaveLabel`
- `getCurrentFileMenuSecondarySaveLabel`
- `getCurrentFileMenuSecondarySaveShortcut`

Reason:

- this is file-access UI policy, not page layout

### Move To `mobile-explorer-sync-service`

Current candidates:

- `rememberExplorerFile`
- `removeExplorerFileByUri`
- `syncExplorerWithOpenFiles`
- `getDeleteNodeDetailMessage`

Reason:

- these are mobile explorer rules and should stay separate from later desktop workspace tree rules

## What Should Stay In `Index.ets`

After decoupling, `Index.ets` should keep only:

- ArkUI page state
- builder composition
- webview bridge orchestration
- menu/event forwarding
- applying results returned from services/facade

It should not keep:

- mobile imported-copy business rules
- desktop file model rules
- cross-device save policy branching

## Execution Order

### Phase 1

Create folders and service shells:

- `mobile/`
- `desktop/`
- `device-file-access/`

Add:

- `device-file-access-facade-service.ets`
- `mobile-file-access-service.ets`
- `desktop-file-access-service.ets`

Goal:

- establish the routing boundary

### Phase 2

Extract mobile save logic first.

Move:

- `saveFileAt`
- `saveFileBackToOriginalAt`
- `saveFileAsAt`
- imported copy save helpers

Goal:

- remove the heaviest business block from `Index.ets`

Current status:

- deferred until after release
- attempted once, then rolled back because it affected `Save Back to Original...`

### Phase 3

Extract imported-copy metadata and explorer sync.

Move:

- imported link helpers
- explorer merge/sync helpers
- delete detail message logic

Goal:

- isolate the mobile explorer model

Current status:

- partially completed
- helper-level extraction is done
- page-level explorer open flow still remains in `Index.ets`

### Phase 4

Extract UI policy helpers.

Move:

- file menu label rules
- origin status text
- first-launch/import notice decision helpers

Goal:

- make page code mostly declarative

Current status:

- partially completed
- menu/status/notice decision logic is extracted
- overlay composition still remains in `Index.ets`

### Phase 5

Add desktop shell services for future `2-in-1` work.

Goal:

- avoid mixing the next desktop refactor back into mobile services

Current status:

- deferred until after release
- no desktop shell service should be added again before the current release branch is stable

## Constraints

- do not change the current mobile functional behavior while decoupling
- do not merge mobile and desktop file models into a shared mutable service
- do not start `2-in-1` explorer implementation during this refactor
- preserve current save semantics and help behavior

## Definition Of Done

This decoupling phase is done when:

1. `Index.ets` is significantly smaller and no longer owns the mobile save business logic.
2. Mobile file-access logic lives under `services/mobile/`.
3. Desktop file-access shell lives under `services/desktop/`.
4. `Index.ets` talks to a device-aware facade instead of branching through most file-access logic itself.
5. The current phone/tablet behavior remains unchanged after regression testing.

## Immediate Next Step

For the current release branch:

1. stop here
2. keep the current extracted low-risk services
3. avoid further save/open-core refactors
4. move the remaining decoupling work to the post-release optimization phase

For the post-release branch:

1. revisit `mobile save/open mainline` extraction
2. add desktop shell services only when starting the real `2-in-1` workspace implementation
3. continue reducing `Index.ets` after regression risk is lower
