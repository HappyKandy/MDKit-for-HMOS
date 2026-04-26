# Image Insertion Plan

## Goal

Add complete Markdown image insertion support to MDKit:

- Pick an image from the system picker.
- Copy it into the current Markdown document's resource folder.
- Insert a portable relative Markdown image reference.
- Show the image in live preview.
- Include the image correctly in PDF export.
- Show image resources in the workspace file tree.

The Markdown file should remain portable. The preferred stored syntax is:

```md
![image](assets/image-20260423-153012.png)
```

Runtime preview/export may resolve that relative path to a WebView-safe URL or a
`data:image/...;base64,...` source, but the saved Markdown should keep the
relative path.

## Product Behavior

### Insert Flow

1. User opens or creates a Markdown file.
2. User triggers `Edit -> Insert Image`.
3. MDKit opens the system image picker.
4. User selects one image in the first version.
5. MDKit creates an `assets/` directory beside the active Markdown file if it
   does not already exist.
6. MDKit copies the selected image into that directory.
7. MDKit inserts Markdown at the current cursor position:

```md
![image](assets/image-20260423-153012.png)
```

8. File tree refreshes and displays the new image file.
9. Preview renders the image.
10. PDF export includes the image.

### File Layout

If the current file is:

```text
notes/day1.md
```

the inserted image should become:

```text
notes/assets/image-20260423-153012.png
```

and the Markdown source should use:

```md
![image](assets/image-20260423-153012.png)
```

### Unsaved Files

Current MDKit `newFile()` creates a real `untitled.md` in the app files
directory, so most new files already have a file path.

If a future flow introduces truly unsaved files with no URI, image insertion
should require saving the Markdown file before choosing an image. Avoid copying
images into an unrelated global cache because that makes the document harder to
move or export.

## Resource Model

### Recommended Model

Images are ordinary workspace files.

Benefits:

- File tree shows document dependencies.
- Markdown remains portable.
- PDF export can resolve resources deterministically.
- Future "export clean Markdown package" can include the Markdown file and its
  `assets/` folder.
- The behavior matches common Markdown editors.

### Avoided Model

Do not store raw system picker URIs in Markdown as the default:

```md
![](datashare://...)
![](file://...)
```

Problems:

- Permission may expire.
- URI may not work after moving the document.
- PDF export may not be able to read it.
- File tree cannot represent the resource clearly.
- Exported Markdown is not self-contained.

## File Tree Changes

The tree should list image files as resources:

- `.png`
- `.jpg`
- `.jpeg`
- `.webp`
- `.gif`
- `.svg`

Opening behavior for first version:

- Markdown/text files: open in editor as today.
- Image files: show in tree, but clicking can be a no-op or show a simple
  message later.

Do not route image files into the Markdown editor.

## Path Resolution

### Stored Markdown Path

Use relative paths from the active Markdown file directory.

For the first version, only generated paths are required:

```md
assets/<generated-name>.<ext>
```

Later versions can support manually typed image paths more fully.

### Preview/PDF Path Problem

The WebView page is loaded from `rawfile/workspace.html`, so a Markdown image
like:

```md
![](assets/a.png)
```

would normally resolve relative to `workspace.html`, not relative to the current
Markdown file. MDKit must add an explicit image resolver.

### Preferred First Implementation

Use a data URI resolver.

1. ArkTS reads image files referenced by the active Markdown document.
2. ArkTS passes a mapping to WebView:

```json
{
  "assets/image.png": "data:image/png;base64,..."
}
```

3. WebView's Markdown renderer rewrites image token `src` values during render:

```html
<img src="data:image/png;base64,...">
```

Advantages:

- Preview does not depend on WebView local file access behavior.
- PDF export sees the same image data.
- Relative Markdown paths stay clean.
- The resolver can later support more path forms.

Tradeoff:

- Large images increase WebView message payload size. First version can accept
  this, and later add size limits or thumbnail compression.

## Implementation Plan

## File Ownership And Multi-File Split

This feature must follow the multi-file principle. Do not implement image
insertion by adding a large block of business logic to `Index.ets`.

`Index.ets` should only coordinate UI state and call services. It may:

- Trigger `insertImageForActiveFile()`.
- Apply returned editor content or dispatch an editor command.
- Refresh file tree.
- Sync resource maps to WebView.

It should not:

- Build image filenames.
- Copy image bytes.
- Parse Markdown image references.
- Convert images to base64.
- Implement MIME detection.
- Rewrite Markdown image paths.

