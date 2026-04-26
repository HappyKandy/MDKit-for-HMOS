# PLAN.md

This file defines the current product plan, roadmap, and development guardrails for this repository.

## Project Overview

MDKit is a HarmonyOS ArkTS Markdown editor and renderer for phone, tablet, and 2in1 devices.

Current product positioning:

- The current product is the MVP.
- The MVP is the current implemented product shape, not the earlier minimal concept.
- Development should continue from the existing MVP baseline without rolling the product structure back.

Bundle name: `com.example.mdkit`.

## Current MVP Definition

The accepted MVP includes the current product capabilities already present in the project:

- Markdown editing with live preview
- Web-based Markdown rendering using `markdown-it`
- LaTeX math rendering in preview and export output
- PDF export through the HarmonyOS system print/save flow
- Built-in light and dark themes
- Open and save Markdown files
- Multi-tab editing
- Workspace-style layout
- File explorer / tree panel
- Editor auto-pairing for Markdown and code-like contexts
- Mobile soft-keyboard editing comfort and scroll-past-end behavior
- Basic workspace interactions approaching a lightweight editor / IDE experience

Rules:

- Treat all of the above as part of the current MVP.
- Do not remove or down-scope existing MVP capabilities unless explicitly requested.
- Do not change product structure just to match the outdated original document.

## Product Direction

The product direction after the current MVP is to deepen the editor as a daily-use Markdown workspace before expanding into more HarmonyOS-specific platform ideas.

Confirmed priority order:

1. Release hardening
2. Settings page and editor baseline preferences
3. Search and replace
4. Markdown TOC and Mermaid
5. PDF export style presets

Broader feature areas:

1. VS Code-like editing experience
2. Markdown capability enhancement
3. Export capability enhancement
4. Productization experience

HarmonyOS-native opportunities are tracked separately in `docs/HARMONYOS_NATIVE_ROADMAP.md`. That document is a deferred platform roadmap for later work; do not execute HarmonyOS-specific roadmap items until the core editor/product roadmap above has moved further.

## Detailed Roadmap

### Phase 1: LaTeX Math Rendering

Primary goal:

- Support mathematical expression rendering in Markdown preview.

Feature scope:

- Inline math rendering
- Block math rendering
- Stable rendering inside the current preview pipeline
- Theme-compatible math display
- Reasonable fallback behavior when expressions are malformed

Recommended implementation order:

1. Choose the math rendering route and dependency strategy
2. Integrate parsing with the existing Markdown preview pipeline
3. Add preview-side styling and spacing rules
4. Verify behavior in light and dark themes
5. Verify behavior in long documents and mixed content documents

Acceptance criteria:

- Inline formulas render correctly in preview
- Block formulas render correctly in preview
- Markdown content without formulas behaves exactly as before
- Existing preview performance does not regress noticeably
- Formula rendering works under both built-in themes
- Invalid formula content does not break the entire preview

Engineering notes:

- Keep vendor assets, parser integration, styling, and preview glue code separated
- Do not merge math logic into unrelated workspace modules
- If new files are needed, create dedicated modules for math rendering and math styling

### Phase 2: PDF Export

Primary goal:

- Export the current Markdown document to PDF with acceptable readability and layout stability

Feature scope:

- Export current document to PDF
- Preserve headings, paragraphs, code blocks, lists, tables, and math rendering as much as feasible
- Keep export output visually consistent with preview expectations

Recommended implementation order:

1. Confirm the export path based on the current Web rendering approach
2. Define export-only styling rules
3. Build the export action flow
4. Validate output on representative Markdown samples
5. Handle large documents and edge-case layouts

Acceptance criteria:

- User can export the active document to PDF
- Exported PDF is readable and structurally correct
- Major Markdown blocks render acceptably in the PDF
- Math formulas are preserved in the exported result
- Export does not interfere with normal editing behavior

Engineering notes:

- Export logic must remain isolated from editor interaction logic
- Export-specific styles should not be mixed directly into general workspace styles
- Prefer a dedicated export configuration path over ad hoc conditional logic

### Phase 3: VS Code-like Workspace Refinement

Primary goal:

- Make the app feel more like a compact editor workspace without changing its core product structure

Improvement areas:

- Search and replace
- Command palette
- Keyboard shortcuts
- Recent files
- File tree rename/delete/create polish
- Better unsaved-tab close confirmation
- Layout polish
- Interaction polish
- Visual consistency
- Better editor-like affordances
- Stronger file tree and tab experience

Candidate work items:

- Better tab visuals and state feedback
- More polished explorer interactions
- Better empty states
- Better status bar and toolbar details
- Better active-file signaling
- Better split-pane behavior and resize feedback
- Better menu consistency
- Better keyboard-oriented interaction where feasible

Recommended implementation order:

