# LaTeX Rendering Plan

This document defines the technical route and implementation plan for LaTeX math rendering in MDKit.

## Goal

Add stable LaTeX math rendering to the current Markdown preview pipeline without changing the existing product structure.

Target result:

- Inline math renders in preview
- Block math renders in preview
- Existing Markdown rendering behavior remains stable
- The implementation follows the repository rule of multi-file modular development

## Current Baseline

The current preview pipeline is:

1. ArkTS host syncs editor content into the Web workspace
2. `workspace.js` initializes the workspace runtime
3. `workspace-markdown.js` creates the `markdown-it` instance
4. `workspace-preview.js` calls `md.render(text)` and writes HTML into the preview DOM

Relevant current files:

- [workspace.html](D:/Users/ASUS/MDKit/entry/src/main/resources/rawfile/workspace.html:1)
- [workspace.js](D:/Users/ASUS/MDKit/entry/src/main/resources/rawfile/workspace/workspace.js:1)
- [workspace-markdown.js](D:/Users/ASUS/MDKit/entry/src/main/resources/rawfile/workspace/workspace-markdown.js:1)
- [workspace-preview.js](D:/Users/ASUS/MDKit/entry/src/main/resources/rawfile/workspace/workspace-preview.js:1)
- [workspace.css](D:/Users/ASUS/MDKit/entry/src/main/resources/rawfile/workspace/workspace.css:1)

This means LaTeX rendering should be integrated in the Web preview layer, not in ArkTS business logic.

## Recommended Technical Route

### Rendering Engine Choice

Recommended route:

- Use `markdown-it` math plugin for Markdown parsing
- Use `KaTeX` for formula rendering

Reason:

- The project already uses `markdown-it`, so math support should extend the current parser instead of replacing it
- `KaTeX` is a strong fit for preview rendering because it is fast, browser-friendly, and produces static HTML and CSS output
- Static HTML output is also a good foundation for the later PDF export phase

Not recommended for this phase:

- Replacing `markdown-it`
- Adding a full editor-side math parser
- Building custom formula rendering from scratch
- Mixing PDF export concerns into the initial math integration

## Functional Scope

### In Scope

- Inline math syntax support
- Block math syntax support
- Preview rendering only
- Light and dark theme compatibility
- Basic malformed-formula fallback behavior
- No regression to existing Markdown preview behavior

### Out Of Scope

- Editor-side formula syntax assist
- Formula autocomplete
- Formula toolbar
- PDF export implementation
- User-configurable math engine switching
- Math-aware WYSIWYG editing

## Syntax Strategy

Recommended supported syntax:

- Inline math: `$...$`
- Block math: `$$...$$`

Compatibility rule:

- Keep the supported syntax narrow in the first iteration
- Do not try to support every possible Markdown math dialect in Milestone A
- If edge-case escaping behavior becomes complex, prefer clearly documented behavior over broad ambiguous parsing

## Dependency Strategy

Recommended dependency structure:

- Add browser-side `KaTeX` assets under `entry/src/main/resources/rawfile/vendor/`
- Add one dedicated math integration module under `entry/src/main/resources/rawfile/workspace/`

Recommended file additions:

- `entry/src/main/resources/rawfile/vendor/katex/katex.min.js`
- `entry/src/main/resources/rawfile/vendor/katex/katex.min.css`
- `entry/src/main/resources/rawfile/workspace/workspace-math.js`

Optional later split if the feature grows:

- `entry/src/main/resources/rawfile/workspace/features/math/workspace-math.js`
- `entry/src/main/resources/rawfile/workspace/features/math/workspace-math.css`

Rule:

- Vendor assets stay under `vendor/`
- Math integration logic stays in its own workspace module
- Math styling must not be buried inside unrelated preview logic

## Integration Architecture

### Preferred Integration Point

Primary integration point:

- `workspace-markdown.js`

Reason:

- It already owns Markdown parser creation
- Math parsing should be attached where `markdown-it` is configured
- This keeps the math feature attached to the rendering pipeline instead of scattering it across preview code

### Supporting Integration Points

- `workspace.html`: load `KaTeX` assets and the math module
- `workspace.css`: base preview-level math style alignment only if needed
- `workspace-preview.js`: only minimal changes if post-render layout recalculation is needed
- `workspace.js`: only bootstrap-level wiring if the math module exposes setup helpers

## Proposed Module Responsibilities

### `workspace-math.js`

Responsibility:

- Register math parsing behavior for the existing `markdown-it` instance
- Convert math tokens into rendered `KaTeX` HTML
- Handle malformed formulas safely

Should contain:

- Plugin setup
- Inline math renderer
- Block math renderer
- Safe fallback handling

Should not contain:

- General preview scroll logic
- Theme toggling logic
- Export logic
- Non-math Markdown rules

### `workspace-markdown.js`

Responsibility after integration:

- Create the base `markdown-it` instance
- Register syntax highlighting behavior
- Register source-line mapping behavior
- Call into the math integration module

### `workspace-preview.js`

Responsibility after integration:

- Continue rendering preview HTML
- Rebuild scroll map after formula blocks affect layout

Note:

- LaTeX rendering may change element height significantly, so scroll-map validation must be included in testing

