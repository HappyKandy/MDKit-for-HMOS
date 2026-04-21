# PDF Export Plan

This document defines the technical route and implementation plan for PDF export in MDKit.

## Goal

Add a stable way to export the active Markdown document to PDF without changing the current editor workspace structure.

Target result:

- User can export the active document to PDF
- Exported output is readable and structurally correct
- Markdown preview features are preserved as much as feasible
- LaTeX math rendering is preserved in exported output
- Export logic remains isolated from editor interaction logic

## Current Baseline

The current rendering pipeline is:

1. ArkTS host owns files, tabs, menu actions, and WebView lifecycle
2. Web workspace owns editor, preview, Markdown rendering, theme, layout, tabs, and explorer UI
3. `workspace-markdown.js` creates the `markdown-it` renderer
4. `workspace-math.js` adds KaTeX-backed math rendering
5. `workspace-preview.js` renders preview HTML into the preview pane

Relevant files:

- `entry/src/main/ets/pages/Index.ets`
- `entry/src/main/ets/builders/menu-builders.ets`
- `entry/src/main/ets/services/document-actions-service.ets`
- `entry/src/main/ets/services/workspace-bridge-service.ets`
- `entry/src/main/ets/services/workspace-host-service.ets`
- `entry/src/main/resources/rawfile/workspace.html`
- `entry/src/main/resources/rawfile/workspace/workspace.js`
- `entry/src/main/resources/rawfile/workspace/workspace-markdown.js`
- `entry/src/main/resources/rawfile/workspace/workspace-preview.js`
- `entry/src/main/resources/rawfile/workspace/workspace-math.js`
- `entry/src/main/resources/rawfile/workspace/workspace.css`

PDF export should reuse the existing Web rendering route where possible. ArkTS should not reimplement Markdown parsing, syntax highlighting, or math rendering.

## Product Scope

### In Scope

- Export the current active document
- Add a File menu entry for export
- Save PDF through a user-visible save flow
- Preserve common Markdown blocks:
  - headings
  - paragraphs
  - lists
  - blockquotes
  - code blocks
  - tables
  - links
  - inline and block math
- Add export-only styling for readable page output
- Keep normal editing and preview behavior unchanged

### Out Of Scope For First Version

- Batch export
- Folder export
- Custom page size UI
- Custom margin UI
- Table of contents generation
- Page headers and footers
- Print preview editing
- PDF metadata editing
- Theme preset customization
- Rewriting preview rendering for export only

## Core Principle

PDF export is a dedicated subsystem.

This means:

- do not put export logic into `workspace-editor.js`
- do not mix export-only style rules into unrelated workspace chrome styling
- do not couple export behavior to autopairing, tabs, explorer, or layout logic
- do not duplicate Markdown rendering in ArkTS unless the Web route proves impossible

## Recommended Technical Route

### Preferred Route

Use Web-rendered HTML as the source for PDF export.

Reason:

- The preview pipeline already supports Markdown, syntax highlighting, and KaTeX
- KaTeX produces static HTML/CSS that is suitable for print/PDF output
- Reusing preview rendering avoids two separate Markdown engines drifting apart
- Export-specific CSS can adapt the same semantic HTML for page output

### Phase 1 Finding

The current local HarmonyOS SDK includes an official ArkWeb PDF generation path:

- `webview.WebviewController.createPdf(configuration)`
- `webview.PdfConfiguration`
- `webview.PdfData`
- `PdfData.pdfArrayBuffer()`

SDK source checked:

- `D:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\ets\api\@ohos.web.webview.d.ts`

Relevant SDK behavior:

- `createPdf` renders the current Web page into PDF data
- The promise overload returns `Promise<PdfData>`
- `PdfData.pdfArrayBuffer()` returns the generated PDF bytes as `Uint8Array`
- The API is marked `@since 14`
- The current project target SDK is HarmonyOS `6.0.2(22)`, so this API is available at the declared SDK level

The local file API also supports writing binary content:

- `fileIo.writeSync(fd, buffer)`
- `buffer` may be `ArrayBuffer | string`

SDK source checked:

- `D:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\ets\api\@ohos.file.fs.d.ts`

This route was used as the first technical spike:

1. Render export-ready content in the existing WebView
2. Call `editorController.createPdf(pdfConfiguration)`
3. Get bytes with `pdfData.pdfArrayBuffer()`
4. Write bytes to a `.pdf` file selected by the user

Device validation showed that `createPdf` is not suitable for MDKit long-document export:

- A fixed A4 configuration produced a readable scale but only one page.
- A dynamic-height configuration produced a single long page and truncated content instead of paginating.
- The API behaved like current-page PDF capture, not a browser-style paginated print engine.

The first baseline therefore uses the official print framework path:

1. Render export-ready content in the existing WebView.
2. Call `webController.createWebPrintDocumentAdapter(jobName)`.
3. Call `print.print(jobName, printAdapter, printAttributes, context)`.
4. Let the system print UI handle PDF output and destination selection.