### New ArkTS Files

#### `entry/src/main/ets/models/image-resource-models.ets`

Owns image-related data models.

Suggested classes:

```ts
export class ImageInsertResult {
  markdown: string = '';
  assetPath: string = '';
  relativePath: string = '';
}

export class MarkdownImageResource {
  sourcePath: string = '';
  resolvedPath: string = '';
  dataUri: string = '';
}

export class MarkdownResourceMap {
  baseDir: string = '';
  images: MarkdownImageResource[] = [];
}
```

Responsibilities:

- Define structured return types for image insert and image resolving.
- Keep image-specific models out of `editor-models.ets`, unless a model is truly
  shared by the whole editor.

Do not put file IO or picker logic here.

#### `entry/src/main/ets/services/image-file-service.ets`

Owns low-level image file rules.

Responsibilities:

- Supported image extension detection:
  - `.png`
  - `.jpg`
  - `.jpeg`
  - `.webp`
  - `.gif`
  - `.svg`
- MIME type detection.
- Image extension normalization.
- Collision-safe filename creation.
- Asset directory path creation.
- Relative Markdown path creation.

Suggested functions:

```ts
export function isSupportedImageFile(path: string): boolean
export function getImageMimeType(path: string): string
export function getImageExtension(path: string): string
export function createImageAssetName(sourcePath: string, now: Date): string
export function createUniqueImageAssetPath(assetDir: string, sourcePath: string): string
export function getMarkdownAssetRelativePath(assetName: string): string
```

This file may depend on path helpers and `file-service` existence checks, but it
should not open picker UI.

#### `entry/src/main/ets/services/image-actions-service.ets`

Owns the insert-image workflow.

Responsibilities:

- Open image picker.
- Copy selected image to the active Markdown file's `assets/` directory.
- Return a structured result containing:
  - destination asset path
  - Markdown relative path
  - Markdown text to insert

Suggested functions:

```ts
export async function pickImageUri(): Promise<string>
export async function insertImageAssetForDocument(documentUri: string): Promise<ImageInsertResult>
```

This file may use:

- `@kit.CoreFileKit` picker APIs.
- `file-service` copy/read/write helpers.
- `path-helpers`.
- `image-file-service`.
- `image-resource-models`.

It should not update editor UI or WebView directly.

#### `entry/src/main/ets/services/markdown-resource-service.ets`

Owns Markdown resource discovery and resolution.

Responsibilities:

- Parse Markdown text for image references.
- Resolve relative image paths against the active Markdown file directory.
- Reject unsafe paths such as `../`.
- Read image bytes.
- Convert supported images to data URI.
- Build a resource map for WebView preview and PDF export.

Suggested functions:

```ts
export function extractMarkdownImageSources(markdown: string): string[]
export function resolveMarkdownImagePath(baseDir: string, source: string): string
export function buildMarkdownResourceMap(baseDir: string, markdown: string): MarkdownResourceMap
```

This service should be pure or mostly pure except for reading image bytes.

It should not know about ArkUI state, menus, tabs, or WebView controllers.

#### `entry/src/main/ets/services/image-resource-bridge-service.ets`

Owns WebView bridge calls for image resource maps.

Responsibilities:

- Serialize `MarkdownResourceMap`.
- Escape payload safely for `runJavaScript`.
- Call WebView-side functions such as:

```js
setMarkdownResourceMap(...)
```

Suggested functions:

```ts
export function syncMarkdownResourceMap(
  webController: webview.WebviewController,
  isReady: boolean,
  resourceMap: MarkdownResourceMap
): void
```

This mirrors the current split between `workspace-host-service.ets` and
`workspace-bridge-service.ets`. If the existing bridge services are a better fit,
this can be folded into them, but the image-specific serialization logic should
not go into `Index.ets`.

### New WebView Files

#### `entry/src/main/resources/rawfile/workspace/workspace-resources.js`

Owns resource map state in the WebView.

Responsibilities:

- Store current Markdown resource map.
- Normalize resource keys.
- Resolve Markdown image `src` values.
- Expose:

```js
window.setMarkdownResourceMap = function(payload) {}
window.resolveMarkdownResource = function(src) {}
```

This file should not render Markdown itself. It only provides resolution helpers.

#### Optional: `entry/src/main/resources/rawfile/workspace/workspace-image-renderer.js`

Use only if `workspace-markdown.js` becomes too large.

