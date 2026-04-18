import { webview } from '@kit.ArkWeb';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { picker, fileIo as fs } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';

const DOMAIN = 0x0000;
const TAG = 'MDKit';

const WELCOME_CONTENT = `# Welcome to MDKit

A Markdown editor for HarmonyOS.

## Features

- **Live Preview** — see rendered output as you type
- **Multiple Files** — open and edit several files at once
- **File Tree** — browse your project directory
- **Themes** — switch between light and dark mode

## Markdown Examples

### Text Formatting

**Bold**, *italic*, ~~strikethrough~~, \`inline code\`

### Lists

1. First item
2. Second item
3. Third item

- Unordered item
- Another item

### Code Block

\`\`\`javascript
function greet(name) {
  return \`Hello, \${name}!\`;
}
console.log(greet('MDKit'));
\`\`\`

### Blockquote

> The best way to predict the future is to create it.

### Table

| Feature | Status |
|---------|--------|
| Editor  | Done   |
| Preview | Done   |
| Export  | TBD    |

---

*Start editing to see the live preview on the right!*
`;

class OpenFile {
  name: string = '';
  uri: string = '';
  content: string = '';
  isModified: boolean = false;
}

class TreeNode {
  name: string = '';
  uri: string = '';
  isDir: boolean = false;
  depth: number = 0;
  expanded: boolean = false;
}

class MenuPosition {
  x: number = 0;
  y: number = 0;
}

class MenuShadow {
  radius: number = 0;
  color: string = '';
  offsetX: number = 0;
  offsetY: number = 0;
}

class ColorScheme {
  titleBar: string = '';
  activityBar: string = '';
  sidebar: string = '';
  editor: string = '';
  tabActive: string = '';
  tabInactive: string = '';
  statusBar: string = '';
  divider: string = '';
  accent: string = '';
  foreground: string = '';
  secondary: string = '';
  hover: string = '';
  selected: string = '';
  text: string = '';
  titleText: string = '';
  menuHover: string = '';
  menuBg: string = '';
  menuBorder: string = '';
}

@Entry
@Component
struct Index {
  // Theme
  @State currentTheme: string = 'light';

  // Multi-file
  @State openFiles: OpenFile[] = [];
  @State activeTabIndex: number = -1;
  @State currentContent: string = '';

  // Layout
  @State treeVisible: boolean = false;
  @State treeWidth: number = 200;
  @State previewCollapsed: boolean = false;
  @State editorWeight: number = 50;

  // File tree
  @State treeNodes: TreeNode[] = [];
  @State folderName: string = '';

  // Activity bar
  @State activeActivity: string = 'explorer';

  // Menu
  @State openMenu: string = '';
  @State hoveredItem: string = '';
  @State menuOffsetX: number = 0;
  private fileMenuX: number = 0;
  private editMenuX: number = 0;
  private viewMenuX: number = 0;
  private helpMenuX: number = 0;

  // Tree context menu
  @State ctxMenuVisible: boolean = false;
  @State ctxMenuX: number = 60;
  @State ctxMenuY: number = 80;
  @State ctxMenuIndex: number = -1;

  // Clipboard for copy/paste
  private clipboardPath: string = '';
  private clipboardName: string = '';
  private clipboardIsDir: boolean = false;

  // Private
  private webController: webview.WebviewController = new webview.WebviewController();
  private textAreaController: TextAreaController = new TextAreaController();
  private isWebReady: boolean = false;
  private containerWidth: number = 0;
  private dragStartWeight: number = 50;
  private dragStartTreeW: number = 200;
  private filesDir: string = '';

  // Scroll sync (VS Code algorithm: timestamp-based locks)
  private editorScroller: Scroller = new Scroller();
  private editorScrollDelay: number = 0; // ignore editor events until this time
  private lastEditorSyncTs: number = 0;  // throttle: min interval between editor→preview syncs
  @State editorContentHeight: number = 500; // dynamic height for Scroll wrapper
  @State editorViewHeight: number = 500; // actual viewport height of editor area

  // VS Code color system
  private readonly COLORS_DARK: ColorScheme = new ColorScheme();
  private readonly COLORS_LIGHT: ColorScheme = new ColorScheme();

  aboutToAppear() {
    // Initialize dark colors
    this.COLORS_DARK.titleBar = '#323233';
    this.COLORS_DARK.activityBar = '#333333';
    this.COLORS_DARK.sidebar = '#252526';
    this.COLORS_DARK.editor = '#1e1e1e';
    this.COLORS_DARK.tabActive = '#1e1e1e';
    this.COLORS_DARK.tabInactive = '#2D2D2D';
    this.COLORS_DARK.statusBar = '#007acc';
    this.COLORS_DARK.divider = '#3c3c3c';
    this.COLORS_DARK.accent = '#007acc';
    this.COLORS_DARK.foreground = '#CCCCCC';
    this.COLORS_DARK.secondary = '#858585';
    this.COLORS_DARK.hover = '#2A2D2E';
    this.COLORS_DARK.selected = '#37373D';
    this.COLORS_DARK.text = '#CCCCCC';
    this.COLORS_DARK.titleText = '#CCCCCC';
    this.COLORS_DARK.menuHover = '#505050';
    this.COLORS_DARK.menuBg = '#252526';
    this.COLORS_DARK.menuBorder = '#3c3c3c';

    // Initialize light colors
    this.COLORS_LIGHT.titleBar = '#dddddd';
    this.COLORS_LIGHT.activityBar = '#e0e0e0';
    this.COLORS_LIGHT.sidebar = '#f3f3f3';
    this.COLORS_LIGHT.editor = '#ffffff';
    this.COLORS_LIGHT.tabActive = '#ffffff';
    this.COLORS_LIGHT.tabInactive = '#ECECEC';
    this.COLORS_LIGHT.statusBar = '#007acc';
    this.COLORS_LIGHT.divider = '#d4d4d4';
    this.COLORS_LIGHT.accent = '#007acc';
    this.COLORS_LIGHT.foreground = '#333333';
    this.COLORS_LIGHT.secondary = '#6e6e6e';
    this.COLORS_LIGHT.hover = '#E8E8E8';
    this.COLORS_LIGHT.selected = '#CCCCCC';
    this.COLORS_LIGHT.text = '#333333';
    this.COLORS_LIGHT.titleText = '#333333';
    this.COLORS_LIGHT.menuHover = '#C4C4C4';
    this.COLORS_LIGHT.menuBg = '#ffffff';
    this.COLORS_LIGHT.menuBorder = '#d4d4d4';

    this.activeActivity = 'explorer';
    this.initWelcomeFile();
  }

  private c(): ColorScheme {
    return this.currentTheme === 'dark' ? this.COLORS_DARK : this.COLORS_LIGHT;
  }

  private getMenuPosition(): MenuPosition {
    const pos = new MenuPosition();
    pos.x = this.menuOffsetX;
    pos.y = 32;
    return pos;
  }

  private getMenuShadow(): MenuShadow {
    const s = new MenuShadow();
    s.radius = 12;
    s.color = '#20000000';
    s.offsetX = 0;
    s.offsetY = 4;
    return s;
  }

  // ---------- lifecycle ----------

