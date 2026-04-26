# Release Checklist

Use this checklist before pushing or tagging an MVP release.

## Build

- Run JavaScript syntax checks for recently edited workspace files.
- Run Hvigor debug build:

```powershell
& "D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" assembleHap --no-daemon
```

- Confirm the build ends with `BUILD SUCCESSFUL`.
- Review warnings and confirm they are known non-blocking warnings.
- Current project task list does not expose `lint`, `test@entry`, or `ohosTest@entry`; use `hvigorw.bat tasks --no-daemon` to re-check if the build setup changes.
- Known non-blocking warnings are currently ArkTS exception-handling warnings for low-level file/WebView calls and deprecation warnings for `AlertDialog.show` / `getContext`.

## Startup And Workspace

- App launches to the workspace without a blank WebView.
- Workspace loading overlay disappears after the editor is ready.
- Light theme and dark theme both apply correctly.
- Zoom changes keep editor and preview readable.
- Settings panel opens from the activity bar gear icon and closes from its close button.
- Settings changes for theme, workspace zoom, editor font size, and editor line height apply immediately.
- Settings changes persist after app restart.

## File Flow

- Open a Markdown file.
- Save changes to the active file.
- Open multiple files as tabs.
- Switch between tabs without losing content.
- Close an unmodified tab.
- Close a modified tab and confirm the unsaved-change behavior is acceptable.
- If saving a modified tab fails or is canceled from Save As, the tab must remain open.
- Saving shorter content over an existing file must not leave old trailing content.

## File Explorer

- File tree renders the selected folder.
- Folder expand/collapse works.
- File click opens the file.
- Context menu appears on right-click or long press.
- Explorer show/hide toggle works.
- Explorer width dragging works on first drag and does not jump back.

## Editor

- Basic typing works.
- Undo and redo still work.
- Edit menu opens Find / Replace.
- Find highlights matches and shows the current match count.
- Previous / next search navigation moves the active match.
- Replace updates the active match and keeps the document modified state correct.
- Replace All updates all matches and keeps preview content in sync.
- Markdown auto-pairing works for brackets, quotes, and selected text wrapping.
- Auto-pairing behaves correctly in Markdown prose and fenced code blocks.
- Soft keyboard does not hide the active editing line.
- Editing near the bottom keeps several visible lines below the cursor.
- Last line can scroll upward with empty visual space below it.

## Preview

- Preview updates after editing.
- Editor-to-preview scroll sync works.
- Preview-to-editor scroll sync works.
- Preview collapse and restore work.
- Long documents remain scrollable.

## Markdown Rendering

- Headings, paragraphs, lists, links, blockquotes, code blocks, and tables render correctly.
- Syntax highlighting works for common fenced code blocks.
- Inline code and long code lines remain readable.

## LaTeX Math

- Inline math renders correctly.
- Block math renders correctly.
- Malformed formulas show fallback output instead of breaking the whole preview.
- Math rendering works in light and dark themes.

## PDF Export

- Open `docs/pdf-export-regression.md` as the active document.
- Run `File > Export PDF...`.
- System print/save flow opens.
- Page range shows multiple pages for the regression document.
- Exported PDF uses a white page background and dark text.
- Code blocks, tables, links, and formulas are readable.
- Long document output is paginated and not truncated.
- Exiting print preview restores file tree, editor, and preview.

## Documentation

- `docs/PLAN.MD` reflects current roadmap status.
- `docs/HVIGOR_BUILD.md` contains the currently working build command.
- `docs/PDF_EXPORT_PLAN.md` records the accepted PDF export route.
- `docs/pdf-export-regression.md` remains available for manual export checks.
- `docs/HARMONYOS_NATIVE_ROADMAP.md` is a deferred platform roadmap, not the active execution queue.

## Push Readiness

- Review `git status --short`.
- Confirm intentional new files are included.
- Confirm unrelated local files are not accidentally committed.
- Confirm generated build output and local IDE/cache files are not staged.