Responsibilities:

- Own Markdown-it image renderer override.
- Call `window.resolveMarkdownResource(src)`.
- Preserve standard HTML attributes and alt text.

If the override is small, it can live in `workspace-markdown.js`; if it grows,
split it here.

### Existing Files To Modify

#### `entry/src/main/ets/pages/Index.ets`

Allowed changes only:

- Import high-level image workflow functions.
- Add one method like:

```ts
private async insertImageForActiveFile()
```

- Method responsibilities:
  - verify there is an active Markdown file
  - call `insertImageAssetForDocument(activeFile.uri)`
  - tell WebView to insert returned Markdown at cursor
  - refresh tree
  - rebuild/sync resource map

Target size: under 40 lines for the whole image-related addition in `Index.ets`.

Do not implement file copying, filename generation, Markdown parsing, base64, or
resource resolution in `Index.ets`.

#### `entry/src/main/ets/builders/menu-builders.ets`

Allowed changes:

- Add `Insert Image` menu item under `Edit`.
- Add callback parameter such as `onInsertImage`.

No picker or file IO logic belongs here.

#### `entry/src/main/ets/services/file-service.ets`

Allowed changes:

- Add generic binary helpers if missing:

```ts
export function readBinary(path: string): Uint8Array
export function writeBinaryCreate(path: string, data: Uint8Array): void
export function copyFileBinary(sourcePath: string, destPath: string): void
```

- Keep these helpers generic, not image-specific.

#### `entry/src/main/ets/services/explorer-actions-service.ets`

Allowed changes:

- Ensure image files are listed in the tree.
- Keep tree loading generic.

Do not add image insert workflow here.

#### `entry/src/main/ets/helpers/tree-helpers.ets`

Allowed changes:

- Add image icon label/color if needed.

No file IO.

#### `entry/src/main/ets/services/workspace-host-service.ets`

Allowed changes:

- Add a thin host function to sync resource map if not using a dedicated
  `image-resource-bridge-service.ets`.

No parsing or base64 conversion.

#### `entry/src/main/ets/services/workspace-bridge-service.ets`

Allowed changes:

- Add a low-level WebView JavaScript call helper if needed.

No image workflow logic.

#### `entry/src/main/resources/rawfile/workspace.html`

Allowed changes:

- Include `workspace/workspace-resources.js` before `workspace-markdown.js` or
  before any file that calls resource resolution.

#### `entry/src/main/resources/rawfile/workspace/workspace-markdown.js`

Allowed changes:

- Add Markdown-it image renderer override.
- Delegate path resolution to `window.resolveMarkdownResource`.

Do not store global app state here beyond renderer setup.

#### `entry/src/main/resources/rawfile/workspace/workspace-editor.js`

Allowed changes:

- Add an editor command to insert text at cursor if not already present.

Example:

```js
window.insertEditorTextAtCursor = function(text) {}
```

Do not do image picking or resource resolving here.

#### `entry/src/main/resources/rawfile/workspace/workspace-export.js`

Allowed changes:

- Ensure export uses the same Markdown renderer with resolved image sources.
- Avoid separate export-only image logic unless absolutely necessary.

### Files That Should Not Own Image Insertion Logic

Avoid putting image workflow code in:

- `Index.ets`
- `menu-builders.ets`
- `workspace-markdown.js`
- `workspace-export.js`
- `workspace-preview.js`

Those files may call or consume the feature, but should not own the business
rules.

## Data Flow

### Insert Image Flow

```text
Edit menu
  -> Index.insertImageForActiveFile()
    -> image-actions-service.pick/copy/create Markdown snippet
    -> workspace bridge inserts Markdown at cursor
    -> Index refreshes file tree
    -> markdown-resource-service builds resource map
    -> image-resource bridge syncs map to WebView
    -> WebView preview re-renders
```

### Preview Render Flow

```text
ArkTS active file content + active file directory
  -> markdown-resource-service extracts image references
  -> markdown-resource-service reads image files and creates data URIs
  -> image-resource bridge sends map to WebView
  -> workspace-resources.js stores map
  -> markdown-it image renderer asks resolveMarkdownResource(src)
  -> preview displays data URI image
```

### PDF Export Flow

```text
Index.exportCurrentPdf()
  -> ensure latest resource map is synced
  -> beginPdfExport(markdown)
  -> markdown-it renders with same image renderer
  -> PDF contains resolved image data
```

## Implementation Order With Ownership