Important implementation constraints discovered during validation:

- The Web workspace normally sets `html, body { height: 100%; overflow: hidden; }`; print export must override this to `height: auto` and `overflow: visible`, otherwise the system sees only one page.
- The export DOM must be visible to print media but should not replace the normal workspace in screen media; otherwise the file tree and editor appear to disappear while print preview is open.
- The exported document should force a light style by default instead of inheriting the app theme.
- Cleanup should run from print task lifecycle callbacks (`succeed`, `fail`, `cancel`, `block`) so the print preview has time to capture the export DOM.

### Route To Validate

The first implementation step must verify the discovered `createPdf` route on device.

Candidate routes and validation result:

1. Rejected for long documents: `WebviewController.createPdf`
2. Accepted for baseline: `@ohos.print` with `createWebPrintDocumentAdapter`
3. Last resort if print behavior regresses: controlled export HTML output

The chosen route must be based on official HarmonyOS capability, not undocumented behavior.

## Proposed Module Boundaries

### ArkTS Side

#### `export-service.ets`

Suggested path:

- `entry/src/main/ets/services/export-service.ets`

Responsibility:

- Own PDF export orchestration on the ArkTS side
- Pick or create the output PDF path
- Coordinate with WebView when export HTML or rendered content is needed
- Report export failures through logs or UI feedback

Should not contain:

- Markdown parsing
- KaTeX rendering
- editor behavior
- tab rendering
- explorer behavior

#### `document-actions-service.ets`

Responsibility after integration:

- May expose a save picker helper for `.pdf`
- Keep existing Markdown open/save behavior unchanged

#### `menu-builders.ets`

Responsibility after integration:

- Add `Export PDF...` to the File menu
- Keep menu rendering simple
- Do not own export implementation details

#### `Index.ets`

Responsibility after integration:

- Wire the menu action to export orchestration
- Pass active document name/content/theme to the export service
- Keep page-level code thin

### Web Workspace Side

#### `workspace-export.js`

Suggested path:

- `entry/src/main/resources/rawfile/workspace/workspace-export.js`

Responsibility:

- Build export-ready HTML from the active Markdown content
- Reuse the existing Markdown renderer
- Apply export-specific wrapper structure
- Expose a narrow API to ArkTS or workspace bootstrap

Should not contain:

- editor input handling
- preview scroll sync
- explorer logic
- tab logic

#### `workspace-export.css`

Suggested path:

- `entry/src/main/resources/rawfile/workspace/workspace-export.css`

Responsibility:

- Define print/PDF page styles
- Define export typography, code block, table, and math layout rules
- Avoid changing normal workspace preview appearance

If a separate CSS file is not practical for the first spike, export styles may start in a clearly marked export-only section, then be split before the milestone is considered complete.

## Export Flow

Recommended first-version flow:

1. User selects `File > Export PDF...`
2. ArkTS verifies there is an active document
3. ArkTS asks the user for a target PDF path
4. ArkTS asks Web workspace for export-ready rendered content, or triggers a WebView PDF/print operation directly
5. Web workspace renders the current Markdown through the existing `markdown-it` + KaTeX pipeline
6. Export-only CSS is applied
7. HarmonyOS PDF generation writes the output file
8. App logs or displays success/failure

## Export Styling Strategy

Export output should prioritize readability over matching the editor chrome.

Baseline style goals:

- White page background
- Dark text
- Reasonable page margins
- Clear heading hierarchy
- Code blocks remain monospaced and wrapped or scroll-free for PDF
- Tables use visible borders and stable cell padding
- Blockquotes remain visually distinct
- Links remain readable
- Display math is centered or block-aligned consistently
- Inline math aligns with text baseline acceptably

Rules:

- Export styles should not depend on the current app theme in the first version
- Export output should be stable in dark app theme and light app theme
- Avoid interactive-only layout rules in exported content

## File Naming Strategy

Default PDF name:

- Use the active document name without Markdown extension
- Append `.pdf`

Examples:

- `welcome.md` -> `welcome.pdf`
- `notes.markdown` -> `notes.pdf`
- untitled or unknown file -> `document.pdf`

## Error Handling Strategy

Export must fail safely.

Recommended behavior:

- If there is no active file, do nothing or show a small user-facing notice
- If the user cancels the save picker, do nothing
- If Web rendering fails, log the failure and avoid writing a broken PDF
- If PDF writing fails, log the failure and keep the editor state unchanged
- Malformed math should follow the existing math fallback behavior and should not cancel the whole export

## Validation Samples

Use representative Markdown samples before considering the first version complete:

Primary manual regression sample:

- `docs/pdf-export-regression.md`

1. Basic document:
   - headings
   - paragraphs
   - lists
   - links

2. Code document:
   - fenced code blocks
   - multiple languages
   - long lines

3. Table document:
   - simple table
   - wide table
   - mixed inline formatting

