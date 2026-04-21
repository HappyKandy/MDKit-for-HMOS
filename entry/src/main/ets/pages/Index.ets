import { webview } from '@kit.ArkWeb';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';
import { DOMAIN, LEGACY_WELCOME_CONTENT, TAG, WELCOME_CONTENT } from '../constants/editor-constants';
import { dirFromUri, getFileName } from '../helpers/path-helpers';
import {
  EditorSessionState,
  ExplorerDeleteResult,
  OpenFile,
  TreeClipboardState,
  TreeNode
} from '../models/editor-models';
import { ColorScheme, MenuOverlayState, MenuPosition, MenuShadow, TreeContextOverlayState } from '../models/ui-models';
import {
  EditMenuBuilder,
  FileMenuBuilder,
  HelpMenuBuilder,
  ViewMenuBuilder
} from '../builders/menu-builders';
import { TreeContextMenuBuilder } from '../builders/tree-context-menu.builder';
import {
  createTextFile,
  pathExists,
  readTextSync
} from '../services/file-service';
import {
  printCurrentWebViewAsPdf
} from '../services/export-service';
import {
  createUntitledDocument,
  loadOpenFile,
  pickDocumentUris,
  saveDocument,
  saveDocumentAs
} from '../services/document-actions-service';
import {
  showAboutDialog,
  showDeleteNodeDialog,
  showUnsavedTabDialog
} from '../services/dialog-service';
import {
  createFileInDirectory,
  createFolderInDirectory,
  deleteExplorerNode,
  loadTreeRoot,
  loadTreeRootSync,
  pasteClipboardNode,
  toggleExplorerDirectory
} from '../services/explorer-actions-service';
import {
  closeTreeContextState,
  createClearedMenuState,
  createHoveredMenuState,
  hoverSwitchTopMenuState,
  showTreeContextState,
  toggleTopMenuState
} from '../services/menu-state-service';
import {
  closeTabInSession,
  normalizeActiveTab,
  removeTabsByPath,
  removeTabsByPathPrefix,
  switchToTab
} from '../services/session-service';
import { getColorScheme, populateDarkScheme, populateLightScheme } from '../services/theme-service';
import { getDirectoryForNode } from '../services/tree-service';
import {
  syncWorkspaceContent,
  syncWorkspaceExplorer,
  syncWorkspaceLayout,
  syncWorkspaceTabs,
  syncWorkspaceTheme,
  syncWorkspaceZoom
} from '../services/workspace-host-service';

@Entry
@Component
struct Index {
  // Theme
  @State currentTheme: string = 'dark';

  // Multi-file
  @State openFiles: OpenFile[] = [];
  @State activeTabIndex: number = -1;
  @State currentContent: string = '';
  @State editorBooting: boolean = true;

  // Layout
  @State treeVisible: boolean = false;
  @State treeWidth: number = 160;
  @State previewCollapsed: boolean = false;
  @State editorWeight: number = 50;
  @State workspaceZoom: number = 84;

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
  private clipboard: TreeClipboardState = new TreeClipboardState();

  // Private
  private editorController: webview.WebviewController = new webview.WebviewController();
  private isEditorReady: boolean = false;
  private filesDir: string = '';
  private themeCommitTimer: number = -1;

  // VS Code color system
  private readonly COLORS_DARK: ColorScheme = new ColorScheme();
  private readonly COLORS_LIGHT: ColorScheme = new ColorScheme();

  aboutToAppear() {
    populateDarkScheme(this.COLORS_DARK);
    populateLightScheme(this.COLORS_LIGHT);

    this.activeActivity = 'explorer';
    this.initWelcomeFile();
  }

