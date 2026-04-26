# Device File Access Plan

## Goal

Define a stable file access and save model for MarkFlow across HarmonyOS device types.

The core requirement is:

- files opened into the app should remain usable after app restart
- users must clearly understand whether they are editing the original file or an imported copy
- file menu behavior must match real platform capability

## Why This Change Is Needed

Current behavior mixes two incompatible assumptions:

1. External files are treated like directly editable originals
2. Mobile devices do not reliably keep long-term access to picker-provided external URIs

This causes:

- imported files disappearing from the explorer after restart
- confusing save behavior
- users not knowing whether they are modifying the original file or only a copy

## Product Decision

MarkFlow will use different file models by device class.

### 2-in-1

Use a linked-file model when supported.

- `Open File...` opens the original external file
- app attempts URI persistence and activation on restart
- `Save` writes back to the original file
- `Save As...` saves to a new location

### Phone / Tablet

Use an imported-copy model.

- `Import File...` copies the chosen file into MarkFlow workspace
- editing happens on the imported copy
- `Save Back to This Copy` saves the imported copy
- `Save Back to Original...` explicitly overwrites the original file when available
- `Save As...` exports to a new location

This is not optional UI polish. It is the core file model.

## File Source Types

Each open file should carry explicit source metadata.

Suggested model fields:

- `fileAccessMode: 'linked' | 'imported' | 'workspace'`
- `originalSourceUri: string`
- `workingCopyUri: string`
- `sourceDeviceMode: '2in1' | 'mobile'`
- `canSaveBackToOriginal: boolean`

Meaning:

- `linked`: direct external file editing
- `imported`: workspace copy created from an external source
- `workspace`: normal file created inside MarkFlow workspace

## File Menu Behavior

### 2-in-1 File Menu

- `New File`
- `Open File...`
- `Save`
- `Save As...`
- `Export PDF / Print...`

### Phone / Tablet File Menu

- `New File`
- `Import File...`
- `Save Back to This Copy`
- `Save Back to Original...`
- `Save As...`
- `Export PDF / Print...`

Do not show a vague generic `Save` on phone/tablet. That would hide the most important distinction.

## Import Warning

Phone/tablet import must show a warning before import unless the user disables it.

### Dialog

Title:

- `Imported Copy`

Message:

- `This file will be imported into MarkFlow workspace.`
- `Edits are saved to the imported copy, not the original file.`
- `Use "Save Back to Original" if you want to overwrite the source file.`

Buttons:

- `Continue`
- `Cancel`

Checkbox:

- `Don't show this again`

### Preference

Persist a boolean preference, for example:

- `skipImportWarning`

## Help Menu

Help must explicitly explain file behavior.

Add an entry such as:

- `How File Saving Works`

Content should explain:

### 2-in-1

- external files are opened directly
- `Save` writes to the original file

### Phone / Tablet

- imported files are copied into MarkFlow workspace
- `Save Back to This Copy` updates the imported copy
- `Save Back to Original...` tries to overwrite the original file when access is still available
- `Save As...` exports the current file elsewhere

Also explain why:

- some HarmonyOS devices restrict long-term direct access to external files
- imported copies keep files stable across restarts
- `Save Back to Original...` may not always be silent on phone/tablet
- if the system no longer grants access to the original external URI, MarkFlow may ask the user to choose the original location again
- this should be explained as a HarmonyOS file access limitation, not as document corruption or data loss inside MarkFlow

## First Launch Explanation

On first launch, MarkFlow must show a mandatory explanation dialog about file saving behavior.

This is separate from the per-import warning.

### Purpose

- explain the overall file model before the user edits anything
- prevent misunderstanding about imported copies versus linked originals
- reduce support confusion later

### Dialog Title

- `How MarkFlow Saves Files`

### 2-in-1 Content

- `Files opened from the system can be edited directly.`
- `Save writes back to the original file.`
- `Save As... saves a new copy.`

### Phone / Tablet Content

- `Files are imported into MarkFlow workspace before editing.`
- `Save Back to This Copy` saves the imported copy.
- `Save Back to Original...` tries to overwrite the original file.
- `If original file access is no longer available, MarkFlow may ask you to choose the original location again.`

### Shared Footer

- `This behavior follows HarmonyOS file access rules.`

### Buttons

- `Continue`

### Checkbox

- `Don't show this again`

### Preference

Persist a boolean preference, for example:

- `skipFirstLaunchFileModeNotice`

### Relationship To Import Warning

These are not the same dialog.

- first launch dialog: explains the product-wide save model
- import warning dialog: explains that one specific import becomes a workspace copy

## Explorer Behavior

Explorer should remain simple.

- workspace files always stay in the explorer
- imported copies appear as normal workspace files
- linked files may appear in explorer only if direct access remains valid

Phone/tablet imported files should no longer depend on external URI availability after import.

## Persistence Strategy

### 2-in-1

- persist selected external file URI
- persist permission where supported
- activate permission on startup
- if activation fails, degrade gracefully and mark the file unavailable

### Phone / Tablet

- persist only workspace copy path and original source metadata
- do not depend on original external URI for normal editing

## Save Semantics

### Save Back to This Copy

- writes to workspace copy only
- always available for imported files

### Save Back to Original

- explicitly writes current content back to the original source URI
- only available when original source metadata exists and access is valid
- if direct access is unavailable, ask the user to choose the original location again
- this is a system access limitation, not a MarkFlow save bug

### Save As

- exports current content to a user-selected location
- independent from file source type

## UI Labels

The current file should expose a visible source state.

Suggested labels:

- `Linked File`
- `Imported Copy`
- `Workspace File`

These can appear in the status bar, file info area, or near the active tab title.

## Implementation Plan

### Phase 1: Models and Preferences

- add file access mode metadata to open file model
- add import warning preference
- add device mode detection service

### Phase 2: Menu Split

- split File menu labels/actions by device type
- add `How File Saving Works` help entry

### Phase 3: Phone / Tablet Import Flow

- implement import warning dialog
- copy external file into workspace
- record original source metadata
- wire `Save Back to This Copy`

### Phase 4: Save Back to Original

- add explicit save-back action for imported copies
- handle inaccessible original source cleanly

### Phase 5: 2-in-1 Linked File Flow

- add URI persistence path
- restore linked files on restart when authorization is valid

## Acceptance Criteria

The work is complete when:

- phone/tablet imported files survive app restart
- users can clearly tell whether they are editing an imported copy or a linked original
- phone/tablet File menu no longer uses ambiguous `Save`
- help content explains the difference clearly
- 2-in-1 path remains available for direct original-file editing