4. Math document:
   - inline math
   - block math
   - malformed math fallback

5. Long document:
   - multiple pages
   - headings across page breaks
   - code blocks near page breaks

## Acceptance Checklist

The first PDF export milestone is complete only if:

- `File > Export PDF...` exists
- Export works for the active document
- User can choose PDF output through the system print/save flow
- Exported PDF is readable
- Exported PDF uses light page styling by default
- Long documents paginate instead of becoming a single truncated page
- Headings, paragraphs, lists, code blocks, tables, and links render acceptably
- Inline and block math are preserved
- Malformed formulas do not break export
- Normal editing remains unchanged
- Normal preview remains unchanged
- Exiting print preview leaves the file tree, editor, and preview usable
- Export logic is isolated in dedicated modules/services

## Risks

### Risk 1: HarmonyOS PDF API Path

The biggest unknown is the official API path for generating a PDF from WebView-rendered content.

Mitigation:

- Start with a technical spike
- Use official HarmonyOS/ArkWeb documentation
- Avoid committing to a UI-heavy implementation before the PDF generation route is proven

### Risk 2: Export CSS Bleeding Into Preview

Export styling could accidentally alter the normal preview.

Mitigation:

- Use a dedicated export wrapper
- Prefer a separate export CSS file
- Keep selectors scoped to export output

### Risk 3: Math Rendering Assets

KaTeX output depends on CSS and font assets.

Mitigation:

- Verify formulas in exported PDF, not only in Web preview
- Confirm KaTeX fonts are available to the export route

### Risk 4: Page Break Quality

PDF output may split code blocks, tables, or formulas awkwardly.

Mitigation:

- Add conservative page-break CSS
- Test long documents early
- Accept basic readability before optimizing advanced pagination

### Risk 5: Large Documents

Very large Markdown files may be slow to render or export.

Mitigation:

- Start with synchronous simple export only if acceptable
- Add progress or async handling later if needed
- Keep first version focused on correctness and stability

## Implementation Phases

### Phase 1: Technical Spike

Goal:

- Prove the official HarmonyOS route for creating a PDF from current rendered content.

Tasks:

- Research official HarmonyOS WebView/PDF/print APIs
- Identify required permissions or file picker behavior
- Build the smallest possible export test path
- Decide whether export is WebView-driven or ArkTS-driven

Output:

- Confirmed implementation route
- Notes added to this plan if the route changes

### Phase 2: Export Module Skeleton

Goal:

- Add clean module boundaries before feature logic grows.

Tasks:

- Add ArkTS export service
- Add Web export module if needed by the chosen route
- Add export CSS if needed by the chosen route
- Add narrow bridge calls if needed

Output:

- Export feature has a dedicated home

### Phase 3: User Flow

Goal:

- User can trigger export from the File menu.

Tasks:

- Add `Export PDF...` menu item
- Add default PDF filename helper
- Add save picker flow
- Connect active document export action

Output:

- The export action is reachable from the app UI

### Phase 4: Rendering And Styling

Goal:

- PDF output is readable and preserves core Markdown content.

Tasks:

- Render export HTML through existing Markdown pipeline
- Apply export-only styles
- Verify code block, table, blockquote, link, and math output
- Adjust page-break behavior conservatively

Output:

- Exported PDF is useful for common documents

### Phase 5: Regression Check

Goal:

- Confirm PDF export does not damage existing MVP workflows.

Tasks:

- Verify editor input still works
- Verify preview still renders normally
- Verify LaTeX preview still works
- Verify autopairing behavior still works
- Verify open/save tabs still work

Output:

- Export baseline is stable enough for the roadmap milestone

## Non-Goals

Do not include these in the first PDF export milestone:

- Full print settings UI
- Custom export themes
- Page header/footer configuration
- PDF outline/bookmarks
- Watermarks
- Password protection
- Batch conversion
- Cloud export
- A new Markdown renderer

## Definition Of Done

PDF export baseline is done when the active document can be exported to a readable PDF through the File menu, math is preserved, normal editor/preview behavior remains stable, and export code lives in dedicated modules rather than being mixed into editor or preview interaction logic.

## Baseline Status

Current status after device validation:

- `File > Export PDF...` is wired to the active document.
- Export uses the HarmonyOS system print flow with `createWebPrintDocumentAdapter`.
- A4 portrait output paginates long Markdown documents correctly.
- Export output uses light styling by default, independent of app theme.
- Markdown, code blocks, tables, and KaTeX formulas have been verified manually on device.
- Exiting print preview restores the normal workspace instead of leaving the export DOM on screen.

Known remaining limitations:

- PDF export currently depends on the system print/save UI rather than an app-owned direct file writer.
- Page headers, footers, custom margins, custom page sizes, and PDF metadata are intentionally out of scope for the baseline.
- Page-break quality is conservative; very tall tables, formulas, or code blocks may still split where the platform print engine chooses.