1. Fix obvious workspace interaction rough edges
2. Improve visual hierarchy and consistency
3. Improve file explorer details
4. Improve tab and layout behavior
5. Add smaller editor-like quality improvements incrementally

Acceptance criteria:

- The workspace feels visually coherent across major panels
- Common workspace actions feel predictable and stable
- File switching and panel interaction feel smoother than the current version
- Refinements do not reduce maintainability or collapse module boundaries

Engineering notes:

- This phase is refinement, not a rewrite
- Avoid large visual rewrites that force broad code churn
- Improve one subsystem at a time

Current implementation note:

- The editor auto-pairing subsystem has been split into dedicated workspace modules and should continue evolving as an isolated feature line

### Phase 4: Custom Styling And Theme Customization

Primary goal:

- Allow richer user-facing customization without destabilizing the core editing experience

Feature scope:

- Settings page
- Theme setting
- Editor font, font size, and line height settings
- More built-in style options
- Better preview style customization
- Theme extension capability
- Potentially user-editable style inputs in later iterations

Recommended implementation order:

1. Separate theme tokens from feature logic more clearly
2. Define style customization boundaries
3. Add additional built-in themes or style presets
4. Add controlled customization entry points
5. Expand customization only after the data flow is stable

Acceptance criteria:

- Theme behavior remains predictable
- New style options do not break preview readability
- Customization logic remains modular
- Styling additions do not introduce scattered hard-coded values

Engineering notes:

- Separate theme tokens, preview styles, workspace chrome styles, and export styles
- Avoid mixing user-facing style configuration with low-level rendering code

## Milestone Breakdown

### Milestone A: Math Rendering Baseline

Status: baseline complete.

Deliverables:

- Math rendering dependency integrated
- Inline and block math preview support
- Theme-compatible math styles
- Basic malformed-input tolerance

Do not include:

- PDF export
- Large workspace visual redesign
- Broad customization UI

### Milestone B: Export Baseline

Status: baseline complete.

Deliverables:

- Active document PDF export
- Stable exported output for common Markdown content
- Formula output preserved acceptably

Do not include:

- Major theme system redesign
- Large workspace interaction redesign

### Milestone C: Workspace Polish

Status: active direction after release hardening and settings baseline.

Deliverables:

- More VS Code-like visual and interaction details
- Better explorer, tab, and layout polish
- Better consistency across panels and controls

Do not include:

- Unbounded feature expansion
- Overly broad refactors without milestone value

### Milestone D: Customization Expansion

Deliverables:

- Better style extensibility
- More theme and appearance options
- Cleaner customization architecture

Do not include:

- Rewriting the core app around customization

### Milestone E: Post-MVP Product Roadmap

Status: active planning sequence.

#### 1. Release Hardening

Goal:

- Make the MVP reliable enough to publish and use daily.

Deliverables:

- Complete release checklist pass
- Regression check for editing, preview, tabs, file tree, save/open, PDF export
- Improve obvious error messages
- Confirm preferences and recent files do not regress startup

#### 2. Settings Page And Editor Baseline Preferences

Goal:

- Move user-facing preferences out of scattered controls into a stable product surface.

Deliverables:

- Settings entry point: baseline complete
- Theme preference: baseline complete
- Editor font size / line height / workspace zoom preference: baseline complete
- Auto-save toggle placeholder or baseline implementation
- Persist settings through the existing preferences service

#### 3. Search And Replace

Goal:

- Add the most important editor workflow still missing from the MVP.

Deliverables:

- Find current document: baseline complete
- Next / previous match: baseline complete
- Replace one: baseline complete
- Replace all: baseline complete
- Match count and empty-result state: baseline complete
- Keyboard shortcut integration where feasible

#### 4. Markdown TOC And Mermaid

Goal:

- Improve Markdown authoring and preview power without changing the core editor model.

Deliverables:

- Generate or display document table of contents from headings
- Mermaid diagram rendering in preview
- PDF export compatibility check for TOC and Mermaid

#### 5. PDF Export Style Presets

Goal:

- Build on the stable system PDF route with user-selectable output styles.

Deliverables:

- PDF style preset model
- Presets such as notes, article, compact, and report
- Export theme choice
- Page margin, font size, and line height settings
- Future template direction for papers, notes, and reports

## Priority Rules

Use these priority rules when deciding what to build next:

1. Core rendering capability comes before appearance expansion
2. Export comes after rendering correctness
3. Workspace polish comes after the core content pipeline is stronger
4. Customization comes after core workflows are stable
5. Refactors are justified when they support the next active milestone

## Current Architecture Guidance

MDKit uses a Stage Model application with a single `entry` HAP module.

### Startup Flow

1. `AppScope/app.json5` defines app identity and shared app configuration.
2. `entry/src/main/module.json5` declares `EntryAbility` as the launcher ability.
3. `entry/src/main/ets/entryability/EntryAbility.ets` loads `pages/Index`.
4. `entry/src/main/ets/pages/Index.ets` is the main host-side page for the workspace.