## Rendering Flow

Recommended flow:

1. User edits Markdown
2. ArkTS syncs text into Web workspace
3. `workspace-preview.js` calls `md.render(text)`
4. `markdown-it` parses math syntax through the dedicated math plugin layer
5. `workspace-math.js` renders formulas through `KaTeX`
6. Final HTML is inserted into preview DOM
7. Preview scroll map rebuilds based on the rendered layout

## Error Handling Strategy

Malformed math must not break preview rendering.

Recommended behavior:

- Catch render errors per formula block or inline formula
- Render a safe fallback node when formula rendering fails
- Keep the rest of the document rendering intact
- Optionally add a subtle error class for malformed formulas

Not recommended:

- Throwing a fatal render exception for the whole document
- Silently removing malformed formulas with no visible fallback

## Theme Strategy

Math output must work in both existing built-in themes.

Plan:

- Use `KaTeX` base CSS as the default math presentation layer
- Add only the minimum MDKit-specific overrides required for dark/light readability
- Keep math theme overrides separate from generic preview typography rules if possible

Things to verify:

- Formula text color in dark mode
- Display math spacing in both themes
- Inline formula baseline alignment
- Code blocks and math blocks remain visually distinct

## Scroll Synchronization Risk

Math rendering introduces a layout risk:

- Display formulas may be much taller than normal text
- Scroll interpolation relies on `data-source-line` anchors and rendered block heights

Plan:

- Preserve source-line mapping behavior in Markdown block output
- Test documents with many display formulas
- Verify editor-to-preview sync and preview-to-editor sync after math integration

If needed:

- Add specific block-level markers to display math containers
- Ensure math blocks are treated as valid block elements in scroll-map calculations

## Detailed Development Plan

### Step 1: Dependency Preparation

Tasks:

- Add `KaTeX` runtime JS asset
- Add `KaTeX` CSS asset
- Load assets from `workspace.html`

Output:

- Browser runtime can access `KaTeX`

### Step 2: Math Module Creation

Tasks:

- Create `workspace-math.js`
- Implement a function that extends an existing `markdown-it` instance
- Add inline math rule
- Add block math rule
- Add `KaTeX` render calls
- Add fallback handling for malformed input

Output:

- A dedicated math integration module exists with a clear interface

### Step 3: Markdown Pipeline Integration

Tasks:

- Wire the math module into `workspace-markdown.js`
- Keep existing highlight and source-line behaviors intact
- Verify that non-math Markdown output does not change

Output:

- The existing preview pipeline renders formulas without changing the overall architecture

### Step 4: Styling

Tasks:

- Add any required CSS imports
- Add minimal MDKit-specific math style adjustments
- Validate light and dark appearance

Output:

- Math content is readable and visually aligned with the current preview

### Step 5: Behavior Verification

Tasks:

- Test simple inline formulas
- Test simple block formulas
- Test mixed Markdown documents
- Test malformed formulas
- Test long documents with many math blocks
- Test scroll synchronization

Output:

- The feature is functionally stable in the current MVP workspace

## Acceptance Checklist

The feature is complete only if all items below are true:

- Inline math renders correctly
- Block math renders correctly
- Existing Markdown rendering still works
- Highlighted code blocks still work
- Preview scroll synchronization still behaves acceptably
- Light theme math is readable
- Dark theme math is readable
- Malformed formulas do not break the full preview
- The integration remains modular and does not overload one file

## Suggested File Plan

Minimum expected touched files:

- `entry/src/main/resources/rawfile/workspace.html`
- `entry/src/main/resources/rawfile/workspace/workspace-markdown.js`
- `entry/src/main/resources/rawfile/workspace/workspace-preview.js`
- `entry/src/main/resources/rawfile/workspace/workspace.css`

Minimum expected new files:

- `entry/src/main/resources/rawfile/workspace/workspace-math.js`
- `entry/src/main/resources/rawfile/vendor/katex/...`

Preferred change policy:

- Keep `workspace.js` changes minimal
- Keep math logic out of `workspace-preview.js` except where layout recalculation truly requires it
- Do not add ArkTS-side feature logic unless later UI controls require it

## Risks

### Risk 1: Parsing Ambiguity

- Dollar-sign syntax can conflict with normal text content

Mitigation:

- Keep syntax rules explicit
- Start with a conservative parser behavior
- Test documents with currency-like text

### Risk 2: Scroll Sync Regression

- Tall rendered formulas may affect preview anchor mapping

Mitigation:

- Test editor-preview sync carefully
- Preserve block source-line anchors
- Adjust block-element handling only if necessary

### Risk 3: Theme Readability Issues

- KaTeX default styles may not fully match dark mode expectations

Mitigation:

- Add small targeted overrides instead of broad CSS rewrites

### Risk 4: Future Export Compatibility

- A fragile integration could make PDF export harder later

Mitigation:

- Use static rendered HTML output
- Avoid runtime-only visual tricks that are hard to export

## Definition Of Done

This sub-plan is considered implemented when:

- Math formulas render correctly in preview
- Existing Markdown preview behavior remains stable
- The implementation follows the repository modularity rules
- The result is ready to serve as the rendering baseline for the later PDF export milestone