### Phase 1: Image Resource Files In Tree

Scope:

- Extend file filtering/listing so supported image extensions appear in the tree.
- Keep image files non-editable for now.
- Ensure directory expand/collapse behavior still works.

Likely files:

- `entry/src/main/ets/services/file-service.ets`
- `entry/src/main/ets/helpers/tree-helpers.ets`
- `entry/src/main/resources/rawfile/workspace/workspace-explorer.js`
- Possibly `entry/src/main/ets/pages/Index.ets` for click handling.

Acceptance:

- `assets/a.png` appears in the file tree.
- Clicking Markdown files still opens editor.
- Clicking image files does not corrupt the active Markdown tab.

### Phase 2: Insert Image Command

Scope:

- Add `Edit -> Insert Image`.
- Use system picker to select one image.
- Copy selected image to active Markdown file's sibling `assets/` directory.
- Generate collision-safe filename.
- Insert Markdown at current cursor position.
- Refresh file tree.

Likely files:

- `entry/src/main/ets/services/document-actions-service.ets`
- New `entry/src/main/ets/services/image-actions-service.ets`
- `entry/src/main/ets/services/file-service.ets`
- `entry/src/main/ets/builders/menu-builders.ets`
- `entry/src/main/ets/pages/Index.ets`
- `entry/src/main/resources/rawfile/workspace/workspace-editor.js`
- `entry/src/main/resources/rawfile/workspace/workspace-bridge.js`

Implementation notes:

- Use an image picker or document picker with image suffix filters.
- Preserve source extension.
- Use generated names:

```text
image-YYYYMMDD-HHmmss.png
image-YYYYMMDD-HHmmss-1.png
```

- Insert at the current CodeMirror cursor.
- After insertion, normal editor change handling should mark the file modified.

Acceptance:

- `Edit -> Insert Image` inserts Markdown at cursor.
- Image file is copied to `assets/`.
- File tree refreshes and shows the copied image.
- Existing editor content is not lost.

### Phase 3: Preview Image Resolver

Scope:

- Track active Markdown file directory in ArkTS.
- Resolve Markdown image paths under that directory.
- Read image bytes and build data URI map.
- Send map to WebView.
- Rewrite Markdown image `src` values during render.

Likely files:

- New `entry/src/main/ets/services/markdown-resource-service.ets`
- `entry/src/main/ets/services/workspace-host-service.ets`
- `entry/src/main/ets/services/workspace-bridge-service.ets`
- `entry/src/main/ets/pages/Index.ets`
- `entry/src/main/resources/rawfile/workspace/workspace-markdown.js`
- `entry/src/main/resources/rawfile/workspace/workspace-preview.js`

Implementation notes:

- Resolve only relative paths first.
- Reject paths that escape the document directory with `../` until there is a
  deliberate security model.
- Support MIME types:
  - `.png` -> `image/png`
  - `.jpg`, `.jpeg` -> `image/jpeg`
  - `.webp` -> `image/webp`
  - `.gif` -> `image/gif`
  - `.svg` -> `image/svg+xml`
- Missing images should render as broken images or a styled placeholder later.

Acceptance:

- Inserted local image appears in live preview.
- Editing text around the image does not break preview.
- Missing image does not crash rendering.

### Phase 4: PDF Export Image Support

Scope:

- Reuse the same image resolver for PDF export.
- Ensure `beginPdfExport()` renders with resolved image sources.
- Verify multipage PDF still paginates correctly.

Likely files:

- `entry/src/main/resources/rawfile/workspace/workspace-export.js`
- `entry/src/main/resources/rawfile/workspace/workspace-markdown.js`
- `entry/src/main/ets/services/export-service.ets`

Acceptance:

- Exported PDF includes inserted images.
- PDF margins and code highlighting still work.
- Dark/light app theme does not affect PDF export background.

## Security And Robustness

- Only resolve generated relative asset paths in the first version.
- Avoid arbitrary absolute path reads from Markdown content.
- Prevent path traversal such as:

```md
![](../../private/file.png)
```

- Limit supported image size if WebView payload becomes unstable.
- Use collision-safe output filenames.
- Keep Markdown source relative and portable.

## Future Enhancements

- Multi-image selection.
- Paste image from clipboard.
- Drag image into editor.
- Image preview when clicking image files in the tree.
- Resource cleanup for unused images.
- Rename/move Markdown file with its `assets/` folder.
- Export clean Markdown package containing `.md` and referenced assets.
- User-configurable asset folder name.
- User-configurable image filename template.