  private initWelcomeFile() {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      this.filesDir = context.filesDir;
      const welcomePath = this.filesDir + '/welcome.md';

      // Always ensure welcome.md exists
      if (!fs.accessSync(welcomePath)) {
        const file = fs.openSync(welcomePath, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY);
        fs.writeSync(file.fd, WELCOME_CONTENT);
        fs.closeSync(file);
      }

      // Open welcome.md
      const content = this.readContentSync(welcomePath);
      const f = new OpenFile();
      f.name = 'welcome.md';
      f.uri = welcomePath;
      f.content = content;
      f.isModified = false;
      this.openFiles = [f];
      this.activeTabIndex = 0;
      this.currentContent = content;

      // Also set up file tree for the app files directory
      this.folderName = 'MDKit Files';
      this.loadTreeDirSync(this.filesDir, 0);
      this.treeVisible = true;
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Init welcome failed: %{public}s', JSON.stringify(err));
      this.currentContent = WELCOME_CONTENT;
    }
  }

  private readContentSync(path: string): string {
    const file = fs.openSync(path, fs.OpenMode.READ_ONLY);
    const stat = fs.statSync(path);
    const buf = new ArrayBuffer(stat.size);
    fs.readSync(file.fd, buf);
    fs.closeSync(file);
    const textDecoder = util.TextDecoder.create('utf-8');
    return textDecoder.decodeToString(new Uint8Array(buf));
  }

  // ---------- helpers ----------

  private offsetToLine(offset: number): number {
    const text = this.currentContent;
    let line = 1;
    for (let i = 0; i < offset && i < text.length; i++) {
      if (text[i] === '\n') {
        line++;
      }
    }
    return line;
  }

  private lineToOffset(line: number): number {
    const text = this.currentContent;
    let currentLine = 1;
    for (let i = 0; i < text.length; i++) {
      if (currentLine >= line) {
        return i;
      }
      if (text[i] === '\n') {
        currentLine++;
      }
    }
    return text.length;
  }

  private updateEditorContentHeight() {
    const lines = this.currentContent.split('\n').length;
    const lineHeight = 22; // must match TextArea .lineHeight(22) and line number .height(22)
    const padding = 24; // top + bottom
    this.editorContentHeight = Math.max(lines * lineHeight + padding, this.editorViewHeight);
  }

  private getLineNumbers(): number[] {
    const count = this.currentContent.split('\n').length;
    const nums: number[] = [];
    for (let i = 1; i <= count; i++) {
      nums.push(i);
    }
    return nums;
  }

  private escapeJs(str: string): string {
    return str
      .replace(/\\/g, '\\\\')
      .replace(/`/g, '\\`')
      .replace(/\$/g, '\\$')
      .replace(/\r/g, '');
  }

  private getFileName(uri: string): string {
    const i = uri.lastIndexOf('/');
    return i >= 0 ? uri.substring(i + 1) : uri;
  }

  private dirFromUri(uri: string): string {
    const i = uri.lastIndexOf('/');
    return i > 0 ? uri.substring(0, i) : uri;
  }

  private getFileBadge(name: string): string {
    if (name.endsWith('.md') || name.endsWith('.markdown')) return 'M';
    if (name.endsWith('.txt')) return 'T';
    return '#';
  }

  private getFileBadgeColor(name: string): string {
    if (name.endsWith('.md') || name.endsWith('.markdown')) return '#519ABA';
    if (name.endsWith('.txt')) return '#7A8389';
    return '#888888';
  }

  // ---------- preview ----------

  private updatePreview() {
    if (!this.isWebReady) {
      return;
    }
    const escaped = this.escapeJs(this.currentContent);
    try {
      this.webController.runJavaScript(`renderMarkdown(\`${escaped}\`)`);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'runJS failed: %{public}s', JSON.stringify(err));
    }
  }

  private switchTheme(theme: string) {
    this.currentTheme = theme;
    if (!this.isWebReady) {
      return;
    }
    try {
      this.webController.runJavaScript(`setTheme('${theme}')`);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'setTheme failed: %{public}s', JSON.stringify(err));
    }
  }

  // ---------- scroll sync ----------

  // Editor → Preview: cursor/selection changed, sync preview
  private syncPreviewFromEditor(line: number) {
    if (!this.isWebReady) {
      return;
    }
    // Throttle: don't sync more than once per 80ms
    const now = Date.now();
    if (now - this.lastEditorSyncTs < 80) {
      return;
    }
    this.lastEditorSyncTs = now;
    try {
      this.webController.runJavaScript(`scrollToLine(${line})`);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'syncPreview failed: %{public}s', JSON.stringify(err));
    }
  }

  // Preview → Editor: preview scrolled, scroll editor to corresponding line
  private onPreviewScrollEvent(line: number) {
    this.editorScrollDelay = Date.now() + 500; // LOCK editor events
    // Golden ratio positioning: place line at 37.2% from top (matching MPE)
    const scrollTarget = Math.max(0, 12 + (line - 1) * 22 - this.editorViewHeight * 0.372);
    try {
      this.editorScroller.scrollTo({ xOffset: 0, yOffset: scrollTarget });
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'editorScroller.scrollTo failed: %{public}s', JSON.stringify(err));
    }
  }

  // ---------- file I/O ----------

  private async readContent(uri: string): Promise<string> {
    const file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
    const stat = fs.statSync(uri);
    const buf = new ArrayBuffer(stat.size);
    fs.readSync(file.fd, buf);
    fs.closeSync(file);
    const textDecoder = util.TextDecoder.create('utf-8');
    return textDecoder.decodeToString(new Uint8Array(buf));
  }

  private async openFilePicker() {
    try {
      const docPicker = new picker.DocumentViewPicker();
      const uris = await docPicker.select({
        maxSelectNumber: 50,
        fileSuffixFilters: ['.md', '.markdown', '.txt']
      });
      if (!uris || uris.length === 0) {
        return;
      }
      for (const uri of uris) {
        const existIdx = this.openFiles.findIndex(f => f.uri === uri);
        if (existIdx >= 0) {
          this.switchTab(existIdx);
          continue;
        }
        const f = new OpenFile();
        f.name = this.getFileName(uri);
        f.uri = uri;
        f.content = await this.readContent(uri);
        this.openFiles.push(f);
      }
      this.openFiles = [...this.openFiles];
      this.switchTab(this.openFiles.length - 1);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Open file failed: %{public}s', JSON.stringify(err));
    }
  }

  private async openFolder() {
    try {
      const docPicker = new picker.DocumentViewPicker();
      const uris = await docPicker.select({
        maxSelectNumber: 1,
        fileSuffixFilters: ['.md', '.markdown', '.txt']
      });
      if (!uris || uris.length === 0) {
        return;
      }
      const fileUri = uris[0];
      const dirUri = this.dirFromUri(fileUri);
      this.folderName = this.getFileName(dirUri) || 'Root';
      this.treeNodes = [];
      await this.loadTreeDir(dirUri, 0);
      this.activeActivity = 'explorer';
      this.treeVisible = true;

      // Also open the selected file
      const existIdx = this.openFiles.findIndex(f => f.uri === fileUri);
      if (existIdx >= 0) {
        this.switchTab(existIdx);
      } else {
        const f = new OpenFile();
        f.name = this.getFileName(fileUri);
        f.uri = fileUri;
        f.content = await this.readContent(fileUri);
        this.openFiles.push(f);
        this.openFiles = [...this.openFiles];
        this.switchTab(this.openFiles.length - 1);
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Open folder failed: %{public}s', JSON.stringify(err));
    }
  }

  private loadTreeDirSync(dirPath: string, depth: number) {
    try {
      const names: string[] = fs.listFileSync(dirPath);
      const items: TreeNode[] = [];
      for (const name of names) {
        const node = new TreeNode();
        node.name = name;
        node.uri = dirPath + '/' + name;
        node.depth = depth;
        try {
          const s = fs.statSync(node.uri);
          node.isDir = s.isDirectory();
        } catch {
          node.isDir = !name.includes('.');
        }
        if (!node.isDir && !name.endsWith('.md') && !name.endsWith('.txt') && !name.endsWith('.markdown')) {
          continue;
        }
        items.push(node);
      }
      items.sort((a, b) => {
        if (a.isDir !== b.isDir) {
          return a.isDir ? -1 : 1;
        }
        return a.name.localeCompare(b.name);
      });
      this.treeNodes = [...this.treeNodes, ...items];
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'listFile failed: %{public}s', JSON.stringify(err));
    }
  }

  private async loadTreeDir(dirUri: string, depth: number) {
    try {
      const names: string[] = await fs.listFile(dirUri);
      const items: TreeNode[] = [];
      for (const name of names) {
        const node = new TreeNode();
        node.name = name;
        node.uri = dirUri + '/' + name;
        node.depth = depth;
        try {
          const s = fs.statSync(node.uri);
          node.isDir = s.isDirectory();
        } catch {
          node.isDir = !name.includes('.');
        }
        if (!node.isDir && !name.endsWith('.md') && !name.endsWith('.txt') && !name.endsWith('.markdown')) {
          continue;
        }
        items.push(node);
      }
      items.sort((a, b) => {
        if (a.isDir !== b.isDir) {
          return a.isDir ? -1 : 1;
        }
        return a.name.localeCompare(b.name);
      });
      this.treeNodes = [...this.treeNodes, ...items];
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'listFile failed: %{public}s', JSON.stringify(err));
    }
  }

  private async toggleTreeDir(index: number) {
    const node = this.treeNodes[index];
    if (!node.isDir) {
      return;
    }
    if (node.expanded) {
      node.expanded = false;
      let count = 0;
      for (let i = index + 1; i < this.treeNodes.length && this.treeNodes[i].depth > node.depth; i++) {
        count++;
      }
      this.treeNodes.splice(index + 1, count);
      this.treeNodes = [...this.treeNodes];
    } else {
      node.expanded = true;
      const after = this.treeNodes.splice(index + 1);
      this.treeNodes = [...this.treeNodes];
      await this.loadTreeDir(node.uri, node.depth + 1);
      this.treeNodes = [...this.treeNodes, ...after];
    }
  }

  private async openFileFromTree(index: number) {
    const node = this.treeNodes[index];
    if (node.isDir) {
      this.toggleTreeDir(index);
      return;
    }
    const existIdx = this.openFiles.findIndex(f => f.uri === node.uri);
    if (existIdx >= 0) {
      this.switchTab(existIdx);
      return;
    }
    try {
      const content = await this.readContent(node.uri);
      const f = new OpenFile();
      f.name = node.name;
      f.uri = node.uri;
      f.content = content;
      this.openFiles.push(f);
      this.openFiles = [...this.openFiles];
      this.switchTab(this.openFiles.length - 1);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Open from tree failed: %{public}s', JSON.stringify(err));
    }
  }

  // ---------- tab management ----------

  private switchTab(index: number) {
    if (index < 0 || index >= this.openFiles.length) {
      return;
    }
    if (this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length) {
      this.openFiles[this.activeTabIndex].content = this.currentContent;
    }
    this.activeTabIndex = index;
    this.currentContent = this.openFiles[index].content;
    this.updateEditorContentHeight();
    this.updatePreview();
  }

  private requestCloseTab(index: number) {
    if (index < 0 || index >= this.openFiles.length) {
      return;
    }
    if (this.openFiles[index].isModified) {
      AlertDialog.show({
        title: 'Save Changes?',
        message: `"${this.openFiles[index].name}" has unsaved changes.`,
        alignment: DialogAlignment.Center,
        buttons: [
          {
            value: "Don't Save",
            action: (): void => this.closeTab(index)
          },
          {
            value: 'Cancel',
            action: (): void => {}
          },
          {
            value: 'Save',
            action: (): void => {
              this.saveFileAt(index).then((): void => this.closeTab(index));
            }
          }
        ]
      });
    } else {
      this.closeTab(index);
    }
  }

  private closeTab(index: number) {
    if (index < 0 || index >= this.openFiles.length) {
      return;
    }
    if (this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length) {
      this.openFiles[this.activeTabIndex].content = this.currentContent;
    }
    this.openFiles.splice(index, 1);
    this.openFiles = [...this.openFiles];
    if (this.openFiles.length === 0) {
      this.activeTabIndex = -1;
      this.currentContent = '';
      this.updatePreview();
    } else if (index <= this.activeTabIndex) {
      const newIdx = Math.max(0, this.activeTabIndex - 1);
      this.activeTabIndex = newIdx;
      this.currentContent = this.openFiles[newIdx].content;
      this.updatePreview();
    } else {
      this.currentContent = this.openFiles[this.activeTabIndex].content;
    }
  }

  private async saveFileAt(index: number) {
    if (index < 0 || index >= this.openFiles.length) {
      return;
    }
    const f = this.openFiles[index];
    const content = index === this.activeTabIndex ? this.currentContent : f.content;
    try {
      if (f.uri) {
        const file = fs.openSync(f.uri, fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
        fs.writeSync(file.fd, content);
        fs.closeSync(file);
        f.isModified = false;
        this.openFiles = [...this.openFiles];
      } else {
        const saveOpts = new picker.DocumentSaveOptions();
        saveOpts.newFileNames = [f.name || 'document.md'];
        const docPicker = new picker.DocumentViewPicker();
        const uris = await docPicker.save(saveOpts);
        if (uris && uris.length > 0) {
          const file = fs.openSync(uris[0], fs.OpenMode.WRITE_ONLY | fs.OpenMode.CREATE);
          fs.writeSync(file.fd, content);
          fs.closeSync(file);
          f.uri = uris[0];
          f.name = this.getFileName(uris[0]);
          f.isModified = false;
          this.openFiles = [...this.openFiles];
        }
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Save failed: %{public}s', JSON.stringify(err));
    }
  }

  private async saveCurrentFile() {
    await this.saveFileAt(this.activeTabIndex);
  }

  private async saveAsCurrentFile() {
    if (this.activeTabIndex < 0 || this.activeTabIndex >= this.openFiles.length) {
      return;
    }
    const f = this.openFiles[this.activeTabIndex];
    const content = this.currentContent;
    try {
      const saveOpts = new picker.DocumentSaveOptions();
      saveOpts.newFileNames = [f.name || 'document.md'];
      const docPicker = new picker.DocumentViewPicker();
      const uris = await docPicker.save(saveOpts);
      if (uris && uris.length > 0) {
        const file = fs.openSync(uris[0], fs.OpenMode.WRITE_ONLY | fs.OpenMode.CREATE);
        fs.writeSync(file.fd, content);
        fs.closeSync(file);
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Save As failed: %{public}s', JSON.stringify(err));
    }
  }

  // ---------- new file ----------

  private newFile() {
    const fileName = 'untitled.md';
    const uri = this.filesDir + '/' + fileName;
    try {
      // Find a unique name
      let name = fileName;
      let path = uri;
      let counter = 1;
      while (fs.accessSync(path)) {
        name = `untitled_${counter}.md`;
        path = this.filesDir + '/' + name;
        counter++;
      }
      const file = fs.openSync(path, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY);
      fs.writeSync(file.fd, '');
      fs.closeSync(file);

      const f = new OpenFile();
      f.name = name;
      f.uri = path;
      f.content = '';
      f.isModified = false;
      this.openFiles.push(f);
      this.openFiles = [...this.openFiles];
      this.switchTab(this.openFiles.length - 1);

      // Refresh tree if showing app dir
      this.refreshTree();
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'New file failed: %{public}s', JSON.stringify(err));
    }
  }

  private refreshTree() {
    if (!this.treeVisible || this.treeNodes.length === 0) {
      return;
    }
    // Reload root level
    this.treeNodes = [];
    this.loadTreeDirSync(this.filesDir, 0);
  }

  private getDirForNode(node: TreeNode): string {
    if (node.isDir) return node.uri;
    return this.dirFromUri(node.uri);
  }

  private showTreeContextMenu(index: number) {
    this.ctxMenuIndex = index;
    this.ctxMenuVisible = true;
  }

  private closeCtxMenu() {
    this.ctxMenuVisible = false;
    this.ctxMenuIndex = -1;
    this.hoveredItem = '';
  }

  private confirmDeleteNode(index: number) {
    const node = this.treeNodes[index];
    if (!node) return;
    AlertDialog.show({
      title: '确认删除',
      message: `确定要删除 "${node.name}" 吗？${node.isDir ? '文件夹内所有内容将被删除。' : ''}`,
      alignment: DialogAlignment.Center,
      buttons: [
        { value: '取消', action: (): void => {} },
        { value: '删除', action: (): void => this.doDeleteNode(index) }
      ]
    });
  }

  private doDeleteNode(index: number) {
    const node = this.treeNodes[index];
    if (!node) return;
    try {
      if (node.isDir) {
        this.deleteDirRecursive(node.uri);
        this.closeTabsForPathPrefix(node.uri);
      } else {
        fs.unlinkSync(node.uri);
        this.closeTabsForPath(node.uri);
      }
      let removeCount = 1;
      if (node.isDir) {
        for (let i = index + 1; i < this.treeNodes.length && this.treeNodes[i].depth > node.depth; i++) {
          removeCount++;
        }
      }
      this.treeNodes.splice(index, removeCount);
      this.treeNodes = [...this.treeNodes];
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Delete failed: %{public}s', JSON.stringify(err));
    }
  }

  private deleteDirRecursive(dirPath: string) {
    try {
      const names: string[] = fs.listFileSync(dirPath);
      for (const name of names) {
        const childPath = dirPath + '/' + name;
        try {
          const s = fs.statSync(childPath);
          if (s.isDirectory()) {
            this.deleteDirRecursive(childPath);
          } else {
            fs.unlinkSync(childPath);
            this.closeTabsForPath(childPath);
          }
        } catch {
          // ignore individual errors
        }
      }
      fs.rmdirSync(dirPath);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Delete dir failed: %{public}s', JSON.stringify(err));
    }
  }

  private closeTabsForPath(path: string) {
    let changed = false;
    for (let i = this.openFiles.length - 1; i >= 0; i--) {
      if (this.openFiles[i].uri === path) {
        this.openFiles.splice(i, 1);
        changed = true;
      }
    }
    if (changed) {
      this.openFiles = [...this.openFiles];
      this.fixActiveTab();
    }
  }

  private closeTabsForPathPrefix(pathPrefix: string) {
    let changed = false;
    for (let i = this.openFiles.length - 1; i >= 0; i--) {
      if (this.openFiles[i].uri === pathPrefix || this.openFiles[i].uri.startsWith(pathPrefix + '/')) {
        this.openFiles.splice(i, 1);
        changed = true;
      }
    }
    if (changed) {
      this.openFiles = [...this.openFiles];
      this.fixActiveTab();
    }
  }

  private fixActiveTab() {
    if (this.openFiles.length === 0) {
      this.activeTabIndex = -1;
      this.currentContent = '';
      this.updatePreview();
    } else {
      if (this.activeTabIndex >= this.openFiles.length) {
        this.activeTabIndex = this.openFiles.length - 1;
      }
      this.currentContent = this.openFiles[this.activeTabIndex].content;
      this.updatePreview();
    }
  }

  private newFileInDir(dirPath: string) {
    let name = 'new_file.md';
    let path = dirPath + '/' + name;
    let counter = 1;
    while (fs.accessSync(path)) {
      name = `new_file_${counter}.md`;
      path = dirPath + '/' + name;
      counter++;
    }
    try {
      const file = fs.openSync(path, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY);
      fs.writeSync(file.fd, '');
      fs.closeSync(file);
      this.refreshTree();
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'New file in dir failed: %{public}s', JSON.stringify(err));
    }
  }

  private newFolderInDir(dirPath: string) {
    let name = 'new_folder';
    let path = dirPath + '/' + name;
    let counter = 1;
    while (fs.accessSync(path)) {
      name = `new_folder_${counter}`;
      path = dirPath + '/' + name;
      counter++;
    }
    try {
      fs.mkdirSync(path);
      this.refreshTree();
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'New folder failed: %{public}s', JSON.stringify(err));
    }
  }

  private copyNode(index: number) {
    const node = this.treeNodes[index];
    if (!node) return;
    this.clipboardPath = node.uri;
    this.clipboardName = node.name;
    this.clipboardIsDir = node.isDir;
    this.closeCtxMenu();
  }

  private pasteNode(index: number) {
    if (!this.clipboardPath) return;
    const node = this.treeNodes[index];
    if (!node) return;
    const destDir = this.getDirForNode(node);
    // Prevent pasting into self
    if (destDir.startsWith(this.clipboardPath)) return;
    let destName = this.clipboardName;
    let destPath = destDir + '/' + destName;
    let counter = 1;
    while (fs.accessSync(destPath)) {
      const dotIdx = this.clipboardName.lastIndexOf('.');
      if (dotIdx > 0 && !this.clipboardIsDir) {
        destName = this.clipboardName.substring(0, dotIdx) + `_${counter}` + this.clipboardName.substring(dotIdx);
      } else {
        destName = `${this.clipboardName}_${counter}`;
      }
      destPath = destDir + '/' + destName;
      counter++;
    }
    try {
      if (this.clipboardIsDir) {
        this.copyDirRecursive(this.clipboardPath, destPath);
      } else {
        const content = this.readContentSync(this.clipboardPath);
        const file = fs.openSync(destPath, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY);
        fs.writeSync(file.fd, content);
        fs.closeSync(file);
      }
      this.refreshTree();
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Paste failed: %{public}s', JSON.stringify(err));
    }
    this.closeCtxMenu();
  }

  private copyDirRecursive(srcPath: string, destPath: string) {
    fs.mkdirSync(destPath);
    const names: string[] = fs.listFileSync(srcPath);
    for (const name of names) {
      const srcChild = srcPath + '/' + name;
      const destChild = destPath + '/' + name;
      try {
        const s = fs.statSync(srcChild);
        if (s.isDirectory()) {
          this.copyDirRecursive(srcChild, destChild);
        } else {
          const content = this.readContentSync(srcChild);
          const file = fs.openSync(destChild, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY);
          fs.writeSync(file.fd, content);
          fs.closeSync(file);
        }
      } catch {
        // ignore individual errors
      }
    }
  }

  // ---------- VS Code menu builders ----------

  @Builder
  fileMenuBuilder() {
    Column() {
      Row() {
        Text('New File')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
        Text('Ctrl+N')
          .fontSize(12)
          .fontColor(this.c().secondary)
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'file_new' ? this.c().hover : Color.Transparent)
      .onClick(() => { this.openMenu = ''; this.hoveredItem = ''; this.newFile(); })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'file_new' : ''; })

      Row() {
        Text('Open File\u2026')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
        Text('Ctrl+O')
          .fontSize(12)
          .fontColor(this.c().secondary)
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'file_open' ? this.c().hover : Color.Transparent)
      .onClick(() => { this.openMenu = ''; this.hoveredItem = ''; this.openFilePicker(); })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'file_open' : ''; })

      Row() {
        Text('Open Folder\u2026')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
        Text('Ctrl+K')
          .fontSize(12)
          .fontColor(this.c().secondary)
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'file_folder' ? this.c().hover : Color.Transparent)
      .onClick(() => { this.openMenu = ''; this.hoveredItem = ''; this.openFolder(); })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'file_folder' : ''; })

      Divider().color(this.c().divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

      Row() {
        Text('Save')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
        Text('Ctrl+S')
          .fontSize(12)
          .fontColor(this.c().secondary)
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'file_save' ? this.c().hover : Color.Transparent)
      .onClick(() => { this.openMenu = ''; this.hoveredItem = ''; this.saveCurrentFile(); })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'file_save' : ''; })

      Row() {
        Text('Save As\u2026')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
        Text('Ctrl+Shift+S')
          .fontSize(12)
          .fontColor(this.c().secondary)
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'file_saveas' ? this.c().hover : Color.Transparent)
      .onClick(() => { this.openMenu = ''; this.hoveredItem = ''; this.saveAsCurrentFile(); })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'file_saveas' : ''; })
    }
    .width(240)
    .padding({ top: 4, bottom: 4 })
    .backgroundColor(this.c().menuBg)
    .borderRadius(5)
    .borderWidth(1)
    .borderColor(this.c().menuBorder)
  }

  @Builder
  editMenuBuilder() {
    Column() {
      Row() {
        Text('Undo')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
        Text('Ctrl+Z')
          .fontSize(12)
          .fontColor(this.c().secondary)
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'edit_undo' ? this.c().hover : Color.Transparent)
      .onClick(() => { this.openMenu = ''; this.hoveredItem = ''; })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'edit_undo' : ''; })

      Row() {
        Text('Redo')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
        Text('Ctrl+Y')
          .fontSize(12)
          .fontColor(this.c().secondary)
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'edit_redo' ? this.c().hover : Color.Transparent)
      .onClick(() => { this.openMenu = ''; this.hoveredItem = ''; })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'edit_redo' : ''; })

      Divider().color(this.c().divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

      Row() {
        Text('Cut')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
        Text('Ctrl+X')
          .fontSize(12)
          .fontColor(this.c().secondary)
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'edit_cut' ? this.c().hover : Color.Transparent)
      .onClick(() => { this.openMenu = ''; this.hoveredItem = ''; })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'edit_cut' : ''; })

      Row() {
        Text('Copy')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
        Text('Ctrl+C')
          .fontSize(12)
          .fontColor(this.c().secondary)
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'edit_copy' ? this.c().hover : Color.Transparent)
      .onClick(() => { this.openMenu = ''; this.hoveredItem = ''; })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'edit_copy' : ''; })

      Row() {
        Text('Paste')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
        Text('Ctrl+V')
          .fontSize(12)
          .fontColor(this.c().secondary)
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'edit_paste' ? this.c().hover : Color.Transparent)
      .onClick(() => { this.openMenu = ''; this.hoveredItem = ''; })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'edit_paste' : ''; })

      Divider().color(this.c().divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

      Row() {
        Text('Select All')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
        Text('Ctrl+A')
          .fontSize(12)
          .fontColor(this.c().secondary)
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'edit_selall' ? this.c().hover : Color.Transparent)
      .onClick(() => { this.openMenu = ''; this.hoveredItem = ''; })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'edit_selall' : ''; })
    }
    .width(240)
    .padding({ top: 4, bottom: 4 })
    .backgroundColor(this.c().menuBg)
    .borderRadius(5)
    .borderWidth(1)
    .borderColor(this.c().menuBorder)
  }

  @Builder
  viewMenuBuilder() {
    Column() {
      Row() {
        Text('Toggle Explorer')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
        Text('Ctrl+B')
          .fontSize(12)
          .fontColor(this.c().secondary)
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'view_explorer' ? this.c().hover : Color.Transparent)
      .onClick(() => { this.openMenu = ''; this.hoveredItem = ''; this.treeVisible = !this.treeVisible; })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'view_explorer' : ''; })

      Row() {
        Text('Toggle Preview')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
        Text('Ctrl+Shift+V')
          .fontSize(12)
          .fontColor(this.c().secondary)
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'view_preview' ? this.c().hover : Color.Transparent)
      .onClick(() => {
        this.openMenu = '';
        this.hoveredItem = '';
        this.previewCollapsed = !this.previewCollapsed;
        this.updatePreview();
      })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'view_preview' : ''; })

      Divider().color(this.c().divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

      Row() {
        Text('Toggle Theme')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'view_theme' ? this.c().hover : Color.Transparent)
      .onClick(() => {
        this.openMenu = '';
        this.hoveredItem = '';
        this.switchTheme(this.currentTheme === 'light' ? 'dark' : 'light');
      })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'view_theme' : ''; })
    }
    .width(240)
    .padding({ top: 4, bottom: 4 })
    .backgroundColor(this.c().menuBg)
    .borderRadius(5)
    .borderWidth(1)
    .borderColor(this.c().menuBorder)
  }

  @Builder
  helpMenuBuilder() {
    Column() {
      Row() {
        Text('About MDKit')
          .fontSize(13)
          .fontColor(this.c().foreground)
        Blank()
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'help_about' ? this.c().hover : Color.Transparent)
      .onClick(() => {
        this.openMenu = '';
        this.hoveredItem = '';
        AlertDialog.show({
          title: 'MDKit',
          message: 'A Markdown editor for HarmonyOS\nVersion 1.0.0',
          alignment: DialogAlignment.Center,
          buttons: [{ value: 'OK', action: () => {} }]
        });
      })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'help_about' : ''; })
    }
    .width(240)
    .padding({ top: 4, bottom: 4 })
    .backgroundColor(this.c().menuBg)
    .borderRadius(5)
    .borderWidth(1)
    .borderColor(this.c().menuBorder)
  }

  @Builder
  treeContextMenuBuilder() {
    Column() {
      if (this.ctxMenuIndex >= 0 && this.ctxMenuIndex < this.treeNodes.length &&
        this.treeNodes[this.ctxMenuIndex].isDir) {
        Row() {
          Text('新建文件')
            .fontSize(13)
            .fontColor(this.c().foreground)
        }
        .width('100%')
        .height(28)
        .padding({ left: 20, right: 16 })
        .alignItems(VerticalAlign.Center)
        .borderRadius(3)
        .backgroundColor(this.hoveredItem === 'ctx_newfile' ? this.c().hover : Color.Transparent)
        .onClick(() => {
          const dirPath = this.getDirForNode(this.treeNodes[this.ctxMenuIndex]);
          this.closeCtxMenu();
          this.newFileInDir(dirPath);
        })
        .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'ctx_newfile' : ''; })

        Row() {
          Text('新建文件夹')
            .fontSize(13)
            .fontColor(this.c().foreground)
        }
        .width('100%')
        .height(28)
        .padding({ left: 20, right: 16 })
        .alignItems(VerticalAlign.Center)
        .borderRadius(3)
        .backgroundColor(this.hoveredItem === 'ctx_newfolder' ? this.c().hover : Color.Transparent)
        .onClick(() => {
          const dirPath = this.getDirForNode(this.treeNodes[this.ctxMenuIndex]);
          this.closeCtxMenu();
          this.newFolderInDir(dirPath);
        })
        .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'ctx_newfolder' : ''; })

        Divider().color(this.c().divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })
      }

      Row() {
        Text('复制')
          .fontSize(13)
          .fontColor(this.c().foreground)
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'ctx_copy' ? this.c().hover : Color.Transparent)
      .onClick(() => { this.copyNode(this.ctxMenuIndex); })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'ctx_copy' : ''; })

      if (this.clipboardPath !== '') {
        Row() {
          Text('粘贴')
            .fontSize(13)
            .fontColor(this.c().foreground)
        }
        .width('100%')
        .height(28)
        .padding({ left: 20, right: 16 })
        .alignItems(VerticalAlign.Center)
        .borderRadius(3)
        .backgroundColor(this.hoveredItem === 'ctx_paste' ? this.c().hover : Color.Transparent)
        .onClick(() => { this.pasteNode(this.ctxMenuIndex); })
        .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'ctx_paste' : ''; })
      }

      Divider().color(this.c().divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

      Row() {
        Text('删除')
          .fontSize(13)
          .fontColor('#F44747')
      }
      .width('100%')
      .height(28)
      .padding({ left: 20, right: 16 })
      .alignItems(VerticalAlign.Center)
      .borderRadius(3)
      .backgroundColor(this.hoveredItem === 'ctx_delete' ? this.c().hover : Color.Transparent)
      .onClick(() => {
        const idx = this.ctxMenuIndex;
        this.closeCtxMenu();
        this.confirmDeleteNode(idx);
      })
      .onHover((isHover: boolean) => { this.hoveredItem = isHover ? 'ctx_delete' : ''; })
    }
    .width(200)
    .padding({ top: 4, bottom: 4 })
    .backgroundColor(this.c().menuBg)
    .borderRadius(5)
    .borderWidth(1)
    .borderColor(this.c().menuBorder)
    .shadow(this.getMenuShadow())
  }

  // ---------- build ----------

  build() {
    Stack() {
    Column() {
      // ===== Title Bar / Menu Bar =====
      Row() {
        Text('File')
          .fontSize(13)
          .fontColor(this.c().titleText)
          .padding({ left: 10, right: 10 })
          .height('100%')
          .textAlign(TextAlign.Center)
          .borderRadius(3)
          .backgroundColor(this.openMenu === 'file' ? this.c().hover : Color.Transparent)
          .onClick(() => {
            if (this.openMenu === 'file') {
              this.openMenu = '';
            } else {
              this.menuOffsetX = this.fileMenuX;
              this.openMenu = 'file';
            }
            this.hoveredItem = '';
          })
          .onHover((isHover: boolean) => {
            if (isHover && this.openMenu !== '' && this.openMenu !== 'file') {
              this.menuOffsetX = this.fileMenuX;
              this.openMenu = 'file';
              this.hoveredItem = '';
            }
          })
          .onAreaChange((_old: Area, newArea: Area) => {
            this.fileMenuX = newArea.position.x as number;
          })

        Text('Edit')
          .fontSize(13)
          .fontColor(this.c().titleText)
          .padding({ left: 10, right: 10 })
          .height('100%')
          .textAlign(TextAlign.Center)
          .borderRadius(3)
          .backgroundColor(this.openMenu === 'edit' ? this.c().hover : Color.Transparent)
          .onClick(() => {
            if (this.openMenu === 'edit') {
              this.openMenu = '';
            } else {
              this.menuOffsetX = this.editMenuX;
              this.openMenu = 'edit';
            }
            this.hoveredItem = '';
          })
          .onHover((isHover: boolean) => {
            if (isHover && this.openMenu !== '' && this.openMenu !== 'edit') {
              this.menuOffsetX = this.editMenuX;
              this.openMenu = 'edit';
              this.hoveredItem = '';
            }
          })
          .onAreaChange((_old: Area, newArea: Area) => {
            this.editMenuX = newArea.position.x as number;
          })

        Text('View')
          .fontSize(13)
          .fontColor(this.c().titleText)
          .padding({ left: 10, right: 10 })
          .height('100%')
          .textAlign(TextAlign.Center)
          .borderRadius(3)
          .backgroundColor(this.openMenu === 'view' ? this.c().hover : Color.Transparent)
          .onClick(() => {
            if (this.openMenu === 'view') {
              this.openMenu = '';
            } else {
              this.menuOffsetX = this.viewMenuX;
              this.openMenu = 'view';
            }
            this.hoveredItem = '';
          })
          .onHover((isHover: boolean) => {
            if (isHover && this.openMenu !== '' && this.openMenu !== 'view') {
              this.menuOffsetX = this.viewMenuX;
              this.openMenu = 'view';
              this.hoveredItem = '';
            }
          })
          .onAreaChange((_old: Area, newArea: Area) => {
            this.viewMenuX = newArea.position.x as number;
          })

        Text('Help')
          .fontSize(13)
          .fontColor(this.c().titleText)
          .padding({ left: 10, right: 10 })
          .height('100%')
          .textAlign(TextAlign.Center)
          .borderRadius(3)
          .backgroundColor(this.openMenu === 'help' ? this.c().hover : Color.Transparent)
          .onClick(() => {
            if (this.openMenu === 'help') {
              this.openMenu = '';
            } else {
              this.menuOffsetX = this.helpMenuX;
              this.openMenu = 'help';
            }
            this.hoveredItem = '';
          })
          .onHover((isHover: boolean) => {
            if (isHover && this.openMenu !== '' && this.openMenu !== 'help') {
              this.menuOffsetX = this.helpMenuX;
              this.openMenu = 'help';
              this.hoveredItem = '';
            }
          })
          .onAreaChange((_old: Area, newArea: Area) => {
            this.helpMenuX = newArea.position.x as number;
          })

        Blank()

        Text(this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length ?
          `MDKit \u2014 ${this.openFiles[this.activeTabIndex].name}` : 'MDKit')
          .fontSize(12)
          .fontColor(this.c().secondary)
          .padding({ right: 10 })
          .maxLines(1)
      }
      .width('100%')
      .height(32)
      .backgroundColor(this.c().titleBar)
      .alignItems(VerticalAlign.Center)

      // ===== Main Content =====
      Row() {
        // --- Activity Bar ---
        Column() {
          // Explorer icon
          Column() {
            Text('\u2630')
              .fontSize(22)
              .fontColor(this.activeActivity === 'explorer' ? this.c().foreground : this.c().secondary)
          }
          .width(48)
          .height(48)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .borderWidth({ left: 2 })
          .borderColor(this.activeActivity === 'explorer' ? this.c().accent : Color.Transparent)
          .onClick(() => {
            if (this.activeActivity === 'explorer') {
              this.treeVisible = !this.treeVisible;
            } else {
              this.activeActivity = 'explorer';
              this.treeVisible = true;
            }
          })

          Blank()

          // Settings / Theme toggle
          Column() {
            Text('\u2699')
              .fontSize(22)
              .fontColor(this.c().secondary)
          }
          .width(48)
          .height(48)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .onClick(() => {
            this.switchTheme(this.currentTheme === 'light' ? 'dark' : 'light');
          })
        }
        .width(48)
        .height('100%')
        .backgroundColor(this.c().activityBar)
        .justifyContent(FlexAlign.Start)
        .alignItems(HorizontalAlign.Center)

        // --- Sidebar (Explorer) ---
        if (this.treeVisible && this.treeNodes.length > 0) {
          Column() {
            // EXPLORER header
            Row() {
              Text('EXPLORER')
                .fontSize(11)
                .fontColor(this.c().secondary)
                .fontWeight(FontWeight.Bold)
                .letterSpacing(1)
            }
            .width('100%')
            .height(35)
            .padding({ left: 12 })
            .alignItems(VerticalAlign.Center)

            // File tree
            List({ space: 0 }) {
              ForEach(this.treeNodes, (node: TreeNode, index?: number) => {
                ListItem() {
                  Row() {
                    if (node.isDir) {
                      Text(node.expanded ? '\u25BC' : '\u25B6')
                        .fontSize(8)
                        .fontColor(this.c().secondary)
                        .margin({ right: 4 })
                    }
                    // File/folder type icon badge
                    if (node.isDir) {
                      Row() {
                        Text('D')
                          .fontSize(9)
                          .fontColor(Color.White)
                          .fontWeight(FontWeight.Bold)
                      }
                      .width(18)
                      .height(18)
                      .borderRadius(3)
                      .backgroundColor('#C792EA')
                      .justifyContent(FlexAlign.Center)
                      .alignItems(VerticalAlign.Center)
                      .margin({ right: 6 })
                    } else {
                      Row() {
                        Text(this.getFileBadge(node.name))
                          .fontSize(9)
                          .fontColor(Color.White)
                          .fontWeight(FontWeight.Bold)
                      }
                      .width(18)
                      .height(18)
                      .borderRadius(3)
                      .backgroundColor(this.getFileBadgeColor(node.name))
                      .justifyContent(FlexAlign.Center)
                      .alignItems(VerticalAlign.Center)
                      .margin({ right: 6 })
                    }
                    Text(node.name)
                      .fontSize(13)
                      .maxLines(1)
                      .fontColor(this.c().foreground)
                      .fontWeight(node.isDir ? FontWeight.Bold : FontWeight.Normal)
                  }
                  .width('100%')
                  .padding({ left: node.depth * 16 + 12, top: 4, bottom: 4, right: 8 })
                  .borderRadius(3)
                  .backgroundColor(index !== undefined && this.hoveredItem === `tree_${index}` ?
                    this.c().hover : Color.Transparent)
                }
                .onClick(() => {
                  if (index !== undefined) {
                    this.openFileFromTree(index);
                  }
                })
                .onHover((isHover: boolean) => {
                  if (index !== undefined) {
                    this.hoveredItem = isHover ? `tree_${index}` : '';
                  }
                })
                .onTouch((event: TouchEvent) => {
                  if (event.type === TouchType.Down && index !== undefined) {
                    // Capture touch position for context menu placement
                    const area = event.touches[0];
                    this.ctxMenuX = 48 + 10; // activity bar + offset
                    this.ctxMenuY = 35 + (index + 1) * 28 + area.y;
                    if (this.ctxMenuY > 400) {
                      this.ctxMenuY = 400;
                    }
                  }
                })
                .gesture(
                  LongPressGesture({ duration: 500 })
                    .onAction(() => {
                      if (index !== undefined) {
                        this.showTreeContextMenu(index);
                      }
                    })
                )
              }, (_node: TreeNode, index?: number) => `${index}_${_node.uri}`)
            }
            .width('100%')
            .layoutWeight(1)
          }
          .width(this.treeWidth)
          .height('100%')
          .backgroundColor(this.c().sidebar)
          .clip(true)

          // Sidebar drag handle
          Row() {}
            .width(32)
            .height('100%')
            .hitTestBehavior(HitTestMode.Block)
            .backgroundColor(this.c().sidebar)
            .parallelGesture(
              PanGesture({ fingers: 1, distance: 1 })
                .onActionStart(() => {
                  this.dragStartTreeW = this.treeWidth;
                })
                .onActionUpdate((event: GestureEvent) => {
                  let w = this.dragStartTreeW + event.offsetX;
                  if (w < 40) {
                    w = 0;
                  } else if (w > 400) {
                    w = 400;
                  }
                  if (w === 0) {
                    this.treeVisible = false;
                    this.treeWidth = 200;
                  } else {
                    this.treeWidth = w;
                  }
                })
            )
        }

        // --- Editor Group ---
        Column() {
          // Tab Bar
          if (this.openFiles.length > 0) {
            Row() {
              Scroll() {
                Row() {
                  ForEach(this.openFiles, (file: OpenFile, index?: number) => {
                    Row() {
                      Text(file.isModified ? `${file.name} \u25CF` : file.name)
                        .fontSize(12)
                        .maxLines(1)
                        .constraintSize({ maxWidth: 120 })
                        .fontColor(index === this.activeTabIndex ? this.c().foreground : this.c().secondary)

                      Text('\u00D7')
                        .fontSize(14)
                        .fontColor(this.c().secondary)
                        .margin({ left: 6 })
                        .onClick(() => {
                          if (index !== undefined) {
                            this.requestCloseTab(index);
                          }
                        })
                    }
                    .padding({ left: 12, right: 8 })
                    .height(35)
                    .backgroundColor(index === this.activeTabIndex ? this.c().tabActive : this.c().tabInactive)
                    .borderWidth(index === this.activeTabIndex ?
                      { top: 1, right: 1 } : { top: 0, right: 1 })
                    .borderColor(index === this.activeTabIndex ?
                      { top: this.c().accent, right: this.c().divider } :
                      { top: Color.Transparent, right: this.c().divider })
                    .onClick(() => {
                      if (index !== undefined) {
                        this.switchTab(index);
                      }
                    })
                  }, (_file: OpenFile, index?: number) => `${index}_${_file.uri}`)
                }
              }
              .scrollable(ScrollDirection.Horizontal)
              .scrollBar(BarState.Off)
              .layoutWeight(1)
              .height(35)

              // Preview toggle button
              Column() {
                Text(this.previewCollapsed ? '\u25B7' : '\u25C1')
                  .fontSize(14)
                  .fontColor(this.c().secondary)
              }
              .width(30)
              .height(35)
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .onClick(() => {
                this.previewCollapsed = !this.previewCollapsed;
                this.updatePreview();
              })
            }
            .width('100%')
            .height(35)
            .backgroundColor(this.c().tabInactive)
          }

          // Editor + Divider + Preview
          Row() {
            // Editor
            Column() {
              if (this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length) {
                Scroll(this.editorScroller) {
                  Row() {
                    // Line numbers gutter
                    Column() {
                      ForEach(this.getLineNumbers(), (num: number) => {
                        Text(`${num}`)
                          .fontSize(14)
                          .fontFamily('Menlo, Consolas, monospace')
                          .fontColor(this.c().secondary)
                          .width('100%')
                          .height(22)
                          .textAlign(TextAlign.End)
                          .padding({ right: 12 })
                      }, (num: number) => `${num}`)
                    }
                    .width(48)
                    .padding({ top: 12, bottom: 12 })
                    .backgroundColor(this.c().sidebar)
                    .alignItems(HorizontalAlign.End)

                    // Vertical separator
                    Row() {}
                      .width(1)
                      .height('100%')
                      .backgroundColor(this.c().divider)

                    // Text area
                    TextArea({ text: this.currentContent, placeholder: 'Write Markdown here...', controller: this.textAreaController })
                      .layoutWeight(1)
                      .height(this.editorContentHeight)
                      .fontSize(14)
                      .fontFamily('Menlo, Consolas, monospace')
                      .lineHeight(22)
                      .padding(12)
                      .backgroundColor(this.c().editor)
                      .fontColor(this.c().foreground)
                      .caretColor(this.c().accent)
                      .placeholderColor(this.c().secondary)
                      .border({ width: 0 })
                      .onChange((value: string) => {
                        this.currentContent = value;
                        if (this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length) {
                          this.openFiles[this.activeTabIndex].content = value;
                          this.openFiles[this.activeTabIndex].isModified = true;
                          this.openFiles = [...this.openFiles];
                        }
                        this.updateEditorContentHeight();
                        this.updatePreview();
                      })
                  }
                  .width('100%')
                  .alignItems(VerticalAlign.Top)
                }
                .width('100%')
                .height('100%')
                .scrollable(ScrollDirection.Vertical)
                .scrollBar(BarState.Auto)
                .edgeEffect(EdgeEffect.None)
                .onDidScroll(() => {
                  if (Date.now() < this.editorScrollDelay) {
                    return; // LOCK: ignore events caused by programmatic scrolling
                  }
                  try {
                    const offset = this.editorScroller.currentOffset();
                    // Calculate midpoint of visible range (MPE approach)
                    const firstLine = Math.max(1, Math.floor((offset.yOffset - 12) / 22) + 1);
                    const lastLine = Math.max(1, Math.floor((offset.yOffset + this.editorViewHeight - 12) / 22) + 1);
                    const midLine = Math.floor((firstLine + lastLine) / 2);
                    this.syncPreviewFromEditor(midLine);
                  } catch (err) {
                    hilog.error(DOMAIN, TAG, 'editorScroller.currentOffset failed: %{public}s', JSON.stringify(err));
                  }
                })
              } else {
                Column() {
                  Text('No file open')
                    .fontSize(18)
                    .fontColor(this.c().secondary)
                  Text('Open a file or create a new one')
                    .fontSize(14)
                    .fontColor(this.c().secondary)
                    .margin({ top: 8 })
                }
                .justifyContent(FlexAlign.Center)
                .alignItems(HorizontalAlign.Center)
                .width('100%')
                .height('100%')
              }
            }
            .layoutWeight(this.previewCollapsed ? 1 : this.editorWeight)
            .height('100%')
            .clip(true)
            .backgroundColor(this.c().editor)
            .onAreaChange((_old: Area, newArea: Area) => {
              const h = newArea.height as number;
              if (h > 0 && h !== this.editorViewHeight) {
                this.editorViewHeight = h;
                this.updateEditorContentHeight();
              }
            })

            // Divider (1px line, draggable)
            Row() {
              Row() {}
                .width(1)
                .height('100%')
                .backgroundColor(this.c().divider)
            }
              .width(24)
              .height('100%')
              .justifyContent(FlexAlign.Center)
              .backgroundColor(this.c().editor)
              .justifyContent(FlexAlign.Center)
              .gesture(
                PanGesture({ fingers: 1, distance: 1 })
                  .onActionStart(() => {
                    this.dragStartWeight = this.editorWeight;
                  })
                  .onActionUpdate((event: GestureEvent) => {
                    if (this.containerWidth <= 0) {
                      return;
                    }
                    const activityW = 48;
                    const treeW = this.treeVisible ? this.treeWidth + 4 : 0;
                    const contentW = this.containerWidth - 24 - activityW - treeW;
                    if (contentW <= 0) {
                      return;
                    }
                    const delta = event.offsetX / contentW * 100;
                    let w = this.dragStartWeight + delta;
                    w = Math.max(15, Math.min(85, w));
                    this.editorWeight = Math.round(w);
                  })
              )

            // Preview
            if (!this.previewCollapsed) {
              Column() {
                Web({ src: $rawfile('preview.html'), controller: this.webController })
                  .width('100%')
                  .layoutWeight(1)
                  .javaScriptAccess(true)
                  .domStorageAccess(true)
                  .fileAccess(true)
                  .darkMode(this.currentTheme === 'dark' ? WebDarkMode.On : WebDarkMode.Off)
                  .onConsole((event) => {
                    const msg = event.message.getMessage();
                    const idx = msg.indexOf('MDKIT_SYNC:');
                    if (idx < 0) return false;
                    const data = msg.substring(idx + 11);
                    const colonIdx = data.indexOf(':');
                    if (colonIdx < 0) return true;
                    const type = data.substring(0, colonIdx);
                    const lineStr = data.substring(colonIdx + 1);
                    const line = parseInt(lineStr);
                    if (isNaN(line) || line < 1) return true;
                    if (type === 'scroll') {
                      this.onPreviewScrollEvent(line);
                    }
                    return true;
                  })
                  .onPageEnd(() => {
                    this.isWebReady = true;
                    this.updatePreview();
                    this.switchTheme(this.currentTheme);
                  })
              }
              .layoutWeight(100 - this.editorWeight)
              .height('100%')
              .clip(true)
              .backgroundColor(this.c().editor)
            }
          }
          .width('100%')
          .layoutWeight(1)
        }
        .layoutWeight(1)
        .height('100%')
      }
      .width('100%')
      .layoutWeight(1)
      .onAreaChange((_old: Area, newArea: Area) => {
        this.containerWidth = newArea.width as number;
      })

      // ===== Status Bar =====
      Row() {
        Text('\u2630 Markdown')
          .fontSize(12)
          .fontColor(Color.White)
          .padding({ left: 10 })

        Blank()

        Text(this.currentTheme === 'light' ? '\u263E Dark' : '\u2600 Light')
          .fontSize(12)
          .fontColor(Color.White)
          .padding({ right: 10 })
          .onClick(() => {
            this.switchTheme(this.currentTheme === 'light' ? 'dark' : 'light');
          })
      }
      .width('100%')
      .height(22)
      .backgroundColor('#007acc')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .height('100%')

    // ===== Floating Menu Overlay =====
    if (this.openMenu !== '') {
      // Click-away layer
      Column() {}
        .width('100%')
        .height('100%')
        .onClick(() => { this.openMenu = ''; this.hoveredItem = ''; })

      // Menu panel
      Column() {
        if (this.openMenu === 'file') {
          this.fileMenuBuilder()
        } else if (this.openMenu === 'edit') {
          this.editMenuBuilder()
        } else if (this.openMenu === 'view') {
          this.viewMenuBuilder()
        } else if (this.openMenu === 'help') {
          this.helpMenuBuilder()
        }
      }
      .position(this.getMenuPosition())
      .shadow(this.getMenuShadow())
    }

    // ===== Tree Context Menu Overlay =====
    if (this.ctxMenuVisible) {
      // Click-away layer
      Column() {}
        .width('100%')
        .height('100%')
        .onClick(() => { this.closeCtxMenu(); })

      // Context menu panel
      Column() {
        this.treeContextMenuBuilder()
      }
      .position({ x: this.ctxMenuX, y: this.ctxMenuY })
    }
    }
    .width('100%')
    .height('100%')
    .alignContent(Alignment.TopStart)
  }
}
