# HarmonyOS Native Roadmap

Status: deferred independent plan.

This roadmap is intentionally separated from the current main execution path. The near-term roadmap should prioritize release hardening, settings/editor preferences, search and replace, Markdown TOC + Mermaid, and PDF style presets. HarmonyOS-native features in this document should be treated as a later product differentiation backlog unless explicitly pulled into active work.

This document extends the post-MVP roadmap with HarmonyOS-native capabilities that can make MDKit feel less like a generic web editor and more like a first-class HarmonyOS productivity app.

## Sources Checked

Official web entry points:

- HarmonyOS developer documentation: `https://developer.huawei.com/consumer/cn/doc/harmonyos-guides`
- HarmonyOS API references: `https://developer.huawei.com/consumer/cn/doc/harmonyos-references`
- HarmonyOS Samples and Codelabs: `https://developer.huawei.com/consumer/cn/codelabsPortal`

Local DevEco SDK API definitions checked for concrete API availability:

- `@ohos.file.picker.d.ts`
- `@ohos.print.d.ts`
- `@ohos.web.webview.d.ts`
- `@ohos.pasteboard.d.ts`
- `@ohos.window.d.ts`
- `@ohos.display.d.ts`
- `@ohos.app.ability.Want.d.ts`

The local SDK check matters because MDKit already proved that the system print route works better than a generic WebView PDF route. Future native features should follow the same rule: use platform capabilities where they materially improve the product.

## Product Principle

MDKit should remain a local-first Markdown workspace. HarmonyOS-native work should improve one of these areas:

- safer and smoother document workflows
- better cross-app integration
- better phone/tablet/2in1/foldable adaptation
- better system-level input and productivity behavior
- better sharing/export/continuation workflows

Avoid native integrations that add permission burden or complexity without making daily Markdown work better.

## Candidate Native Advantages

### 1. System Document Workflow

Relevant APIs:

- `picker.DocumentViewPicker`
- `DocumentViewPicker.select(...)`
- `DocumentViewPicker.save(...)`
- `DocumentSelectOptions`
- `DocumentSaveOptions`

Current state:

- MDKit already uses `DocumentViewPicker` for Markdown open/save.
- MDKit now persists a recent files list in HarmonyOS preferences and exposes it from the File menu.

Next improvements:

- Add `Open Recent` based on remembered document metadata.
- Add `Save As...` for Markdown files.
- Add safer filename handling for untitled files.
- Add import/export helpers for `.md`, `.markdown`, `.txt`, and generated `.pdf`.
- Add better user-facing errors when picker, URI, or file operations fail.

Why this is HarmonyOS-native:

- It keeps file access inside the system document permission model instead of inventing a private file browser.
- It works better with system file providers and user-selected locations.

Priority:

- High. This is the most practical post-MVP system integration.

### 2. System Print And Export

Relevant APIs:

- `webview.WebviewController.createWebPrintDocumentAdapter(jobName)`
- `print.print(jobName, printAdapter, printAttributes, context)`
- `print.PrintAttributes`

Current state:

- PDF export baseline uses the system print/save flow.
- Device validation showed this route paginates long Markdown correctly.

Next improvements:

- Add export presets before entering the system print flow:
  - article
  - notes
  - compact
  - report
- Add export style settings:
  - font size
  - line height
  - page margin
  - code block wrapping
- Add `Export HTML...` as a non-print alternative using the same rendered HTML pipeline.
- Add a dedicated PDF regression command or checklist entry.

Why this is HarmonyOS-native:

- It delegates final PDF destination and print/save UX to the system, which already proved more reliable than manual WebView PDF generation.

Priority:

- Medium-high. The baseline is already strong; polish can come after workspace/file stability.

### 3. Clipboard And Rich Copy

Relevant APIs:

- `pasteboard.getSystemPasteboard()`
- `pasteboard.createPlainTextData(...)`
- `pasteboard.createHtmlData(...)`
- `SystemPasteboard.setData(...)`
- `SystemPasteboard.getData(...)`

Product ideas:

- `Copy as Markdown`
- `Copy as HTML`
- `Copy Preview Selection`
- `Copy Code Block`
- Paste image URI or file URI into Markdown as a link or image reference.

Why this is HarmonyOS-native:

- The system pasteboard supports multiple record types, including plain text, HTML, URI, and Want records.
- MDKit can copy both source Markdown and rendered preview HTML in a way other HarmonyOS apps understand.

Priority:

- High. This is a small feature surface with high daily value.

### 4. Keyboard, Window, And 2in1 Productivity

Relevant APIs:

- `window.WindowStage`
- `window.Window`
- keyboard show/hide callbacks such as `keyboardWillShow`, `keyboardDidShow`, `keyboardWillHide`, `keyboardDidHide`
- `display.getDefaultDisplaySync()`
- display change callbacks

Current state:

- MDKit handles soft keyboard comfort inside the Web editor using `visualViewport`.

Next improvements:

- Add ArkTS-side keyboard-height fallback when WebView viewport events are insufficient.
- Add Bluetooth/physical keyboard shortcuts:
  - save
  - open
  - export PDF
  - toggle preview
  - close tab
  - switch tab
- Add layout presets for phone, tablet, and 2in1:
  - compact single-pane
  - editor + preview split
  - file tree + editor + preview
- Add better resize handling for freeform windows.

Why this is HarmonyOS-native:

- HarmonyOS targets phone, tablet, foldable, and 2in1 devices; MDKit's workspace should adapt to those device classes instead of assuming one viewport shape.