  private c(): ColorScheme {
    return getColorScheme(this.currentTheme, this.COLORS_DARK, this.COLORS_LIGHT);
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

  private runContentResizeTransition(applyLayoutChange: () => void): void {
    applyLayoutChange();
  }

  private setTreeVisibleWithTransition(visible: boolean): void {
    if (this.treeVisible === visible) {
      return;
    }
    this.runContentResizeTransition(() => {
      this.treeVisible = visible;
      this.updateWorkspaceExplorer();
    });
  }

  // ---------- lifecycle ----------

  private initWelcomeFile() {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      this.filesDir = context.filesDir;
      const welcomePath = this.filesDir + '/welcome.md';

      // Ensure welcome.md exists, and upgrade only the untouched legacy template.
      if (!pathExists(welcomePath)) {
        createTextFile(welcomePath, WELCOME_CONTENT);
      } else {
        const existingContent = readTextSync(welcomePath);
        if (existingContent === LEGACY_WELCOME_CONTENT) {
          createTextFile(welcomePath, WELCOME_CONTENT);
        }
      }

      // Open welcome.md
      const content = readTextSync(welcomePath);
      const f = new OpenFile();
      f.name = 'welcome.md';
      f.uri = welcomePath;
      f.content = content;
      f.isModified = false;
      this.openFiles = [f];
      this.activeTabIndex = 0;
      this.currentContent = content;
      this.updateWorkspaceTabs();

      // Also set up file tree for the app files directory
      this.folderName = 'MDKit Files';
      this.loadTreeDirSync(this.filesDir, 0);
      this.treeVisible = true;
      this.updateWorkspaceExplorer();
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Init welcome failed: %{public}s', JSON.stringify(err));
      this.currentContent = WELCOME_CONTENT;
    }
  }

  // ---------- helpers ----------

  private updateEditorContent() {
    syncWorkspaceContent(this.editorController, this.isEditorReady, this.currentContent);
  }

  private updateEditorTheme(theme: string) {
    syncWorkspaceTheme(this.editorController, this.isEditorReady, theme);
  }

  private updateWorkspaceLayout() {
    syncWorkspaceLayout(this.editorController, this.isEditorReady, this.editorWeight, this.previewCollapsed);
  }

  private updateWorkspaceTabs() {
    syncWorkspaceTabs(this.editorController, this.isEditorReady, this.openFiles, this.activeTabIndex);
  }

  private updateWorkspaceZoom() {
    syncWorkspaceZoom(this.editorController, this.isEditorReady, this.workspaceZoom);
  }

  private updateWorkspaceExplorer() {
    syncWorkspaceExplorer(
      this.editorController,
      this.isEditorReady,
      this.folderName,
      this.treeVisible,
      this.treeWidth,
      this.treeNodes,
      this.clipboard.path !== ''
    );
  }

  private adjustWorkspaceZoom(delta: number) {
    const nextZoom = Math.max(80, Math.min(125, this.workspaceZoom + delta));
    if (nextZoom === this.workspaceZoom) {
      return;
    }
    this.workspaceZoom = nextZoom;
    this.updateWorkspaceZoom();
  }

  private resetWorkspaceZoom() {
    if (this.workspaceZoom === 84) {
      return;
    }
    this.workspaceZoom = 84;
    this.updateWorkspaceZoom();
  }

  private buildSessionState(): EditorSessionState {
    const state = new EditorSessionState();
    state.openFiles = this.openFiles;
    state.activeTabIndex = this.activeTabIndex;
    state.currentContent = this.currentContent;
    return state;
  }

  private applySessionState(state: EditorSessionState): void {
    this.openFiles = [...state.openFiles];
    this.activeTabIndex = state.activeTabIndex;
    this.currentContent = state.currentContent;
  }

  private applyMenuState(state: MenuOverlayState): void {
    this.openMenu = state.openMenu;
    this.hoveredItem = state.hoveredItem;
    this.menuOffsetX = state.menuOffsetX;
  }

  private applyTreeContextState(state: TreeContextOverlayState): void {
    this.ctxMenuVisible = state.visible;
    this.ctxMenuX = state.x;
    this.ctxMenuY = state.y;
    this.ctxMenuIndex = state.index;
    this.hoveredItem = state.hoveredItem;
  }

  private switchTheme(theme: string) {
    this.updateEditorTheme(theme);
    if (this.themeCommitTimer >= 0) {
      clearTimeout(this.themeCommitTimer);
      this.themeCommitTimer = -1;
    }
    this.themeCommitTimer = setTimeout(() => {
      this.currentTheme = theme;
      this.themeCommitTimer = -1;
    }, 17) as number;
  }

  private async openFilePicker() {
    try {
      const uris = await pickDocumentUris(50);
      if (!uris || uris.length === 0) {
        return;
      }
      for (const uri of uris) {
        const existIdx = this.openFiles.findIndex(f => f.uri === uri);
        if (existIdx >= 0) {
          this.switchTab(existIdx);
          continue;
        }
        this.openFiles.push(await loadOpenFile(uri));
      }
      this.openFiles = [...this.openFiles];
      this.switchTab(this.openFiles.length - 1);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Open file failed: %{public}s', JSON.stringify(err));
    }
  }