### Key Directory Roles

- `AppScope/`: app-wide identity and shared resources
- `entry/src/main/ets/`: ArkTS business code
- `entry/src/main/ets/pages/`: top-level pages
- `entry/src/main/ets/services/`: service-layer logic and orchestration helpers
- `entry/src/main/ets/models/`: data models
- `entry/src/main/ets/helpers/`: low-level helpers
- `entry/src/main/ets/builders/`: UI builder logic
- `entry/src/main/resources/rawfile/`: Web workspace host page and runtime assets
- `entry/src/main/resources/rawfile/workspace/`: modular workspace runtime files
- `entry/src/main/resources/rawfile/vendor/`: third-party browser-side dependencies

### Architecture Expectations For Future Work

- New editor-side coordination logic should not be dumped into one page file
- New preview-side behavior should be added through dedicated workspace modules
- New rendering capabilities should have a clear integration layer
- New export capabilities should have a dedicated service path
- New theme or style capabilities should have dedicated style-oriented modules

## Module Planning Guidance

### ArkTS Side

Prefer keeping responsibilities separated into categories such as:

- pages
- services
- models
- helpers
- builders
- constants

If future features expand enough, create dedicated subfolders such as:

- `services/export/`
- `services/workspace/`
- `services/theme/`
- `models/export/`
- `models/workspace/`

### Web Workspace Side

Prefer keeping responsibilities separated into categories such as:

- preview rendering
- editor behavior
- theme application
- layout management
- tab rendering
- explorer behavior
- bridge communication
- feature-specific rendering modules

If future features expand enough, create dedicated subfolders such as:

- `rawfile/workspace/renderers/`
- `rawfile/workspace/themes/`
- `rawfile/workspace/export/`
- `rawfile/workspace/features/math/`

## Core Development Principles

### 1. Continue Forward From The Existing MVP

- The product remains in the MVP phase
- Development should extend the existing MVP instead of redefining it
- Avoid speculative features outside the confirmed roadmap unless explicitly requested

### 2. Multi-file Development Is Mandatory

- Always prefer multi-file development
- Never pack too much business logic into a single file
- If one file starts owning multiple responsibilities, split it
- New features should be added as focused modules rather than large edits in one file

### 3. Develop By Module Category

- Separate UI, services, helpers, models, bridge logic, and Web runtime logic
- Keep ArkTS-side logic modular under `entry/src/main/ets/`
- Keep Web workspace logic modular under `entry/src/main/resources/rawfile/workspace/`
- New responsibilities should get their own modules

### 4. Organize Files And Folders Intentionally

- Create folders when a feature area grows large enough to justify grouping
- Group files by responsibility and feature domain
- Avoid overly flat directory structures when the codebase clearly has subdomains
- Folder structure should help future iteration and maintenance

### 5. Incremental Delivery

- Implement one roadmap milestone at a time
- Complete and stabilize the current target before moving to the next major target
- Do not bundle LaTeX rendering, PDF export, and major UI refinement into a single change set

### 6. Preserve Existing Product Structure

- Do not broadly restructure the product unless explicitly requested
- Do not rewrite stable working areas only for stylistic reasons
- Refactors are allowed when they improve modularity and support the next planned milestone

### 7. Stable Behavior First

- A new feature must not break existing Markdown editing and preview behavior
- A refinement must not make the workspace less predictable
- Preserve existing working flows unless the change is intentional and clearly beneficial

### 8. One Responsibility Per Change

- Each change set should have a clear primary objective
- Avoid mixing feature delivery, large refactoring, and UI redesign in one step
- If work spans multiple layers, keep each layer modular and traceable

## Build & Development Commands

- Install dependencies: `ohpm install`
- Build debug package: `& "D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" assembleHap --no-daemon`
- Build release package: `& "D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" assembleHap --mode release --no-daemon`
- Run local tests: `& "D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" test@entry --no-daemon`
- Run device tests: `& "D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" ohosTest@entry --no-daemon`
- Run lint: `& "D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" lint --no-daemon`
- More details: `docs/HVIGOR_BUILD.md`

## Quality Expectations

Before considering a milestone complete:

- The target feature works in the current MVP structure
- Existing core editing flows still work
- The code remains modular and understandable
- New files and folders follow clear responsibility boundaries
- No major logic pile-up has been introduced into one file

## Execution Rule For Future Work

When implementing future work in this repository:

1. Confirm that the work fits the roadmap
2. Decide the module boundary before writing code
3. Decide whether new files or folders are needed
4. Implement only the current milestone scope
5. Verify that existing behavior still works
6. If one file starts getting crowded, stop and split it
7. If a new responsibility appears, give it a dedicated file or folder
8. Preserve the current MVP product structure while evolving it forward