## Recommended First Delivery Slice

Deliver one complete vertical slice:

1. Show image files in tree.
2. Add `Edit -> Insert Image`.
3. Copy one selected image to `assets/`.
4. Insert relative Markdown.
5. Resolve the inserted image in preview.
6. Confirm PDF export includes it.

This gives users a complete image workflow without overbuilding image management
before the core path is proven on device.

## Per-Phase File Matrix

### Phase 1 File Matrix: Tree Shows Image Resources

New files:

- None required.

Modified files:

- `entry/src/main/ets/services/file-service.ets`
  - Add or update resource-file filtering so supported image extensions can be
    listed.
  - Keep text editability checks separate from tree visibility checks.
- `entry/src/main/ets/helpers/tree-helpers.ets`
  - Add image icon/color mapping.
- `entry/src/main/ets/pages/Index.ets`
  - Minimal guard in `openFileFromTree()` so image files are not loaded into the
    text editor.

`Index.ets` budget:

- Under 10 changed lines.

### Phase 2 File Matrix: Insert Image Command

New files:

- `entry/src/main/ets/models/image-resource-models.ets`
- `entry/src/main/ets/services/image-file-service.ets`
- `entry/src/main/ets/services/image-actions-service.ets`

Modified files:

- `entry/src/main/ets/services/file-service.ets`
  - Add generic binary copy helper if current file APIs do not already support
    binary image copying.
- `entry/src/main/ets/builders/menu-builders.ets`
  - Add `Insert Image` menu item and callback.
- `entry/src/main/resources/rawfile/workspace/workspace-editor.js`
  - Add text insertion command at cursor.
- `entry/src/main/ets/services/workspace-bridge-service.ets`
  - Add low-level bridge call to invoke the editor insertion command.
- `entry/src/main/ets/services/workspace-host-service.ets`
  - Add thin host wrapper if consistent with existing host-service style.
- `entry/src/main/ets/pages/Index.ets`
  - Add one short `insertImageForActiveFile()` orchestration method.
  - Wire Edit menu callback to this method.

`Index.ets` budget:

- Under 40 added lines.
- No binary file handling.
- No picker implementation.
- No path generation.

### Phase 3 File Matrix: Preview Image Resolver

New files:

- `entry/src/main/ets/services/markdown-resource-service.ets`
- `entry/src/main/ets/services/image-resource-bridge-service.ets`
- `entry/src/main/resources/rawfile/workspace/workspace-resources.js`

Modified files:

- `entry/src/main/resources/rawfile/workspace.html`
  - Include `workspace-resources.js` before Markdown rendering setup.
- `entry/src/main/resources/rawfile/workspace/workspace-markdown.js`
  - Override image renderer and delegate resolution.
- `entry/src/main/ets/services/workspace-host-service.ets`
  - Optional thin wrapper if not using image-specific bridge directly.
- `entry/src/main/ets/pages/Index.ets`
  - Call resource-map rebuild/sync after active file changes and after content
    changes if necessary.

`Index.ets` budget:

- Under 30 added lines.
- No Markdown parsing.
- No base64 conversion.

### Phase 4 File Matrix: PDF Export Uses Image Resolver

New files:

- None expected if Phase 3 is done correctly.

Modified files:

- `entry/src/main/resources/rawfile/workspace/workspace-export.js`
  - Confirm export uses the same Markdown renderer and resource resolver.
- `entry/src/main/ets/pages/Index.ets`
  - Before PDF export, ensure resource map is synced for current content.
- `entry/src/main/ets/services/export-service.ets`
  - Only change if export timing needs an explicit resource-map preparation
    step.

`Index.ets` budget:

- Under 15 added lines.

## Review Checklist Before Implementation

Before coding each phase, verify:

- Does this logic belong in a service instead of `Index.ets`?
- Is this file handling generic enough for `file-service.ets`?
- Is this image-specific enough for `image-file-service.ets`?
- Does WebView code only handle rendering/bridge behavior?
- Does saved Markdown remain relative and portable?
- Does PDF export reuse preview resolution instead of implementing a second
  resolver?

Reject an implementation if:

- `Index.ets` contains picker logic.
- `Index.ets` contains filename generation.
- `Index.ets` contains base64 conversion.
- `workspace-markdown.js` reads or guesses local files.
- PDF export has a separate image path resolution path from preview.