  private async openFolder() {
    try {
      const uris = await pickDocumentUris(1);
      if (!uris || uris.length === 0) {
        return;
      }
      const fileUri = uris[0];
      const dirUri = dirFromUri(fileUri);
      this.folderName = getFileName(dirUri) || 'Root';
      this.treeNodes = [];
      await this.loadTreeDir(dirUri, 0);
      this.activeActivity = 'explorer';
      this.treeVisible = true;
      this.updateWorkspaceExplorer();

      // Also open the selected file
      const existIdx = this.openFiles.findIndex(f => f.uri === fileUri);
      if (existIdx >= 0) {
        this.switchTab(existIdx);
      } else {
        this.openFiles.push(await loadOpenFile(fileUri));
        this.openFiles = [...this.openFiles];
        this.switchTab(this.openFiles.length - 1);
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Open folder failed: %{public}s', JSON.stringify(err));
    }
  }

  private loadTreeDirSync(dirPath: string, depth: number) {
    try {
      this.treeNodes = loadTreeRootSync(this.treeNodes, dirPath, depth);
      this.updateWorkspaceExplorer();
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'listFile failed: %{public}s', JSON.stringify(err));
    }
  }

  private async loadTreeDir(dirUri: string, depth: number) {
    try {
      this.treeNodes = await loadTreeRoot(this.treeNodes, dirUri, depth);
      this.updateWorkspaceExplorer();
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'listFile failed: %{public}s', JSON.stringify(err));
    }
  }

  private async toggleTreeDir(index: number) {
    this.treeNodes = await toggleExplorerDirectory(this.treeNodes, index);
    this.updateWorkspaceExplorer();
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
      this.openFiles.push(await loadOpenFile(node.uri, node.name));
      this.openFiles = [...this.openFiles];
      this.switchTab(this.openFiles.length - 1);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Open from tree failed: %{public}s', JSON.stringify(err));
    }
  }

  // ---------- tab management ----------

  private switchTab(index: number) {
    const state = this.buildSessionState();
    if (!switchToTab(state, index)) {
      return;
    }
    this.applySessionState(state);
    this.updateWorkspaceTabs();
    this.updateEditorContent();
  }

  private requestCloseTab(index: number) {
    if (index < 0 || index >= this.openFiles.length) {
      return;
    }
    if (this.openFiles[index].isModified) {
      showUnsavedTabDialog(
        this.openFiles[index].name,
        (): void => this.closeTab(index),
        (): void => {
          this.saveFileAt(index).then((): void => this.closeTab(index));
        }
      );
    } else {
      this.closeTab(index);
    }
  }

  private closeTab(index: number) {
    const state = this.buildSessionState();
    if (!closeTabInSession(state, index)) {
      return;
    }
    this.applySessionState(state);
    if (this.openFiles.length === 0) {
      this.activeTabIndex = -1;
      this.currentContent = '';
      this.updateWorkspaceTabs();
      this.updateEditorContent();
    } else {
      this.updateWorkspaceTabs();
      this.updateEditorContent();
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
        saveDocument(f.uri, content);
        f.isModified = false;
        this.openFiles = [...this.openFiles];
        this.updateWorkspaceTabs();
      } else {
        const savedUri = await saveDocumentAs(f.name || 'document.md', content);
        if (savedUri) {
          f.uri = savedUri;
          f.name = getFileName(savedUri);
          f.content = content;
          f.isModified = false;
          this.openFiles = [...this.openFiles];
          this.updateWorkspaceTabs();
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
      const savedUri = await saveDocumentAs(f.name || 'document.md', content);
      if (savedUri) {
        f.uri = savedUri;
        f.name = getFileName(savedUri);
        f.content = content;
        f.isModified = false;
        this.openFiles = [...this.openFiles];
        this.updateWorkspaceTabs();
        this.refreshTree();
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Save As failed: %{public}s', JSON.stringify(err));
    }
  }

  private async exportCurrentPdf() {
    if (this.activeTabIndex < 0 || this.activeTabIndex >= this.openFiles.length || !this.isEditorReady) {
      return;
    }

    const activeFile = this.openFiles[this.activeTabIndex];
    try {
      const context = getContext(this) as common.UIAbilityContext;
      await printCurrentWebViewAsPdf(this.editorController, context, activeFile.name, this.currentContent);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Export PDF failed: %{public}s', JSON.stringify(err));
    }
  }

  // ---------- new file ----------

  private newFile() {
    try {
      this.openFiles.push(createUntitledDocument(this.filesDir));
      this.openFiles = [...this.openFiles];
      this.switchTab(this.openFiles.length - 1);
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
    return getDirectoryForNode(node);
  }

  private showTreeContextMenu(index: number) {
    this.applyTreeContextState(showTreeContextState(index, this.ctxMenuX, this.ctxMenuY));
  }

  private closeCtxMenu() {
    this.applyTreeContextState(closeTreeContextState());
  }

  private confirmDeleteNode(index: number) {
    const node = this.treeNodes[index];
    if (!node) return;
    showDeleteNodeDialog(node.name, node.isDir, (): void => this.doDeleteNode(index));
  }

  private doDeleteNode(index: number) {
    try {
      const result: ExplorerDeleteResult = deleteExplorerNode(this.treeNodes, index);
      if (!result.deletedPath) {
        return;
      }
      if (result.isDir) {
        this.closeTabsForPathPrefix(result.deletedPath);
      } else {
        this.closeTabsForPath(result.deletedPath);
      }
      this.treeNodes = result.treeNodes;
      this.updateWorkspaceExplorer();
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Delete failed: %{public}s', JSON.stringify(err));
    }
  }

  private closeTabsForPath(path: string) {
    const state = this.buildSessionState();
    if (!removeTabsByPath(state, path)) {
      return;
    }
    normalizeActiveTab(state);
    this.applySessionState(state);
    this.fixActiveTab();
    this.updateWorkspaceTabs();
  }

  private closeTabsForPathPrefix(pathPrefix: string) {
    const state = this.buildSessionState();
    if (!removeTabsByPathPrefix(state, pathPrefix)) {
      return;
    }
    normalizeActiveTab(state);
    this.applySessionState(state);
    this.fixActiveTab();
    this.updateWorkspaceTabs();
  }

  private fixActiveTab() {
    const state = this.buildSessionState();
    normalizeActiveTab(state);
    this.applySessionState(state);
    if (this.openFiles.length === 0) {
      this.activeTabIndex = -1;
      this.currentContent = '';
      this.updateEditorContent();
    } else {
      this.updateEditorContent();
    }
  }

  private newFileInDir(dirPath: string) {
    try {
      createFileInDirectory(dirPath);
      this.refreshTree();
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'New file in dir failed: %{public}s', JSON.stringify(err));
    }
  }

  private newFolderInDir(dirPath: string) {
    try {
      createFolderInDirectory(dirPath);
      this.refreshTree();
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'New folder failed: %{public}s', JSON.stringify(err));
    }
  }

  private copyNode(index: number) {
    const node = this.treeNodes[index];
    if (!node) return;
    this.clipboard.path = node.uri;
    this.clipboard.name = node.name;
    this.clipboard.isDir = node.isDir;
    this.updateWorkspaceExplorer();
    this.closeCtxMenu();
  }

  private pasteNode(index: number) {
    if (!this.clipboard.path) return;
    const node = this.treeNodes[index];
    if (!node) return;
    try {
      if (pasteClipboardNode(node, this.clipboard)) {
        this.refreshTree();
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Paste failed: %{public}s', JSON.stringify(err));
    }
    this.closeCtxMenu();
  }

  // ---------- VS Code menu builders ----------

  @Builder
  fileMenuBuilder() {
    FileMenuBuilder(
      this.c(),
      this.hoveredItem,
      (value: string) => { this.applyMenuState(createHoveredMenuState(this.openMenu, this.menuOffsetX, value)); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); this.newFile(); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); this.openFilePicker(); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); this.openFolder(); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); this.saveCurrentFile(); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); this.saveAsCurrentFile(); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); this.exportCurrentPdf(); }
    )
  }

  @Builder
  editMenuBuilder() {
    EditMenuBuilder(
      this.c(),
      this.hoveredItem,
      (value: string) => { this.applyMenuState(createHoveredMenuState(this.openMenu, this.menuOffsetX, value)); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); }
    )
  }

  @Builder
  viewMenuBuilder() {
    ViewMenuBuilder(
      this.c(),
      this.hoveredItem,
      (value: string) => { this.applyMenuState(createHoveredMenuState(this.openMenu, this.menuOffsetX, value)); },
      () => {
        this.applyMenuState(createClearedMenuState(this.menuOffsetX));
        this.setTreeVisibleWithTransition(!this.treeVisible);
      },
      () => {
        this.applyMenuState(createClearedMenuState(this.menuOffsetX));
        this.previewCollapsed = !this.previewCollapsed;
        this.updateWorkspaceLayout();
      },
      () => {
        this.applyMenuState(createClearedMenuState(this.menuOffsetX));
        this.switchTheme(this.currentTheme === 'light' ? 'dark' : 'light');
      }
    )
  }

  @Builder
  helpMenuBuilder() {
    HelpMenuBuilder(
      this.c(),
      this.hoveredItem,
      (value: string) => { this.applyMenuState(createHoveredMenuState(this.openMenu, this.menuOffsetX, value)); },
      () => {
        this.applyMenuState(createClearedMenuState(this.menuOffsetX));
        showAboutDialog();
      }
    )
  }

  @Builder
  treeContextMenuBuilder() {
    TreeContextMenuBuilder(
      this.c(),
      this.getMenuShadow(),
      this.hoveredItem,
      (value: string) => { this.applyMenuState(createHoveredMenuState(this.openMenu, this.menuOffsetX, value)); },
      this.ctxMenuIndex >= 0 && this.ctxMenuIndex < this.treeNodes.length && this.treeNodes[this.ctxMenuIndex].isDir,
      this.clipboard.path !== '',
      () => {
        const dirPath = this.getDirForNode(this.treeNodes[this.ctxMenuIndex]);
        this.closeCtxMenu();
        this.newFileInDir(dirPath);
      },
      () => {
        const dirPath = this.getDirForNode(this.treeNodes[this.ctxMenuIndex]);
        this.closeCtxMenu();
        this.newFolderInDir(dirPath);
      },
      () => { this.copyNode(this.ctxMenuIndex); },
      () => { this.pasteNode(this.ctxMenuIndex); },
      () => {
        const idx = this.ctxMenuIndex;
        this.closeCtxMenu();
        this.confirmDeleteNode(idx);
      }
    )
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
            this.applyMenuState(toggleTopMenuState(this.openMenu, 'file', this.fileMenuX));
          })
          .onHover((isHover: boolean) => {
            if (isHover && this.openMenu !== '' && this.openMenu !== 'file') {
              this.applyMenuState(hoverSwitchTopMenuState(this.openMenu, 'file', this.fileMenuX));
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
            this.applyMenuState(toggleTopMenuState(this.openMenu, 'edit', this.editMenuX));
          })
          .onHover((isHover: boolean) => {
            if (isHover && this.openMenu !== '' && this.openMenu !== 'edit') {
              this.applyMenuState(hoverSwitchTopMenuState(this.openMenu, 'edit', this.editMenuX));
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
            this.applyMenuState(toggleTopMenuState(this.openMenu, 'view', this.viewMenuX));
          })
          .onHover((isHover: boolean) => {
            if (isHover && this.openMenu !== '' && this.openMenu !== 'view') {
              this.applyMenuState(hoverSwitchTopMenuState(this.openMenu, 'view', this.viewMenuX));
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
            this.applyMenuState(toggleTopMenuState(this.openMenu, 'help', this.helpMenuX));
          })
          .onHover((isHover: boolean) => {
            if (isHover && this.openMenu !== '' && this.openMenu !== 'help') {
              this.applyMenuState(hoverSwitchTopMenuState(this.openMenu, 'help', this.helpMenuX));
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
              .fontColor(this.treeVisible ? this.c().foreground : this.c().secondary)
          }
          .width(48)
          .height(48)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .borderWidth({ left: 2 })
          .borderColor(this.treeVisible ? this.c().accent : Color.Transparent)
          .onClick(() => {
            this.setTreeVisibleWithTransition(!this.treeVisible);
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

        // --- Editor Group ---
        Column() {
          // Workspace
          Stack() {
            Web({ src: $rawfile('workspace.html'), controller: this.editorController })
              .width('100%')
              .height('100%')
              .javaScriptAccess(true)
              .domStorageAccess(true)
              .fileAccess(true)
              .onConsole((event) => {
                const msg = event.message.getMessage();
                const idx = msg.indexOf('MDKIT_WORKSPACE:');
                if (idx < 0) return false;
                const data = msg.substring(idx + 16);
                if (data === 'ready') {
                  this.editorBooting = false;
                  return true;
                }
                const colonIdx = data.indexOf(':');
                if (colonIdx < 0) return true;
                const type = data.substring(0, colonIdx);
                const payload = data.substring(colonIdx + 1);
                if (type === 'change') {
                  const value = decodeURIComponent(payload);
                  this.currentContent = value;
                  if (this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length) {
                    this.openFiles[this.activeTabIndex].content = value;
                    this.openFiles[this.activeTabIndex].isModified = true;
                    this.openFiles = [...this.openFiles];
                    this.updateWorkspaceTabs();
                  }
                  return true;
                }
                if (type === 'tab-switch') {
                  const nextIndex = parseInt(payload, 10);
                  if (!isNaN(nextIndex)) {
                    this.switchTab(nextIndex);
                  }
                  return true;
                }
                if (type === 'tab-close') {
                  const closeIndex = parseInt(payload, 10);
                  if (!isNaN(closeIndex)) {
                    this.requestCloseTab(closeIndex);
                  }
                  return true;
                }
                if (type === 'preview-toggle') {
                  this.previewCollapsed = !this.previewCollapsed;
                  this.updateWorkspaceLayout();
                  return true;
                }
                if (type === 'split') {
                  const weight = parseFloat(payload);
                  if (!isNaN(weight)) {
                    this.editorWeight = Math.round(Math.max(15, Math.min(85, weight)));
                  }
                  return true;
                }
                if (type === 'tree-open') {
                  const index = parseInt(payload, 10);
                  if (!isNaN(index)) {
                    this.openFileFromTree(index);
                  }
                  return true;
                }
                if (type === 'tree-toggle') {
                  const index = parseInt(payload, 10);
                  if (!isNaN(index)) {
                    this.toggleTreeDir(index);
                  }
                  return true;
                }
                if (type === 'tree-width') {
                  const width = parseFloat(payload);
                  if (!isNaN(width)) {
                    this.treeWidth = Math.round(Math.max(0, Math.min(560, width)));
                  }
                  return true;
                }
                if (type === 'tree-visibility') {
                  this.treeVisible = payload === 'show';
                  this.updateWorkspaceExplorer();
                  return true;
                }
                if (type === 'tree-context') {
                  const parts = payload.split(',');
                  if (parts.length >= 3) {
                    const index = parseInt(parts[0], 10);
                    const x = parseFloat(parts[1]);
                    const y = parseFloat(parts[2]);
                    if (!isNaN(index)) {
                      this.ctxMenuX = 48 + Math.max(0, x);
                      this.ctxMenuY = 32 + Math.max(0, y);
                      this.showTreeContextMenu(index);
                    }
                  }
                  return true;
                }
                return true;
              })
              .onPageEnd(() => {
                this.isEditorReady = true;
                this.updateWorkspaceTabs();
                this.updateEditorContent();
                this.updateEditorTheme(this.currentTheme);
                this.updateWorkspaceLayout();
                this.updateWorkspaceZoom();
                this.updateWorkspaceExplorer();
              })

            if (this.editorBooting) {
              Column() {
                Text('Loading workspace...')
                  .fontSize(14)
                  .fontColor(this.c().secondary)
                Text(this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length ? this.openFiles[this.activeTabIndex].name : 'Preparing file')
                  .fontSize(12)
                  .fontColor(this.c().secondary)
                  .margin({ top: 6 })
              }
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
              .width('100%')
              .height('100%')
              .backgroundColor(this.c().editor)
              .hitTestBehavior(HitTestMode.None)
            }

            if (!this.editorBooting && (this.activeTabIndex < 0 || this.activeTabIndex >= this.openFiles.length)) {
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
              .backgroundColor(Color.Transparent)
              .hitTestBehavior(HitTestMode.None)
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

      // ===== Status Bar =====
      Row() {
        Text('\u2630 Markdown')
          .fontSize(12)
          .fontColor(Color.White)
          .padding({ left: 10 })

        Blank()

        Row() {
          Text('-')
            .fontSize(12)
            .fontColor(Color.White)
            .width(18)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.adjustWorkspaceZoom(-4);
            })

          Text(`Zoom ${this.workspaceZoom}%`)
            .fontSize(12)
            .fontColor(Color.White)
            .padding({ left: 4, right: 4 })
            .onClick(() => {
              this.resetWorkspaceZoom();
            })

          Text('+')
            .fontSize(12)
            .fontColor(Color.White)
            .width(18)
            .textAlign(TextAlign.Center)
            .onClick(() => {
              this.adjustWorkspaceZoom(4);
            })
        }
        .height('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ right: 10 })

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
        .onClick(() => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); })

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
