# VS Code-like Workspace Polish Plan

## Goal

Continue pushing MDKit's workspace experience toward a more VS Code-like editor workflow without destabilizing the current core editing, preview, save, and PDF export flows.

This phase should focus on:

- keyboard-driven workflows
- smoother search and replace
- stronger tab and unsaved-state behavior
- more polished file tree interactions
- unified action entry points

This is a workspace polish phase, not a rewrite.

---

## Scope

### In Scope

- keyboard shortcut baseline
- search and replace interaction improvements
- unsaved-tab close confirmation polish
- file tree create / rename / delete workflow polish
- recent files improvements
- first version of a command palette
- small tab UX refinements

### Out Of Scope For This Phase

- PDF export architecture changes
- major WebView bridge redesign
- large visual redesign unrelated to workflow
- multi-cursor editing
- full workspace-wide search across all files
- advanced IDE features such as symbol navigation

---

## Product Principle

This phase should improve how existing workflows feel, not expand the product surface recklessly.

Rules:

- do not destabilize save, open, preview, or PDF export
- prefer small focused improvements over large coupled rewrites
- keep new logic modular instead of growing `Index.ets`
- preserve the current single-WebView workspace architecture

---

## P0

### 1. Keyboard Shortcut Baseline

Add the most important editor/workspace shortcuts first.

Target shortcuts:

- `Ctrl+S`: Save
- `Ctrl+Shift+S`: Save As
- `Ctrl+O`: Open File
- `Ctrl+F`: Find
- `Ctrl+H`: Replace
- `Ctrl+W`: Close Tab
- `Ctrl+B`: Toggle Explorer
- `Ctrl+Shift+V`: Toggle Preview
- `Esc`: Close search, overlays, or transient panels

Acceptance:

- shortcuts trigger the expected action reliably
- they do not fire in the wrong context
- focus returns to the editor where appropriate

### 2. Search And Replace Enhancement

The app already has baseline search and replace. This phase should make it feel closer to a real editor workflow.

Improvements:

- search box auto-focus when opened
- current selection or search term handling feels natural
- `Enter` moves to next match
- `Shift+Enter` moves to previous match
- clear current-match / total-match feedback
- empty-result state is explicit
- replace-one and replace-all remain stable
- closing search restores editor focus

Acceptance:

- search is usable without touch-heavy interaction
- keyboard navigation works consistently
- preview and modified-state stay correct after replacements

### 3. Unsaved Tab Close Confirmation Polish

Current unsaved handling should be made more predictable and editor-like.

Improvements:

- closing a dirty tab offers `Save / Don't Save / Cancel`
- cancel leaves the tab untouched
- save failure or save cancellation does not close the tab
- dirty-state indicators remain accurate
- future multi-tab close flows should be able to reuse the same logic

Acceptance:

- dirty tabs never disappear silently
- save and cancel paths are easy to follow
- tab state remains correct after edge cases

### 4. File Tree Workflow Polish

The file tree already supports basic actions. This phase should tighten the interaction model.

Improvements:

- creating a file enters rename mode immediately
- creating a folder enters rename mode immediately
- rename flow is stable and does not accidentally open the node
- delete confirmation is clearer for files vs folders
- active file is highlighted in the tree
- expanded directory state is preserved where practical

Acceptance:

- file tree actions feel deliberate rather than fragile
- users can perform create / rename / delete without losing context

---

## P1

### 1. Recent Files Improvements

The app already stores recent files. This phase should make that feature more practical.

Improvements:

- improve `Open Recent` presentation
- add `Clear Recent`
- handle missing or inaccessible files gracefully
- optionally show path fragments or recent-open metadata

Acceptance:

- recent files are useful rather than just recorded
- failed recent-file open does not corrupt workspace state

### 2. Command Palette V1

Add a first command palette as a unified action entry point.

Entry:

- `Ctrl+Shift+P`

Behavior:

- keyboard up/down selection
- `Enter` executes
- `Esc` closes
- lightweight filtering/matching

Initial command set:

- Save
- Save As
- Open File
- Open Recent
- Toggle Theme
- Toggle Preview
- Toggle Explorer
- Open Search
- Open Settings
- Export PDF

Acceptance:

- command palette is fast and reliable
- first version stays intentionally small
- command execution reuses existing action paths instead of duplicating business logic

### 3. Tab UX Refinement

Polish existing tab behavior to feel more editor-like.

Improvements:

- clearer active tab styling
- more reliable close-button hit area
- natural focus handoff after closing a tab
- clearer dirty-state visibility

Acceptance:

- tab interactions feel predictable
- active document context stays obvious

---

## P2

### 1. Quick Open

Add a lightweight `Ctrl+P` file switcher.

First version scope:

- open tabs
- recent files

Later expansion:

- broader workspace file search

### 2. Advanced Search Options

Potential follow-up search options:

- case-sensitive
- whole-word
- regex

### 3. Command Palette Expansion

Potential future improvements:

- better fuzzy matching
- command grouping
- recent commands

---

## Recommended Execution Order

Implement this phase incrementally in the following order:

1. keyboard shortcut baseline
2. search and replace enhancement
3. unsaved-tab close confirmation polish
4. file tree workflow polish
5. recent files improvements
6. command palette V1
7. quick open and advanced search options

Reason:

- the earlier items build directly on existing flows
- they have high user value with relatively low structural risk
- command palette works best after the underlying actions are already stable

---

## Architecture Guidance

Do not keep adding coordination logic directly into `entry/src/main/ets/pages/Index.ets`.

Preferred module additions:

- `entry/src/main/ets/services/keyboard-shortcuts-service.ets`
- `entry/src/main/ets/builders/command-palette.builder.ets`
- `entry/src/main/ets/services/command-palette-service.ets`
- `entry/src/main/ets/models/command-palette-models.ets`

Guidance by feature:

- shortcut handling should be isolated in a dedicated service
- command palette should have its own builder/service/model flow
- search improvements should extend the existing search path, not bypass it
- file tree polish should stay grouped with tree/explorer services rather than page-level ad hoc logic

---

## Risk Control

This phase must avoid regressions in the current core flows.

High-priority regression areas:

- file open/save/save as
- tab switching
- dirty-state handling
- preview update correctness
- search result synchronization
- PDF export stability

Rules:

- do not mix major refactors with new workflow features in one change
- test each improvement before moving to the next
- if a new interaction depends on global state, isolate that state explicitly

---

## Definition Of Done

This phase is complete when:

- common actions can be driven by keyboard
- search and replace feels editor-like in daily use
- dirty-tab closing behavior is predictable
- file tree operations feel stable and intentional
- recent files are genuinely useful
- command palette V1 acts as a practical unified action surface
- no regression is introduced in save, preview, or PDF export behavior