Priority:

- High for keyboard shortcuts and resize polish.
- Medium for more complex layout presets.

### 5. Foldable And Multi-Display Adaptation

Relevant APIs:

- `display.isFoldable()`
- `display.getFoldStatus()`
- `display.on('foldStatusChange', ...)`
- `display.on('foldAngleChange', ...)`
- `display.getAllDisplays(...)`

Product ideas:

- Foldable mode:
  - source editor on one region
  - preview or file tree on the other region
- Half-fold mode:
  - editor on the upper area
  - preview/navigation on the lower area, if the device form factor makes sense
- External display behavior:
  - keep editing on device
  - show preview or exported presentation-like preview externally in a later phase

Why this is HarmonyOS-native:

- Fold posture and display topology are platform concepts. This is where a HarmonyOS app can feel materially better than a generic mobile editor.

Priority:

- Medium. Valuable, but should follow core workspace polish because testing needs suitable hardware.

### 6. System Share And Cross-App Entry

Relevant APIs and concepts:

- `Want`
- `startAbility`
- system picker and URI flows
- pasteboard Want records

Product ideas:

- Open `.md`, `.markdown`, and `.txt` from other apps into MDKit.
- Share Markdown text or a file into MDKit as a new tab.
- Share current Markdown, rendered HTML, or generated PDF out to other apps.
- Register better document intent filters if packaging requirements allow it.

Why this is HarmonyOS-native:

- HarmonyOS app collaboration is centered on system intents, URI permissions, and Want-based ability startup.

Priority:

- Medium-high. This could turn MDKit from a standalone editor into a useful system destination for Markdown.

### 7. Local Preferences And Workspace Recovery

Relevant platform areas:

- application context storage
- preferences/data persistence
- file URI metadata

Product ideas:

- Remember:
  - theme
  - zoom
  - explorer width
  - preview collapsed state
  - recent files
  - last opened workspace folder
- Crash/session recovery:
  - restore open tabs
  - recover unsaved content drafts

Current state:

- Theme, workspace zoom, explorer visibility/width, preview collapsed state, editor/preview split weight, and recent files are persisted with the HarmonyOS preferences API.
- App launch restores those workspace preferences before loading the default welcome document.
- Unsaved draft recovery and automatic tab restore are intentionally not implemented yet.

Why this is HarmonyOS-native:

- The app should use platform storage and lifecycle behavior instead of only relying on in-memory state.

Priority:

- Very high. This is probably the next best product-quality step.

## Recommended Next Milestones

### Milestone 1: Release Hardening And Session Persistence

Goal:

- Make the current MVP feel stable across app restarts and accidental exits.

Deliverables:

- Persist theme, zoom, explorer width, preview state.
- Persist recent files list.
- Restore last open tabs where file permissions and URIs allow.
- Add basic unsaved-draft recovery.
- Improve file operation error messages.

Why first:

- It strengthens the app without expanding the feature surface too much.
- It improves every user session.

### Milestone 2: Native Clipboard And Sharing

Goal:

- Make MDKit cooperate better with other HarmonyOS apps.

Deliverables:

- Copy as Markdown.
- Copy as HTML.
- Copy current file path or URI where available.
- Paste URI/image reference into Markdown.
- Explore share-in/share-out via Want-based flows.

Why second:

- Markdown users constantly move content between apps.
- It is a platform-native area with manageable complexity.

### Milestone 3: Keyboard And Large-Screen Workspace Polish

Goal:

- Make MDKit stronger on tablets, 2in1 devices, and physical keyboards.

Deliverables:

- Common keyboard shortcuts.
- Better freeform-window resize behavior.
- Optional layout presets.
- ArkTS-side keyboard-height fallback if needed.

Why third:

- MDKit's editor-like direction benefits heavily from physical keyboard and large-screen use.

### Milestone 4: Export And Print Presets

Goal:

- Build on the successful system print route.

Deliverables:

- Export style presets.
- User-adjustable export font size and margins.
- Export HTML.
- Better PDF regression workflow.

Why fourth:

- PDF export already works. Presets make it feel polished without reopening the core pagination risk.

### Milestone 5: Foldable And Multi-Display Experiments

Goal:

- Explore HarmonyOS-specific hardware advantages once the core workspace is stable.

Deliverables:

- Detect foldable devices and fold posture.
- Add fold-aware layout experiments.
- Evaluate external display preview behavior.

Why fifth:

- High differentiation, but hardware-dependent and harder to test thoroughly.

## Immediate Next Step

Implemented baseline:

1. Add a small preferences/session service on the ArkTS side.
2. Persist theme, zoom, explorer width, preview collapsed state, and recent files.
3. Restore those values on app launch.
4. Keep this separate from file content recovery.

Recommended next implementation task:

1. Add restore-last-tabs for files that can still be opened through their remembered URI.
2. Add a lightweight unsaved-draft recovery layer that never overwrites the source file without explicit user action.
3. Add clearer file operation error feedback for picker, permission, and missing-file failures.

## Guardrails

- Do not add broad permissions unless the feature clearly requires them.
- Prefer system pickers and system flows over custom file access.
- Keep Web editor behavior modular; native integrations should talk through narrow bridge methods.
- Test on actual device whenever the feature depends on system UI, keyboard, print, fold posture, file URI, or cross-app behavior.
- Treat HarmonyOS-native features as product quality multipliers, not as novelty features.
