# Workspace Refactor Plan

## Goal

Refactor the current single-file `workspace.js` implementation into a modular, lower-coupling workspace architecture without changing existing user-facing behavior.

Current target scope:

- Keep the current single WebView workspace architecture
- Preserve editor, preview, explorer, tabs, split view, theme, zoom, and bridge behavior
- Split responsibilities into smaller files
- Reduce implicit shared-state coupling
- Make future features easier to add:
  - search/highlight
  - outline tree
  - richer explorer behavior
  - better preview performance

---

## Current Problems

The current `workspace.js` already contains multiple responsibilities:

- CodeMirror editor initialization and editor events
- Markdown rendering and preview updates
- Scroll synchronization
- Tab strip rendering and tab events
- Explorer rendering and explorer interactions
- Split-pane resizing
- Theme and zoom application
- ArkTS <-> WebView bridge protocol
- Shared workspace state

This makes future changes riskier:

- one feature can accidentally affect unrelated behavior
- state transitions are hard to reason about
- bridge events and UI events are mixed together
- layout, editor, preview, and explorer logic are tightly coupled

---

## Refactor Strategy

Refactor incrementally, not as a rewrite.

Rules:

- Keep behavior stable at each step
- Move logic by responsibility
- Avoid changing protocol names unless necessary
- Do not reintroduce dual WebView architecture
- Each step should remain runnable

---

## Target File Structure

Planned structure under `entry/src/main/resources/rawfile/`:

```text
workspace.html
workspace.css
workspace.js
workspace-markdown.js
workspace-state.js
workspace-bridge.js
workspace-editor.js
workspace-preview.js
workspace-tabs.js
workspace-explorer.js
workspace-layout.js
workspace-theme.js
workspace-utils.js
```

Notes:

- `workspace.js` should eventually become a thin entry/bootstrap file
- `workspace-markdown.js` has already been extracted
- remaining modules should be split out gradually

---

## Planned Modules

### 1. `workspace-state.js`

Responsibility:

- hold shared runtime state
- centralize mutable workspace values

Expected contents:

- active tab info
- tabs list
- editor/preview split ratio
- explorer visible state
- explorer width
- zoom
- theme mode
- scroll lock state
- clipboard-ready state
- transient drag state

Benefit:

- reduces scattered top-level mutable variables
- makes data flow easier to audit

---

### 2. `workspace-bridge.js`

Responsibility:

- isolate ArkTS <-> WebView protocol
- centralize all `MDKIT_WORKSPACE:*` messages
- expose the public `window.setXxx(...)` methods

Expected contents:

- emit helpers for:
  - change
  - ready
  - tab-switch
  - tab-close
  - preview-toggle
  - split
  - tree-open
  - tree-toggle
  - tree-width
  - tree-visibility
  - tree-context
- registration of host-facing methods

Benefit:

- protocol changes stop leaking across editor/preview/explorer code
- easier to debug bridge behavior

---

### 3. `workspace-editor.js`

Responsibility:

- initialize CodeMirror
- manage editor content application
- manage editor read-only/empty state
- own editor change and scroll events

Expected contents:

- editor creation
- set content
- apply active-file state
- editor anchor line calculation
- editor scroll handling
- editor-to-preview sync trigger

Benefit:

- separates editor concerns from preview and explorer logic

---

### 4. `workspace-preview.js`

Responsibility:

- own preview rendering lifecycle
- own preview scroll mapping and reverse-sync logic

Expected contents:

- render preview
- build scroll map
- get scroll offsets
- preview anchor line calculation
- preview scroll handling
- preview-to-editor sync trigger

Benefit:

- preview logic can evolve independently
- easier to optimize large-document rendering later

---

### 5. `workspace-tabs.js`

Responsibility:

- render tab strip
- handle tab click/close interactions

Expected contents:

- tab HTML generation
- tab scroll-into-view behavior
- tab event delegation

Benefit:

- tab visuals and behavior stop being mixed into editor logic

---

### 6. `workspace-explorer.js`

Responsibility:

- render explorer tree
- handle explorer click, context menu, long press
- handle explorer drag resizing and visibility behavior

Expected contents:

- explorer rendering
- explorer width updates
- explorer collapse rules
- long-press timer logic
- explorer event delegation

Benefit:

- explorer can later be enhanced toward VS Code behavior without touching editor code

---

### 7. `workspace-layout.js`

Responsibility:

- split-pane dragging
- layout refresh after resize
- preview collapse/open behavior
- layout resync after size changes

Expected contents:

- editor/preview divider drag
- explorer divider drag glue
- sync-after-layout-change logic

Benefit:

- all resize/layout concerns live in one place

---

### 8. `workspace-theme.js`

Responsibility:

- theme application
- zoom application
- visual mode switching

Expected contents:

- set theme
- set zoom
- theme-related DOM class or dataset changes

Benefit:

- theme behavior is isolated from bridge and editor logic

---

### 9. `workspace-utils.js`

Responsibility:

- small shared helpers that are not stateful

Expected contents:

- badge helpers
- lightweight clamps
- shared DOM-safe helpers if needed

Benefit:

- avoids duplicating tiny utilities across modules

---

## Recommended Execution Order

Do not split everything at once.

Recommended order:

1. `workspace-explorer.js`
2. `workspace-tabs.js`
3. `workspace-preview.js`
4. `workspace-editor.js`
5. `workspace-bridge.js`
6. `workspace-layout.js`
7. `workspace-theme.js`
8. `workspace-state.js`
9. `workspace-utils.js`
10. reduce `workspace.js` to bootstrap only

Reason:

- explorer and tabs are visually separate and easier to isolate first
- preview and editor are more sensitive and should be moved after the simpler UI modules
- bridge/state should be extracted once module boundaries are clearer

---

## Validation Rules For Each Step

Every split step must preserve:

- editor input behavior
- code block highlighting
- preview rendering
- scroll synchronization
- explorer open/toggle/context interactions
- tab switching/closing
- split dragging
- theme switching
- zoom behavior
- empty-state behavior when no file is open

No step should proceed before the previous one is visually verified.

---

## Non-Goals For The Next Round

These should **not** be mixed into the refactor:

- new IDE features
- search panel
- outline tree
- animation redesign
- persistence redesign
- protocol renaming for cleanliness only
- CodeMirror major-version migration

The next round should focus only on structural cleanup and decoupling.

---

## Expected End State

After the refactor:

- `workspace.js` becomes a thin bootstrap file
- each module owns one clear area of behavior
- bridge protocol is centralized
- shared state is easier to inspect
- future editor/explorer/preview work becomes safer

This is the intended baseline before adding more advanced workspace features.
