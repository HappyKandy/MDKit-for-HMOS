import { webview } from '@kit.ArkWeb';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { picker, fileIo as fs } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';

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

  // Private
  private webController: webview.WebviewController = new webview.WebviewController();
  private isWebReady: boolean = false;
  private containerWidth: number = 0;
  private dragStartWeight: number = 50;
  private dragStartTreeW: number = 200;
  private filesDir: string = '';

  // ---------- lifecycle ----------

  aboutToAppear() {
    this.initWelcomeFile();
  }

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
    return String.fromCharCode(...new Uint8Array(buf));
  }

  // ---------- helpers ----------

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

  // ---------- file I/O ----------

  private async readContent(uri: string): Promise<string> {
    const file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
    const stat = fs.statSync(uri);
    const buf = new ArrayBuffer(stat.size);
    fs.readSync(file.fd, buf);
    fs.closeSync(file);
    return String.fromCharCode(...new Uint8Array(buf));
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

  // ---------- build ----------

  build() {
    Column() {
      // ===== Toolbar =====
      Row() {
        Button('New')
          .fontSize(13)
          .height(28)
          .onClick(() => this.newFile())

        Button('Open')
          .fontSize(13)
          .height(28)
          .onClick(() => this.openFilePicker())

        Button('Folder')
          .fontSize(13)
          .height(28)
          .onClick(() => this.openFolder())

        Button('Save')
          .fontSize(13)
          .height(28)
          .onClick(() => this.saveCurrentFile())

        Blank()

        Text('MDKit')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)

        Blank()

        Button(this.treeVisible ? 'Tree✓' : 'Tree')
          .fontSize(13)
          .height(28)
          .onClick(() => { this.treeVisible = !this.treeVisible; })

        Button(this.currentTheme === 'light' ? 'Dark' : 'Light')
          .fontSize(13)
          .height(28)
          .onClick(() => {
            this.switchTheme(this.currentTheme === 'light' ? 'dark' : 'light');
          })
      }
      .width('100%')
      .height(40)
      .padding({ left: 8, right: 8 })
      .alignItems(VerticalAlign.Center)

      // ===== Tab Bar =====
      if (this.openFiles.length > 0) {
        Scroll() {
          Row() {
            ForEach(this.openFiles, (file: OpenFile, index?: number) => {
              Row() {
                Text(file.isModified ? `${file.name} *` : file.name)
                  .fontSize(12)
                  .maxLines(1)
                  .constraintSize({ maxWidth: 120 })

                Text(' ×')
                  .fontSize(13)
                  .fontColor('#999')
                  .margin({ left: 4 })
                  .onClick(() => {
                    if (index !== undefined) {
                      this.requestCloseTab(index);
                    }
                  })
              }
              .padding({ left: 10, right: 6 })
              .height(28)
              .borderWidth({ bottom: index === this.activeTabIndex ? 2 : 0 })
              .borderColor('#007DFF')
              .backgroundColor(index === this.activeTabIndex ? '#e8e8e8' : Color.Transparent)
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
        .width('100%')
        .height(28)
        .borderWidth({ bottom: 1 })
        .borderColor('#e0e0e0')
      }

      // ===== Main Content =====
      Row() {
        // --- File Tree (draggable, collapsible like VS Code) ---
        if (this.treeVisible && this.treeNodes.length > 0) {
          Column() {
            Row() {
              Text('EXPLORER')
                .fontSize(11)
                .fontColor('#888')
                .padding({ left: 10, top: 6, bottom: 6 })
                .fontWeight(FontWeight.Bold)
            }
            .width('100%')

            List({ space: 0 }) {
              ForEach(this.treeNodes, (node: TreeNode, index?: number) => {
                ListItem() {
                  Row() {
                    Text(node.isDir ? (node.expanded ? '📂' : '📁') : '📄')
                      .fontSize(11)
                      .margin({ right: 4 })
                    Text(node.name)
                      .fontSize(12)
                      .maxLines(1)
                      .fontWeight(node.isDir ? FontWeight.Bold : FontWeight.Normal)
                  }
                  .width('100%')
                  .padding({ left: node.depth * 16 + 8, top: 4, bottom: 4, right: 8 })
                }
                .onClick(() => {
                  if (index !== undefined) {
                    this.openFileFromTree(index);
                  }
                })
              }, (_node: TreeNode, index?: number) => `${index}_${_node.uri}`)
            }
            .width('100%')
            .layoutWeight(1)
          }
          .width(this.treeWidth)
          .height('100%')
          .clip(true)

          // Tree right-edge drag handle (VS Code style)
          Row() {}
            .width(4)
            .height('100%')
            .hitTestBehavior(HitTestMode.Transparent)
            .gesture(
              PanGesture({ fingers: 1, distance: 1 })
                .onActionStart(() => {
                  this.dragStartTreeW = this.treeWidth;
                })
                .onActionUpdate((event: GestureEvent) => {
                  let w = this.dragStartTreeW + event.offsetX;
                  if (w < 40) {
                    w = 0; // collapse when dragged too far left
                  } else if (w > 400) {
                    w = 400;
                  }
                  if (w === 0) {
                    this.treeVisible = false;
                    this.treeWidth = 200; // reset for next open
                  } else {
                    this.treeWidth = w;
                  }
                })
            )
        }

        // --- Editor ---
        Column() {
          if (this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length) {
            TextArea({ text: this.currentContent, placeholder: 'Write Markdown here...' })
              .width('100%')
              .height('100%')
              .fontSize(14)
              .fontFamily('Menlo, Consolas, monospace')
              .padding(12)
              .onChange((value: string) => {
                this.currentContent = value;
                if (this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length) {
                  this.openFiles[this.activeTabIndex].content = value;
                  this.openFiles[this.activeTabIndex].isModified = true;
                  this.openFiles = [...this.openFiles];
                }
                this.updatePreview();
              })
          } else {
            Column() {
              Text('No file open')
                .fontSize(18)
                .fontColor('#999')
              Text('Open a file or create a new one')
                .fontSize(14)
                .fontColor('#bbb')
                .margin({ top: 8 })
            }
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
          }
        }
        .layoutWeight(this.previewCollapsed ? 1 : this.editorWeight)
        .height('100%')
        .clip(true)

        // --- Subtle divider with collapse button ---
        Row() {
          // Thin divider line
          Row() {}
            .width(1)
            .height('100%')
            .backgroundColor('#e0e0e0')

          // Collapse/expand toggle
          Column() {
            Text(this.previewCollapsed ? '‹' : '›')
              .fontSize(14)
              .fontColor('#888')
              .width(16)
              .height(16)
              .textAlign(TextAlign.Center)
              .borderRadius(2)
              .onClick(() => {
                this.previewCollapsed = !this.previewCollapsed;
                this.updatePreview();
              })
          }
          .justifyContent(FlexAlign.Center)
          .width(16)
          .height('100%')
        }
        .width(17)
        .height('100%')
        .gesture(
          PanGesture({ fingers: 1, distance: 1 })
            .onActionStart(() => {
              this.dragStartWeight = this.editorWeight;
            })
            .onActionUpdate((event: GestureEvent) => {
              if (this.containerWidth <= 0) {
                return;
              }
              const treeW = this.treeVisible ? this.treeWidth + 4 : 0;
              const contentW = this.containerWidth - 17 - treeW;
              const delta = event.offsetX / contentW * 100;
              let w = this.dragStartWeight + delta;
              w = Math.max(15, Math.min(85, w));
              this.editorWeight = Math.round(w);
            })
        )

        // --- Preview ---
        if (!this.previewCollapsed) {
          Column() {
            Web({ src: $rawfile('preview.html'), controller: this.webController })
              .width('100%')
              .height('100%')
              .javaScriptAccess(true)
              .domStorageAccess(true)
              .fileAccess(true)
              .darkMode(this.currentTheme === 'dark' ? WebDarkMode.On : WebDarkMode.Off)
              .onPageEnd(() => {
                this.isWebReady = true;
                this.updatePreview();
                this.switchTheme(this.currentTheme);
              })
          }
          .layoutWeight(100 - this.editorWeight)
          .height('100%')
          .clip(true)
        }
      }
      .width('100%')
      .layoutWeight(1)
      .onAreaChange((_old: Area, newArea: Area) => {
        this.containerWidth = newArea.width as number;
      })
    }
    .width('100%')
    .height('100%')
  }
}
