import { webview } from '@kit.ArkWeb';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';
import {
  DOMAIN,
  LEGACY_WELCOME_CONTENT,
  PREVIOUS_WELCOME_CONTENT,
  TAG,
  WELCOME_CONTENT
} from '../constants/editor-constants';
import { dirFromUri, getFileName } from '../helpers/path-helpers';
import {
  EditorSessionState,
  ExplorerDeleteResult,
  OpenFile,
  RecentFileItem,
  TreeClipboardState,
  TreeNode,
  WorkspacePreferencesState
} from '../models/editor-models';
import { FileAccessUiConfig, RuntimeDeviceType } from '../models/device-file-access-models';
import { ImportedFileLink } from '../models/imported-file-models';
import { ColorScheme, MenuOverlayState, MenuPosition, MenuShadow, TreeContextOverlayState } from '../models/ui-models';
import { NewFileTemplateOption } from '../models/new-file-models';
import { WorkspaceConsoleMessage } from '../models/workspace-message-models';
import {
  PDF_EXPORT_DEFAULT_FONT_SIZE,
  PDF_EXPORT_DEFAULT_LINE_HEIGHT,
  PDF_EXPORT_DEFAULT_MARGIN_HORIZONTAL,
  PDF_EXPORT_DEFAULT_MARGIN_VERTICAL,
  PdfExportPreset
} from '../models/pdf-export-models';
import {
  EditMenuBuilder,
  FileMenuBuilder,
  HelpMenuBuilder,
  ViewMenuBuilder
} from '../builders/menu-builders';
import { FileSavingHelpPanel } from '../builders/file-saving-help-panel.builder';
import { FileModeNoticePanel } from '../builders/file-mode-notice-panel.builder';
import { NewFilePanel } from '../builders/new-file-panel.builder';
import {
  WorkspaceSearchOverlayBuilder
} from '../builders/workspace-overlays.builder';
import { TreeContextMenuBuilder } from '../builders/tree-context-menu.builder';
import { SettingsPanel } from '../builders/settings-panel.builder';
import {
  createTextFile,
  pathExists,
  readTextSync
} from '../services/file-service';
import {
  printCurrentWebViewAsPdf
} from '../services/export-service';
import {
  adjustEditorFontSize as calculateEditorFontSize,
  adjustEditorLineHeight as calculateEditorLineHeight,
  adjustPdfFontSize as calculatePdfFontSize,
  adjustPdfLineHeight as calculatePdfLineHeight,
  adjustPdfMarginHorizontal as calculatePdfMarginHorizontal,
  adjustPdfMarginVertical as calculatePdfMarginVertical,
  adjustWorkspaceZoom as calculateWorkspaceZoom,
  areEditorTypographySettingsEqual,
  arePdfExportSettingsEqual,
  createPdfExportSettings,
  EditorTypographySettings,
  getDefaultEditorTypography,
  getDefaultPdfExportSettings,
  getDefaultWorkspaceZoom,
  getPdfExportSettingsFromPreset,
  PdfExportSettings
} from '../services/preferences-adjustment-service';
import { parseWorkspaceConsoleMessage } from '../services/workspace-message-service';
import {
  loadWorkspacePreferences,
  rememberRecentFile,
  saveWorkspacePreferences
} from '../services/preferences-service';
import {
  handleWorkspaceShortcut,
  WorkspaceShortcutHandlers
} from '../services/keyboard-shortcuts-service';
import {
  createClearedSearchStatus,
  createSearchCommand,
  parseSearchStatusPayload
} from '../services/search-service';
import {
  cloneWorkspacePreferencesState,
  createWorkspacePreferencesState
} from '../services/workspace-preferences-mapper-service';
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
  showSaveBackToOriginalFailedDialog,
  showUnsavedTabDialog
} from '../services/dialog-service';
import { resolveRuntimeDeviceType } from '../services/device-mode-service';
import { getFileAccessUiConfig } from '../services/file-access-ui-config-service';
import {
  getImportedWorkspaceDir,
  importExternalFileToWorkspace,
  saveImportedFileBackToOriginal
} from '../services/imported-file-service';
import {
  requestTabClose,
  TabCloseRequestHandlers
} from '../services/tab-close-service';
import {
  createFolderInDirectory,
  deleteExplorerNode,
  loadTreeRootSync,
  pasteClipboardNode,
  toggleExplorerDirectory
} from '../services/explorer-actions-service';
import { createSectionedExplorerTree } from '../services/explorer-section-service';
import { buildExplorerTreeWithExternalFiles } from '../services/explorer-tree-sync-service';
import { expandImportedRootForMobile } from '../services/mobile-explorer-tree-service';
import {
  closeImportCopyNoticeState,
  getActiveFileOriginStatus as resolveActiveFileOriginStatus,
  getCurrentFileMenuSaveLabel as resolveCurrentFileMenuSaveLabel,
  getCurrentFileMenuSecondarySaveLabel as resolveCurrentFileMenuSecondarySaveLabel,
  getCurrentFileMenuSecondarySaveShortcut as resolveCurrentFileMenuSecondarySaveShortcut,
  openImportCopyNoticeState,
  shouldShowFileModeNotice,
  shouldUseImportedCopyActions as resolveShouldUseImportedCopyActions,
  toggleNoticePreference
} from '../services/mobile/mobile-file-access-ui-service';
import {
  applyFileOriginMetadata,
  rememberImportedCopyLink,
  removeImportedCopyLink,
  removeImportedCopyLinksByPrefix
} from '../services/mobile/mobile-imported-copy-service';
import {
  rememberMobileExplorerFile,
  removeMobileExplorerFileByUri,
  syncMobileExplorerWithOpenFiles
} from '../services/mobile/mobile-explorer-sync-service';
import { getMobileDeleteNodeDetailMessage } from '../services/mobile/mobile-explorer-delete-ui-service';
import { getNewFileTemplateOptions } from '../services/new-file-template-service';
import {
  closeTreeContextState,
  createClearedMenuState,
  createHoveredMenuState,
  hoverSwitchTopMenuState,
  showTreeContextState,
  toggleTopMenuState
} from '../services/menu-state-service';
import {
  appendAndActivateOpenFile,
  closeTabInSession,
  findOpenFileIndex,
  getFileContentForSave,
  markOpenFileSaved,
  removeTabsForExplorerDelete,
  switchToTab,
  updateOpenFileAfterSaveAs
} from '../services/session-service';
import { getColorScheme, populateDarkScheme, populateLightScheme } from '../services/theme-service';
import { getDirectoryForNode } from '../services/tree-service';
import {
  syncWorkspaceContent,
  syncWorkspaceEditorPreferences,
  syncWorkspaceExplorer,
  syncWorkspaceLayout,
  syncWorkspaceSearchCommand,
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
  @State editorFontSize: number = 14;
  @State editorLineHeight: number = 22;
  @State pdfMarginVertical: number = PDF_EXPORT_DEFAULT_MARGIN_VERTICAL;
  @State pdfMarginHorizontal: number = PDF_EXPORT_DEFAULT_MARGIN_HORIZONTAL;
  @State pdfFontSize: number = PDF_EXPORT_DEFAULT_FONT_SIZE;
  @State pdfLineHeight: number = PDF_EXPORT_DEFAULT_LINE_HEIGHT;

  // File tree
  @State treeNodes: TreeNode[] = [];
  @State folderName: string = '';
  @State recentFiles: RecentFileItem[] = [];
  @State explorerFiles: string[] = [];
  @State importedFileLinks: ImportedFileLink[] = [];
  @State skipFirstLaunchFileModeNotice: boolean = false;
  @State skipImportCopyNotice: boolean = false;
  @State showFileModeNotice: boolean = false;
  @State showImportCopyNotice: boolean = false;
  @State runtimeDeviceType: RuntimeDeviceType = RuntimeDeviceType.PHONE;
  @State fileAccessUi: FileAccessUiConfig = getFileAccessUiConfig(RuntimeDeviceType.PHONE);
  @State pendingImportUris: string[] = [];
  @State fileSavingHelpVisible: boolean = false;

  // Activity bar
  @State activeActivity: string = 'explorer';

  // Menu
  @State openMenu: string = '';
  @State hoveredItem: string = '';
  @State fileRecentMenuOpen: boolean = false;
  @State menuOffsetX: number = 0;
  @State settingsVisible: boolean = false;
  @State searchVisible: boolean = false;
  @State newFilePanelVisible: boolean = false;
  @State newFileTargetDir: string = '';
  @State searchQuery: string = '';
  @State searchReplaceText: string = '';
  @State searchMatchCount: number = 0;
  @State searchMatchIndex: number = -1;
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
  private readonly newFileOptions: NewFileTemplateOption[] = getNewFileTemplateOptions();

  // VS Code color system
  private readonly COLORS_DARK: ColorScheme = new ColorScheme();
  private readonly COLORS_LIGHT: ColorScheme = new ColorScheme();

  aboutToAppear() {
    populateDarkScheme(this.COLORS_DARK);
    populateLightScheme(this.COLORS_LIGHT);

    this.activeActivity = 'explorer';
    this.resolveRuntimeDevice();
    this.loadSavedWorkspacePreferences();
    this.maybeShowFileModeNotice();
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
      this.persistWorkspacePreferences();
    });
  }

  private showExplorerFromActivity(): void {
    if (this.treeNodes.length === 0 && this.filesDir) {
      this.rebuildExplorerTree();
      this.updateWorkspaceExplorer();
    }
    this.treeVisible = true;
    this.activeActivity = 'explorer';
    this.updateWorkspaceExplorer();
    this.persistWorkspacePreferences();
  }

  private toggleExplorerFromActivity(): void {
    if (this.treeVisible) {
      this.setTreeVisibleWithTransition(false);
      return;
    }
    this.showExplorerFromActivity();
  }

  // ---------- lifecycle ----------

  private initWelcomeFile() {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      this.filesDir = context.filesDir;
      this.migrateExplorerFilesForCurrentDevice();
      const welcomePath = this.filesDir + '/welcome.md';

      // Ensure welcome.md exists, and upgrade only untouched built-in templates.
      if (!pathExists(welcomePath)) {
        createTextFile(welcomePath, WELCOME_CONTENT);
      } else {
        const existingContent = readTextSync(welcomePath);
        if (existingContent === LEGACY_WELCOME_CONTENT || existingContent === PREVIOUS_WELCOME_CONTENT) {
          createTextFile(welcomePath, WELCOME_CONTENT);
        }
      }

      const content = readTextSync(welcomePath);
      const f = new OpenFile();
      f.name = 'welcome.md';
      f.uri = welcomePath;
      f.content = content;
      f.isModified = false;
      this.applyImportedMetadata(f);
      this.openFiles = [f];
      this.activeTabIndex = 0;
      this.currentContent = content;
      this.folderName = 'MarkFlow Files';
      this.rebuildExplorerTree();
      this.syncExplorerWithOpenFiles();
      this.treeVisible = true;
      this.refreshActiveWorkspaceView();
      this.updateWorkspaceExplorer();
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Init welcome failed: %{public}s', JSON.stringify(err));
      this.currentContent = WELCOME_CONTENT;
    }
  }

  private migrateExplorerFilesForCurrentDevice(): void {
    if (this.runtimeDeviceType === RuntimeDeviceType.TWO_IN_ONE || !this.filesDir) {
      return;
    }
    const next = this.explorerFiles.filter((uri: string) => uri.startsWith(this.filesDir + '/'));
    if (next.length === this.explorerFiles.length) {
      return;
    }
    this.explorerFiles = next;
    this.persistWorkspacePreferences();
  }

  // ---------- helpers ----------

  private updateEditorContent() {
    syncWorkspaceContent(this.editorController, this.isEditorReady, this.currentContent);
  }

  private updateEditorTheme(theme: string) {
    syncWorkspaceTheme(this.editorController, this.isEditorReady, theme);
  }

  private updateWorkspaceLayout() {
    syncWorkspaceLayout(
      this.editorController,
      this.isEditorReady,
      this.editorWeight,
      this.previewCollapsed || !this.isMarkdownPreviewAvailable()
    );
  }

  private updateWorkspaceTabs() {
    syncWorkspaceTabs(
      this.editorController,
      this.isEditorReady,
      this.openFiles,
      this.activeTabIndex,
      this.runtimeDeviceType
    );
  }

  private updateWorkspaceZoom() {
    syncWorkspaceZoom(this.editorController, this.isEditorReady, this.workspaceZoom);
  }

  private updateWorkspaceEditorPreferences() {
    syncWorkspaceEditorPreferences(this.editorController, this.isEditorReady, this.editorFontSize, this.editorLineHeight);
  }

  private updateWorkspaceExplorer() {
    const sectionedTree = this.shouldUseSectionedExplorer() ?
      createSectionedExplorerTree(this.treeNodes, this.filesDir) :
      [...this.treeNodes];
    const activeFileUri = this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length ?
      this.openFiles[this.activeTabIndex].uri :
      '';
    syncWorkspaceExplorer(
      this.editorController,
      this.isEditorReady,
      this.folderName,
      this.treeVisible,
      this.treeWidth,
      this.shouldUseSectionedExplorer(),
      activeFileUri,
      sectionedTree,
      this.clipboard.path !== ''
    );
  }

  private getAbilityContext(): common.UIAbilityContext {
    return getContext(this) as common.UIAbilityContext;
  }

  private buildWorkspacePreferencesState(): WorkspacePreferencesState {
    return createWorkspacePreferencesState(
      this.currentTheme,
      this.treeVisible,
      this.treeWidth,
      this.previewCollapsed,
      this.editorWeight,
      this.workspaceZoom,
      this.editorFontSize,
      this.editorLineHeight,
      this.pdfMarginVertical,
      this.pdfMarginHorizontal,
      this.pdfFontSize,
      this.pdfLineHeight,
      this.recentFiles,
      this.explorerFiles,
      this.importedFileLinks,
      '',
      '',
      [],
      this.skipFirstLaunchFileModeNotice,
      this.skipImportCopyNotice
    );
  }

  private shouldUseSectionedExplorer(): boolean {
    return this.runtimeDeviceType !== RuntimeDeviceType.TWO_IN_ONE;
  }

  private loadSavedWorkspacePreferences(): void {
    this.applyWorkspacePreferencesState(loadWorkspacePreferences(this.getAbilityContext()));
  }

  private applyWorkspacePreferencesState(source: WorkspacePreferencesState): void {
    const state = cloneWorkspacePreferencesState(source);
    this.currentTheme = state.currentTheme;
    this.treeVisible = state.treeVisible;
    this.treeWidth = state.treeWidth;
    this.previewCollapsed = state.previewCollapsed;
    this.editorWeight = state.editorWeight;
    this.workspaceZoom = state.workspaceZoom;
    this.editorFontSize = state.editorFontSize;
    this.editorLineHeight = state.editorLineHeight;
    this.pdfMarginVertical = state.pdfMarginVertical;
    this.pdfMarginHorizontal = state.pdfMarginHorizontal;
    this.pdfFontSize = state.pdfFontSize;
    this.pdfLineHeight = state.pdfLineHeight;
    this.recentFiles = [...state.recentFiles];
    this.explorerFiles = [...state.explorerFiles];
    this.importedFileLinks = [...state.importedFileLinks];
    this.skipFirstLaunchFileModeNotice = state.skipFirstLaunchFileModeNotice;
    this.skipImportCopyNotice = state.skipImportCopyNotice;
  }

  private persistWorkspacePreferences(): void {
    saveWorkspacePreferences(this.getAbilityContext(), this.buildWorkspacePreferencesState());
  }

  private resolveRuntimeDevice(): void {
    this.runtimeDeviceType = resolveRuntimeDeviceType();
    this.fileAccessUi = getFileAccessUiConfig(this.runtimeDeviceType);
  }

  private maybeShowFileModeNotice(): void {
    this.showFileModeNotice = shouldShowFileModeNotice(this.skipFirstLaunchFileModeNotice);
  }

  private toggleSkipFileModeNotice(): void {
    this.skipFirstLaunchFileModeNotice = toggleNoticePreference(this.skipFirstLaunchFileModeNotice);
  }

  private dismissFileModeNotice(): void {
    this.showFileModeNotice = false;
    this.persistWorkspacePreferences();
  }

  private openImportCopyNotice(uris: string[]): void {
    const state = openImportCopyNoticeState(uris);
    this.pendingImportUris = state.pendingImportUris;
    this.showImportCopyNotice = state.showImportCopyNotice;
  }

  private closeImportCopyNotice(): void {
    const state = closeImportCopyNoticeState();
    this.showImportCopyNotice = state.showImportCopyNotice;
    this.pendingImportUris = state.pendingImportUris;
  }

  private toggleSkipImportCopyNotice(): void {
    this.skipImportCopyNotice = toggleNoticePreference(this.skipImportCopyNotice);
  }

  private rememberImportedFileLink(copyUri: string, sourceUri: string, sourceName: string): void {
    this.importedFileLinks = rememberImportedCopyLink(this.importedFileLinks, copyUri, sourceUri, sourceName);
    this.persistWorkspacePreferences();
  }

  private removeImportedFileLink(copyUri: string): void {
    const next = removeImportedCopyLink(this.importedFileLinks, copyUri);
    if (next.length === this.importedFileLinks.length) {
      return;
    }
    this.importedFileLinks = next;
    this.persistWorkspacePreferences();
  }

  private removeImportedFileLinksByPrefix(copyPathPrefix: string): void {
    const next = removeImportedCopyLinksByPrefix(this.importedFileLinks, copyPathPrefix);
    if (next.length === this.importedFileLinks.length) {
      return;
    }
    this.importedFileLinks = next;
    this.persistWorkspacePreferences();
  }

  private applyImportedMetadata(file: OpenFile): OpenFile {
    return applyFileOriginMetadata(file, this.importedFileLinks, this.runtimeDeviceType, this.filesDir);
  }

  private rememberFile(file: OpenFile): void {
    this.recentFiles = rememberRecentFile(this.recentFiles, file);
    this.persistWorkspacePreferences();
  }

  private adjustWorkspaceZoom(delta: number) {
    const nextZoom = calculateWorkspaceZoom(this.workspaceZoom, delta);
    if (nextZoom === this.workspaceZoom) {
      return;
    }
    this.workspaceZoom = nextZoom;
    this.updateWorkspaceZoom();
    this.persistWorkspacePreferences();
  }

  private resetWorkspaceZoom() {
    const nextZoom = getDefaultWorkspaceZoom();
    if (this.workspaceZoom === nextZoom) {
      return;
    }
    this.workspaceZoom = nextZoom;
    this.updateWorkspaceZoom();
    this.persistWorkspacePreferences();
  }

  private applyEditorTypographySettings(settings: EditorTypographySettings) {
    if (areEditorTypographySettingsEqual(settings, this.editorFontSize, this.editorLineHeight)) {
      return;
    }
    this.editorFontSize = settings.fontSize;
    this.editorLineHeight = settings.lineHeight;
    this.updateWorkspaceEditorPreferences();
    this.persistWorkspacePreferences();
  }

  private adjustEditorFontSize(delta: number) {
    this.applyEditorTypographySettings(calculateEditorFontSize(this.editorFontSize, this.editorLineHeight, delta));
  }

  private adjustEditorLineHeight(delta: number) {
    this.applyEditorTypographySettings(calculateEditorLineHeight(this.editorFontSize, this.editorLineHeight, delta));
  }

  private resetEditorTypography() {
    this.applyEditorTypographySettings(getDefaultEditorTypography());
  }

  private getCurrentPdfExportSettings(): PdfExportSettings {
    return createPdfExportSettings(
      this.pdfMarginVertical,
      this.pdfMarginHorizontal,
      this.pdfFontSize,
      this.pdfLineHeight
    );
  }

  private applyPdfExportSettings(settings: PdfExportSettings) {
    if (
      arePdfExportSettingsEqual(
        settings,
        this.pdfMarginVertical,
        this.pdfMarginHorizontal,
        this.pdfFontSize,
        this.pdfLineHeight
      )
    ) {
      return;
    }
    this.pdfMarginVertical = settings.marginVertical;
    this.pdfMarginHorizontal = settings.marginHorizontal;
    this.pdfFontSize = settings.fontSize;
    this.pdfLineHeight = settings.lineHeight;
    this.persistWorkspacePreferences();
  }

  private adjustPdfMarginVertical(delta: number) {
    this.applyPdfExportSettings(calculatePdfMarginVertical(this.getCurrentPdfExportSettings(), delta));
  }

  private adjustPdfMarginHorizontal(delta: number) {
    this.applyPdfExportSettings(calculatePdfMarginHorizontal(this.getCurrentPdfExportSettings(), delta));
  }

  private adjustPdfFontSize(delta: number) {
    this.applyPdfExportSettings(calculatePdfFontSize(this.getCurrentPdfExportSettings(), delta));
  }

  private adjustPdfLineHeight(delta: number) {
    this.applyPdfExportSettings(calculatePdfLineHeight(this.getCurrentPdfExportSettings(), delta));
  }

  private resetPdfExportSettings() {
    this.applyPdfExportSettings(getDefaultPdfExportSettings());
  }

  private applyPdfExportPreset(preset: PdfExportPreset) {
    this.applyPdfExportSettings(getPdfExportSettingsFromPreset(preset));
  }

  private openSettings() {
    this.settingsVisible = true;
    this.openMenu = '';
    this.hoveredItem = '';
  }

  private openNewFilePanel(targetDir: string): void {
    this.newFileTargetDir = targetDir || this.filesDir;
    this.newFilePanelVisible = true;
    this.openMenu = '';
    this.hoveredItem = '';
  }

  private closeNewFilePanel(): void {
    this.newFilePanelVisible = false;
    this.newFileTargetDir = '';
  }

  private openFileSavingHelpPanel(): void {
    this.fileSavingHelpVisible = true;
  }

  private closeFileSavingHelpPanel(): void {
    this.fileSavingHelpVisible = false;
  }

  private rebuildExplorerTree(): void {
    if (!this.filesDir) {
      return;
    }
    const rootNodes = loadTreeRootSync([], this.filesDir, 0);
    const mergedTree = buildExplorerTreeWithExternalFiles(rootNodes, this.explorerFiles, this.filesDir);
    this.treeNodes = this.shouldUseSectionedExplorer() ? expandImportedRootForMobile(mergedTree) : mergedTree;
    this.folderName = 'MarkFlow Files';
  }

  private closeSettings() {
    this.settingsVisible = false;
  }

  private getActiveFileName(): string {
    return this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length ?
      this.openFiles[this.activeTabIndex].name : '';
  }

  private getActiveFileOriginStatus(): string {
    return resolveActiveFileOriginStatus(this.openFiles, this.activeTabIndex);
  }

  private shouldUseImportedCopyActions(): boolean {
    return resolveShouldUseImportedCopyActions(
      this.runtimeDeviceType,
      this.openFiles,
      this.activeTabIndex
    );
  }

  private getCurrentFileMenuSaveLabel(): string {
    return resolveCurrentFileMenuSaveLabel(
      this.fileAccessUi,
      this.runtimeDeviceType,
      this.openFiles,
      this.activeTabIndex
    );
  }

  private getCurrentFileMenuSecondarySaveLabel(): string {
    return resolveCurrentFileMenuSecondarySaveLabel(
      this.fileAccessUi,
      this.runtimeDeviceType,
      this.openFiles,
      this.activeTabIndex
    );
  }

  private getCurrentFileMenuSecondarySaveShortcut(): string {
    return resolveCurrentFileMenuSecondarySaveShortcut(
      this.fileAccessUi,
      this.runtimeDeviceType,
      this.openFiles,
      this.activeTabIndex
    );
  }

  private isMarkdownFileName(fileName: string): boolean {
    const lower = String(fileName || '').toLowerCase();
    return lower.endsWith('.md') || lower.endsWith('.markdown');
  }

  private isMarkdownPreviewAvailable(): boolean {
    if (this.activeTabIndex < 0 || this.activeTabIndex >= this.openFiles.length) {
      return false;
    }
    return this.isMarkdownFileName(this.openFiles[this.activeTabIndex].name);
  }

  private refreshActiveWorkspaceView(): void {
    this.updateWorkspaceTabs();
    this.updateEditorContent();
    this.updateWorkspaceLayout();
  }

  private handleTitleMenuClick(menuId: string, offsetX: number): void {
    this.applyMenuState(toggleTopMenuState(this.openMenu, menuId, offsetX));
  }

  private handleTitleMenuHoverSwitch(menuId: string, offsetX: number): void {
    this.applyMenuState(hoverSwitchTopMenuState(this.openMenu, menuId, offsetX));
  }

  private toggleSearchFromActivity(): void {
    if (this.searchVisible) {
      this.closeSearchPanel();
    } else {
      this.openSearchPanel();
    }
  }

  private toggleThemeFromStatusBar(): void {
    this.switchTheme(this.currentTheme === 'light' ? 'dark' : 'light');
  }

  private runSearchCommand(type: string, query?: string, replaceText?: string): void {
    const command = createSearchCommand(type, query, replaceText);
    syncWorkspaceSearchCommand(this.editorController, this.isEditorReady, JSON.stringify(command));
  }

  private openSearchPanel(): void {
    this.searchVisible = true;
    this.openMenu = '';
    this.hoveredItem = '';
    this.runSearchCommand('query', this.searchQuery);
  }

  private closeSearchPanel(): void {
    const status = createClearedSearchStatus();
    this.searchVisible = false;
    this.searchQuery = '';
    this.searchReplaceText = '';
    this.searchMatchCount = status.count;
    this.searchMatchIndex = status.index;
    this.runSearchCommand('clear');
  }

  private updateSearchQuery(value: string): void {
    this.searchQuery = value;
    this.runSearchCommand('query', value);
  }

  private updateSearchReplaceText(value: string): void {
    this.searchReplaceText = value;
    this.runSearchCommand('replaceText', undefined, value);
  }

  private applySearchStatus(payload: string): void {
    try {
      const status = parseSearchStatusPayload(payload);
      this.searchMatchCount = status.count;
      this.searchMatchIndex = status.index;
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'Search status parse failed: %{public}s', JSON.stringify(err));
    }
  }

  private hasActiveTab(): boolean {
    return this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length;
  }

  private closeTopMenuOverlay(): void {
    this.closeFileRecentMenu();
    this.applyMenuState(createClearedMenuState(this.menuOffsetX));
  }

  private togglePreviewPanel(): void {
    this.previewCollapsed = !this.previewCollapsed;
    this.updateWorkspaceLayout();
    this.persistWorkspacePreferences();
  }

  private buildShortcutHandlers(): WorkspaceShortcutHandlers {
    const handlers = new WorkspaceShortcutHandlers();
    handlers.hasActiveTab = (): boolean => this.hasActiveTab();
    handlers.isSearchVisible = (): boolean => this.searchVisible;
    handlers.isSettingsVisible = (): boolean => this.settingsVisible;
    handlers.isMenuOpen = (): boolean => this.openMenu !== '';
    handlers.isTreeContextVisible = (): boolean => this.ctxMenuVisible;
    handlers.onSave = (): void => { void this.saveCurrentFile(); };
    handlers.onSaveAs = (): void => { void this.saveFileAsAt(this.activeTabIndex); };
    handlers.onSaveToOriginal = (): void => { void this.saveCurrentFileToSecondaryTarget(); };
    handlers.onOpenFile = (): void => { void this.openFilePicker(); };
    handlers.onOpenSearch = (): void => { this.openSearchPanel(); };
    handlers.onOpenReplace = (): void => { this.openSearchPanel(); };
    handlers.onCloseActiveTab = (): void => { this.requestCloseTab(this.activeTabIndex); };
    handlers.onToggleExplorer = (): void => { this.toggleExplorerFromActivity(); };
    handlers.onTogglePreview = (): void => { this.togglePreviewPanel(); };
    handlers.onCloseSearch = (): void => { this.closeSearchPanel(); };
    handlers.onCloseSettings = (): void => { this.closeSettings(); };
    handlers.onCloseMenu = (): void => { this.closeTopMenuOverlay(); };
    handlers.onCloseTreeContext = (): void => { this.closeCtxMenu(); };
    return handlers;
  }

  private handleShortcutCommand(command: string): void {
    handleWorkspaceShortcut(command, this.buildShortcutHandlers());
  }

  private handleWorkspaceConsoleMessage(message: WorkspaceConsoleMessage): void {
    if (message.type === 'ready') {
      this.editorBooting = false;
    } else if (message.type === 'change') {
      this.currentContent = message.textValue;
      if (this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length) {
        this.openFiles[this.activeTabIndex].content = message.textValue;
        this.openFiles[this.activeTabIndex].isModified = true;
        if (this.openFiles[this.activeTabIndex].fileOrigin === 'imported-copy') {
          this.openFiles[this.activeTabIndex].originalSyncState = 'stale';
        }
        this.openFiles = [...this.openFiles];
        this.updateWorkspaceTabs();
      }
    } else if (message.type === 'tab-switch') {
      if (message.numericValue >= 0) {
        this.switchTab(message.numericValue);
      }
    } else if (message.type === 'tab-close') {
      if (message.numericValue >= 0) {
        this.requestCloseTab(message.numericValue);
      }
    } else if (message.type === 'preview-toggle') {
      this.previewCollapsed = !this.previewCollapsed;
      this.updateWorkspaceLayout();
      this.persistWorkspacePreferences();
    } else if (message.type === 'split') {
      if (message.numericValue >= 0) {
        this.editorWeight = message.numericValue;
        this.persistWorkspacePreferences();
      }
    } else if (message.type === 'tree-open') {
      if (message.numericValue >= 0) {
        this.openFileFromTree(message.numericValue);
      }
    } else if (message.type === 'tree-toggle') {
      if (message.numericValue >= 0) {
        this.toggleTreeDir(message.numericValue);
      }
    } else if (message.type === 'tree-width') {
      if (message.numericValue >= 0) {
        this.treeWidth = message.numericValue;
        this.persistWorkspacePreferences();
      }
    } else if (message.type === 'tree-visibility') {
      this.treeVisible = message.booleanValue;
      this.updateWorkspaceExplorer();
      this.persistWorkspacePreferences();
    } else if (message.type === 'tree-context') {
      if (message.treeContext.index >= 0) {
        this.ctxMenuX = 48 + message.treeContext.x;
        this.ctxMenuY = 32 + message.treeContext.y;
        this.showTreeContextMenu(message.treeContext.index);
      }
    } else if (message.type === 'shortcut') {
      this.handleShortcutCommand(message.textValue);
    } else if (message.type === 'search-status') {
      this.applySearchStatus(message.payload);
    }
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
    if (state.openMenu !== 'file') {
      this.fileRecentMenuOpen = false;
    } else if (state.hoveredItem !== 'file_recent_menu' && !state.hoveredItem.startsWith('file_recent_')) {
      this.fileRecentMenuOpen = false;
    }
  }

  private toggleFileRecentMenu(): void {
    this.fileRecentMenuOpen = !this.fileRecentMenuOpen;
    this.hoveredItem = 'file_recent_menu';
  }

  private showFileRecentMenu(): void {
    this.fileRecentMenuOpen = true;
    this.hoveredItem = 'file_recent_menu';
  }

  private closeFileRecentMenu(): void {
    this.fileRecentMenuOpen = false;
  }

  private applyTreeContextState(state: TreeContextOverlayState): void {
    this.ctxMenuVisible = state.visible;
    this.ctxMenuX = state.x;
    this.ctxMenuY = state.y;
    this.ctxMenuIndex = state.index;
    this.hoveredItem = state.hoveredItem;
  }

  private switchTheme(theme: string) {
    if (this.currentTheme === theme) {
      return;
    }
    this.updateEditorTheme(theme);
    if (this.themeCommitTimer >= 0) {
      clearTimeout(this.themeCommitTimer);
      this.themeCommitTimer = -1;
    }
    this.themeCommitTimer = setTimeout(() => {
      this.currentTheme = theme;
      this.themeCommitTimer = -1;
      this.persistWorkspacePreferences();
    }, 17) as number;
  }

  private async openFilePicker() {
    try {
      const uris = await pickDocumentUris(50);
      if (!uris || uris.length === 0) {
        return;
      }
      if (this.runtimeDeviceType !== RuntimeDeviceType.TWO_IN_ONE && !this.skipImportCopyNotice) {
        this.openImportCopyNotice(uris);
        return;
      }
      await this.openPickedFiles(uris);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Open file failed: %{public}s', JSON.stringify(err));
    }
  }

  private async continueImportCopyOpen(): Promise<void> {
    const uris = [...this.pendingImportUris];
    this.closeImportCopyNotice();
    this.persistWorkspacePreferences();
    await this.openPickedFiles(uris);
  }

  private async openPickedFiles(uris: string[]): Promise<void> {
    for (const uri of uris) {
      if (!uri) {
        continue;
      }
      if (this.runtimeDeviceType === RuntimeDeviceType.TWO_IN_ONE) {
        const existIdx = findOpenFileIndex(this.openFiles, uri);
        if (existIdx >= 0) {
          this.switchTab(existIdx);
          this.rememberFile(this.openFiles[existIdx]);
          continue;
        }
        const state = this.buildSessionState();
        appendAndActivateOpenFile(state, this.applyImportedMetadata(await loadOpenFile(uri)));
        this.applySessionState(state);
        this.rememberExplorerFile(uri);
        continue;
      }

      const imported = await importExternalFileToWorkspace(this.filesDir, uri, this.importedFileLinks);
      const existIdx = findOpenFileIndex(this.openFiles, imported.file.uri);
      if (existIdx >= 0) {
        this.switchTab(existIdx);
        this.rememberFile(this.openFiles[existIdx]);
      } else {
        const state = this.buildSessionState();
        appendAndActivateOpenFile(state, imported.file);
        this.applySessionState(state);
      }
      this.rememberImportedFileLink(imported.link.copyUri, imported.link.sourceUri, imported.link.sourceName);
    }
    this.syncExplorerWithOpenFiles();
    this.refreshActiveWorkspaceView();
    if (this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length) {
      this.rememberFile(this.openFiles[this.activeTabIndex]);
    }
  }

  private rememberExplorerFile(uri: string): void {
    const result = rememberMobileExplorerFile(this.explorerFiles, uri, this.filesDir);
    if (!result.changed) {
      return;
    }
    this.explorerFiles = result.explorerFiles;
    this.persistWorkspacePreferences();
  }

  private removeExplorerFileByUri(uri: string): void {
    const result = removeMobileExplorerFileByUri(this.explorerFiles, uri);
    if (!result.changed) {
      return;
    }
    this.explorerFiles = result.explorerFiles;
    this.persistWorkspacePreferences();
  }

  private syncExplorerWithOpenFiles(): void {
    const result = syncMobileExplorerWithOpenFiles(this.explorerFiles, this.openFiles, this.filesDir);
    this.explorerFiles = result.explorerFiles;
    this.rebuildExplorerTree();
    this.updateWorkspaceExplorer();
    this.persistWorkspacePreferences();
  }

  private async toggleTreeDir(index: number) {
    this.treeNodes = await toggleExplorerDirectory(this.treeNodes, index);
    if (this.shouldUseSectionedExplorer()) {
      this.treeNodes = expandImportedRootForMobile(this.treeNodes);
    }
    this.updateWorkspaceExplorer();
  }

  private async openFileFromTree(index: number) {
    const node = this.treeNodes[index];
    if (node.isDir) {
      this.toggleTreeDir(index);
      return;
    }
    const existIdx = findOpenFileIndex(this.openFiles, node.uri);
    if (existIdx >= 0) {
      this.switchTab(existIdx);
      this.rememberFile(this.openFiles[existIdx]);
      return;
    }
    try {
      const state = this.buildSessionState();
      appendAndActivateOpenFile(state, this.applyImportedMetadata(await loadOpenFile(node.uri, node.name)));
      this.applySessionState(state);
      this.rememberExplorerFile(node.uri);
      this.refreshActiveWorkspaceView();
      this.updateWorkspaceExplorer();
      this.rememberFile(this.openFiles[this.activeTabIndex]);
    } catch (err) {
      this.removeExplorerFileByUri(node.uri);
      this.syncExplorerWithOpenFiles();
      hilog.error(DOMAIN, TAG, 'Open from tree failed: %{public}s', JSON.stringify(err));
    }
  }

  private async openRecentFile(index: number) {
    if (index < 0 || index >= this.recentFiles.length) {
      return;
    }
    const item = this.recentFiles[index];
    if (!item || !item.uri) {
      return;
    }
    const existIdx = findOpenFileIndex(this.openFiles, item.uri);
    if (existIdx >= 0) {
      this.switchTab(existIdx);
      this.rememberFile(this.openFiles[existIdx]);
      return;
    }
    try {
      const state = this.buildSessionState();
      appendAndActivateOpenFile(state, this.applyImportedMetadata(await loadOpenFile(item.uri, item.name)));
      this.applySessionState(state);
      this.rememberExplorerFile(item.uri);
      this.syncExplorerWithOpenFiles();
      this.refreshActiveWorkspaceView();
      this.rememberFile(this.openFiles[this.activeTabIndex]);
    } catch (err) {
      this.recentFiles = this.recentFiles.filter((_: RecentFileItem, i: number) => i !== index);
      this.removeExplorerFileByUri(item.uri);
      this.persistWorkspacePreferences();
      hilog.error(DOMAIN, TAG, 'Open recent failed: %{public}s', JSON.stringify(err));
    }
  }

  // ---------- tab management ----------

  private switchTab(index: number) {
    const state = this.buildSessionState();
    if (!switchToTab(state, index)) {
      return;
    }
    this.applySessionState(state);
    this.refreshActiveWorkspaceView();
    this.syncExplorerWithOpenFiles();
  }

  private requestCloseTab(index: number) {
    const handlers = new TabCloseRequestHandlers();
    handlers.showUnsavedDialog = showUnsavedTabDialog;
    handlers.saveFileAt = (tabIndex: number): Promise<boolean> => this.saveFileAt(tabIndex);
    handlers.closeTabAt = (tabIndex: number): void => this.closeTab(tabIndex);
    requestTabClose(this.openFiles, index, handlers);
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
      this.refreshActiveWorkspaceView();
      this.updateWorkspaceExplorer();
    } else {
      this.refreshActiveWorkspaceView();
    }
    this.syncExplorerWithOpenFiles();
  }

  private async saveFileAt(index: number): Promise<boolean> {
    if (index < 0 || index >= this.openFiles.length) {
      return false;
    }
    const f = this.openFiles[index];
    const content = getFileContentForSave(this.buildSessionState(), index);
    try {
      if (f.uri) {
        saveDocument(f.uri, content);
        this.openFiles = markOpenFileSaved(this.openFiles, index, content);
        if (this.openFiles[index].fileOrigin === 'imported-copy') {
          this.openFiles[index].originalSyncState = 'stale';
        }
        this.updateWorkspaceTabs();
        this.updateWorkspaceLayout();
        this.rememberFile(this.openFiles[index]);
        return true;
      } else {
        const savedUri = await saveDocumentAs(f.name || 'document.md', content);
        if (savedUri) {
          this.openFiles = updateOpenFileAfterSaveAs(this.openFiles, index, savedUri, getFileName(savedUri), content);
          this.updateWorkspaceTabs();
          this.rememberFile(this.openFiles[index]);
          this.rememberExplorerFile(savedUri);
          this.refreshTree();
          return true;
        }
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Save failed: %{public}s', JSON.stringify(err));
    }
    return false;
  }

  private async saveFileBackToOriginalAt(index: number): Promise<boolean> {
    if (index < 0 || index >= this.openFiles.length) {
      return false;
    }
    const file = this.openFiles[index];
    const content = getFileContentForSave(this.buildSessionState(), index);
    try {
      if (this.runtimeDeviceType !== RuntimeDeviceType.TWO_IN_ONE && file.fileOrigin === 'imported-copy') {
        if (!this.saveImportedCopyIfNeeded(index, content)) {
          return false;
        }
        const saveResult = await saveImportedFileBackToOriginal(
          file,
          content,
          async (defaultFileName: string, body: string): Promise<string> => await saveDocumentAs(defaultFileName, body)
        );
        if (saveResult.status === 'saved' && saveResult.targetUri) {
          this.openFiles[index].content = content;
          this.openFiles[index].isModified = false;
          this.openFiles[index].originalSourceUri = saveResult.targetUri;
          this.markImportedFileSyncState(index, 'synced');
          this.rememberImportedFileLink(file.uri, saveResult.targetUri, file.name);
          this.rememberFile(this.openFiles[index]);
          return true;
        }
        if (saveResult.status === 'cancelled') {
          return false;
        }
        showSaveBackToOriginalFailedDialog();
        return false;
      }
      return await this.saveFileAt(index);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Save back to original failed: %{public}s', JSON.stringify(err));
      showSaveBackToOriginalFailedDialog();
      return false;
    }
  }

  private async saveFileAsAt(index: number): Promise<boolean> {
    if (index < 0 || index >= this.openFiles.length) {
      return false;
    }
    const file = this.openFiles[index];
    const content = getFileContentForSave(this.buildSessionState(), index);
    try {
      if (this.runtimeDeviceType !== RuntimeDeviceType.TWO_IN_ONE && file.fileOrigin === 'imported-copy') {
        if (!this.saveImportedCopyIfNeeded(index, content)) {
          return false;
        }
        const savedUri = await saveDocumentAs(file.name || 'document.md', content);
        if (!savedUri) {
          return false;
        }
        this.openFiles[index].content = content;
        this.openFiles[index].isModified = false;
        this.markImportedFileSyncState(index, 'synced');
        this.rememberFile(this.openFiles[index]);
        return true;
      }
      const savedUri = await saveDocumentAs(file.name || 'document.md', content);
      if (!savedUri) {
        return false;
      }
      const isWorkspaceLinkedFile = this.runtimeDeviceType !== RuntimeDeviceType.TWO_IN_ONE &&
        file.fileOrigin === 'linked-file' &&
        !!file.uri &&
        file.uri.startsWith(this.filesDir + '/');
      if (isWorkspaceLinkedFile) {
        saveDocument(file.uri, content);
        this.openFiles = markOpenFileSaved(this.openFiles, index, content);
        if (savedUri.startsWith(this.filesDir + '/')) {
          this.openFiles = updateOpenFileAfterSaveAs(this.openFiles, index, savedUri, getFileName(savedUri), content);
          this.refreshActiveWorkspaceView();
          this.refreshTree();
          this.rememberFile(this.openFiles[index]);
        } else {
          this.refreshActiveWorkspaceView();
          this.rememberFile(this.openFiles[index]);
        }
        return true;
      }
      this.openFiles = updateOpenFileAfterSaveAs(this.openFiles, index, savedUri, getFileName(savedUri), content);
      this.refreshActiveWorkspaceView();
      if (savedUri.startsWith(this.filesDir + '/')) {
        this.refreshTree();
        this.rememberFile(this.openFiles[index]);
      } else {
        this.rememberFile(file);
      }
      return true;
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Save As failed: %{public}s', JSON.stringify(err));
      return false;
    }
  }

  private saveImportedCopyIfNeeded(index: number, content: string): boolean {
    if (index < 0 || index >= this.openFiles.length) {
      return false;
    }
    const file = this.openFiles[index];
    if (file.fileOrigin !== 'imported-copy' || !file.uri) {
      return true;
    }
    try {
      saveDocument(file.uri, content);
      this.openFiles = markOpenFileSaved(this.openFiles, index, content);
      this.openFiles[index].originalSyncState = 'stale';
      this.openFiles = [...this.openFiles];
      this.updateWorkspaceTabs();
      this.updateWorkspaceLayout();
      return true;
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Save imported copy failed: %{public}s', JSON.stringify(err));
      return false;
    }
  }

  private markImportedFileSyncState(index: number, syncState: string): void {
    if (index < 0 || index >= this.openFiles.length) {
      return;
    }
    this.openFiles[index].originalSyncState = syncState;
    this.openFiles = [...this.openFiles];
    this.updateWorkspaceTabs();
  }

  private async saveCurrentFile() {
    await this.saveFileAt(this.activeTabIndex);
  }

  private async saveCurrentFileToSecondaryTarget() {
    await this.saveFileBackToOriginalAt(this.activeTabIndex);
  }

  private async exportCurrentPdf() {
    if (this.activeTabIndex < 0 || this.activeTabIndex >= this.openFiles.length || !this.isEditorReady) {
      return;
    }

    const activeFile = this.openFiles[this.activeTabIndex];
    try {
      const context = getContext(this) as common.UIAbilityContext;
      await printCurrentWebViewAsPdf(
        this.editorController,
        context,
        activeFile.name,
        this.currentContent,
        this.pdfMarginVertical,
        this.pdfMarginHorizontal,
        this.pdfFontSize,
        this.pdfLineHeight
      );
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Export PDF failed: %{public}s', JSON.stringify(err));
    }
  }

  // ---------- new file ----------

  private newFile() {
    this.openNewFilePanel(this.filesDir);
  }

  private createNewFileFromTemplate(option: NewFileTemplateOption): void {
    try {
      const state = this.buildSessionState();
      appendAndActivateOpenFile(
        state,
        this.applyImportedMetadata(createUntitledDocument(this.newFileTargetDir || this.filesDir, option.fileName))
      );
      this.applySessionState(state);
      this.closeNewFilePanel();
      this.refreshActiveWorkspaceView();
      this.rememberFile(this.openFiles[this.activeTabIndex]);
      this.refreshTree();
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'New file failed: %{public}s', JSON.stringify(err));
    }
  }

  private refreshTree() {
    if (!this.treeVisible || this.treeNodes.length === 0 || !this.filesDir) {
      return;
    }
    this.syncExplorerWithOpenFiles();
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
    showDeleteNodeDialog(node.name, node.isDir, (): void => this.doDeleteNode(index), this.getDeleteNodeDetailMessage(node));
  }

  private getDeleteNodeDetailMessage(node: TreeNode): string {
    return getMobileDeleteNodeDetailMessage(node, this.filesDir);
  }

  private doDeleteNode(index: number) {
    try {
      const result: ExplorerDeleteResult = deleteExplorerNode(this.treeNodes, index);
      if (!result.deletedPath) {
        return;
      }
      if (result.isDir) {
        this.removeImportedFileLinksByPrefix(result.deletedPath);
      } else {
        this.removeImportedFileLink(result.deletedPath);
      }
      this.closeTabsForExplorerDelete(result);
      this.treeNodes = result.treeNodes;
      this.updateWorkspaceExplorer();
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Delete failed: %{public}s', JSON.stringify(err));
    }
  }

  private closeTabsForExplorerDelete(result: ExplorerDeleteResult) {
    const state = this.buildSessionState();
    if (!removeTabsForExplorerDelete(state, result)) {
      return;
    }
    this.applySessionState(state);
    this.updateWorkspaceTabs();
    this.updateEditorContent();
  }

  private newFileInDir(dirPath: string) {
    this.openNewFilePanel(dirPath);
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
      this.fileAccessUi.fileMenuOpenLabel,
      this.getCurrentFileMenuSaveLabel(),
      this.getCurrentFileMenuSecondarySaveLabel(),
      this.getCurrentFileMenuSecondarySaveShortcut(),
      this.fileAccessUi.fileMenuSaveAsLabel,
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); this.newFile(); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); this.openFilePicker(); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); this.saveCurrentFile(); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); this.saveCurrentFileToSecondaryTarget(); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); this.saveFileAsAt(this.activeTabIndex); },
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
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); },
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); this.openSearchPanel(); }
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
        this.persistWorkspacePreferences();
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
        this.openFileSavingHelpPanel();
      },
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
        Image($r('app.media.titleBarIcon'))
          .width(16)
          .height(16)
          .margin({ left: 10, right: 5 })
          .interpolation(ImageInterpolation.Medium)

        Text('File')
          .fontSize(13)
          .fontColor(this.c().titleText)
          .padding({ left: 6, right: 10 })
          .height('100%')
          .textAlign(TextAlign.Center)
          .borderRadius(3)
          .backgroundColor(this.openMenu === 'file' ? this.c().hover : Color.Transparent)
          .onClick(() => {
            this.handleTitleMenuClick('file', this.fileMenuX);
          })
          .onHover((isHover: boolean) => {
            if (isHover && this.openMenu !== '' && this.openMenu !== 'file') {
              this.handleTitleMenuHoverSwitch('file', this.fileMenuX);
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
            this.handleTitleMenuClick('edit', this.editMenuX);
          })
          .onHover((isHover: boolean) => {
            if (isHover && this.openMenu !== '' && this.openMenu !== 'edit') {
              this.handleTitleMenuHoverSwitch('edit', this.editMenuX);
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
            this.handleTitleMenuClick('view', this.viewMenuX);
          })
          .onHover((isHover: boolean) => {
            if (isHover && this.openMenu !== '' && this.openMenu !== 'view') {
              this.handleTitleMenuHoverSwitch('view', this.viewMenuX);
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
            this.handleTitleMenuClick('help', this.helpMenuX);
          })
          .onHover((isHover: boolean) => {
            if (isHover && this.openMenu !== '' && this.openMenu !== 'help') {
              this.handleTitleMenuHoverSwitch('help', this.helpMenuX);
            }
          })
          .onAreaChange((_old: Area, newArea: Area) => {
            this.helpMenuX = newArea.position.x as number;
          })

        Blank()

        Text(this.getActiveFileName() ? `MarkFlow \u2014 ${this.getActiveFileName()}` : 'MarkFlow')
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
            this.toggleExplorerFromActivity();
          })

          Column() {
            Text('\u2315')
              .fontSize(24)
              .fontColor(this.searchVisible ? this.c().foreground : this.c().secondary)
          }
          .width(48)
          .height(48)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .borderWidth({ left: 2 })
          .borderColor(this.searchVisible ? this.c().accent : Color.Transparent)
          .onClick(() => {
            this.toggleSearchFromActivity();
          })

          Blank()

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
            this.openSettings();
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
              .backgroundColor(this.c().editor)
              .javaScriptAccess(true)
              .domStorageAccess(true)
              .fileAccess(true)
              .onConsole((event) => {
                const message = parseWorkspaceConsoleMessage(event.message.getMessage());
                if (!message.handled) {
                  return false;
                }
                this.handleWorkspaceConsoleMessage(message);
                return true;
              })
              .onPageEnd(() => {
                this.isEditorReady = true;
                this.updateWorkspaceTabs();
                this.updateEditorContent();
                this.updateEditorTheme(this.currentTheme);
                this.updateWorkspaceLayout();
                this.updateWorkspaceZoom();
                this.updateWorkspaceEditorPreferences();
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

          }
          .width('100%')
          .layoutWeight(1)
          .backgroundColor(this.c().editor)
        }
        .layoutWeight(1)
        .height('100%')
        .backgroundColor(this.c().editor)
      }
      .width('100%')
      .layoutWeight(1)
      .backgroundColor(this.c().editor)

      // ===== Status Bar =====
      Row() {
        Text(this.getActiveFileOriginStatus() ? `\u2630 ${this.getActiveFileOriginStatus()}` : '\u2630 MarkFlow')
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
            this.toggleThemeFromStatusBar();
          })
      }
      .width('100%')
      .height(22)
      .backgroundColor('#007acc')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .height('100%')

    if (this.settingsVisible) {
      Column() {
        SettingsPanel({
          colors: this.c(),
          currentTheme: this.currentTheme,
          workspaceZoom: this.workspaceZoom,
          editorFontSize: this.editorFontSize,
          editorLineHeight: this.editorLineHeight,
          pdfMarginVertical: this.pdfMarginVertical,
          pdfMarginHorizontal: this.pdfMarginHorizontal,
          pdfFontSize: this.pdfFontSize,
          pdfLineHeight: this.pdfLineHeight,
          onClose: () => { this.closeSettings(); },
          onUseLightTheme: () => { this.switchTheme('light'); },
          onUseDarkTheme: () => { this.switchTheme('dark'); },
          onZoomDown: () => { this.adjustWorkspaceZoom(-4); },
          onZoomUp: () => { this.adjustWorkspaceZoom(4); },
          onFontSizeDown: () => { this.adjustEditorFontSize(-1); },
          onFontSizeUp: () => { this.adjustEditorFontSize(1); },
          onLineHeightDown: () => { this.adjustEditorLineHeight(-1); },
          onLineHeightUp: () => { this.adjustEditorLineHeight(1); },
          onResetTypography: () => { this.resetEditorTypography(); },
          onPdfMarginVerticalDown: () => { this.adjustPdfMarginVertical(-1); },
          onPdfMarginVerticalUp: () => { this.adjustPdfMarginVertical(1); },
          onPdfMarginHorizontalDown: () => { this.adjustPdfMarginHorizontal(-1); },
          onPdfMarginHorizontalUp: () => { this.adjustPdfMarginHorizontal(1); },
          onPdfFontSizeDown: () => { this.adjustPdfFontSize(-1); },
          onPdfFontSizeUp: () => { this.adjustPdfFontSize(1); },
          onPdfLineHeightDown: () => { this.adjustPdfLineHeight(-5); },
          onPdfLineHeightUp: () => { this.adjustPdfLineHeight(5); },
          onResetPdfExport: () => { this.resetPdfExportSettings(); },
          onUsePdfPreset: (preset: PdfExportPreset) => { this.applyPdfExportPreset(preset); }
        })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .backgroundColor('#80000000')
    }

    if (this.newFilePanelVisible) {
      Column() {
        NewFilePanel({
          colors: this.c(),
          title: 'New File',
          options: this.newFileOptions,
          onSelect: (option: NewFileTemplateOption) => { this.createNewFileFromTemplate(option); },
          onClose: () => { this.closeNewFilePanel(); }
        })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .backgroundColor('#80000000')
    }

    if (this.searchVisible) {
      WorkspaceSearchOverlayBuilder(
        this.c(),
        this.searchQuery,
        this.searchReplaceText,
        this.searchMatchCount,
        this.searchMatchIndex,
        (value: string) => { this.updateSearchQuery(value); },
        (value: string) => { this.updateSearchReplaceText(value); },
        () => { this.runSearchCommand('previous'); },
        () => { this.runSearchCommand('next'); },
        () => { this.runSearchCommand('replace'); },
        () => { this.runSearchCommand('replaceAll'); },
        () => { this.closeSearchPanel(); }
      )
    }

    if (this.showFileModeNotice) {
      Column() {
        FileSavingHelpPanel({
          colors: this.c(),
          title: this.fileAccessUi.firstLaunchTitle,
          sections: this.fileAccessUi.helpSections,
          showClose: false,
          showFooter: true,
          skipChecked: this.skipFirstLaunchFileModeNotice,
          onToggleSkip: (): void => { this.toggleSkipFileModeNotice(); },
          onContinue: (): void => { this.dismissFileModeNotice(); }
        })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .backgroundColor('#80000000')
      .zIndex(900)
    }

    if (this.showImportCopyNotice) {
      Column() {
        FileModeNoticePanel({
          colors: this.c(),
          title: 'Imported Copy',
          message: 'This file will be imported into MarkFlow workspace.\n\n' +
            'Edits are saved to the imported copy, not the original file.\n' +
            'Use "Save Back to Original..." if you want to overwrite the source file.',
          skipChecked: this.skipImportCopyNotice,
          primaryLabel: 'Continue',
          secondaryLabel: 'Cancel',
          onToggleSkip: (): void => { this.toggleSkipImportCopyNotice(); },
          onContinue: (): void => { void this.continueImportCopyOpen(); },
          onCancel: (): void => {
            this.closeImportCopyNotice();
            this.persistWorkspacePreferences();
          }
        })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .backgroundColor('#80000000')
      .zIndex(901)
    }

    if (this.fileSavingHelpVisible) {
      Column() {
        FileSavingHelpPanel({
          colors: this.c(),
          title: this.fileAccessUi.helpTitle,
          sections: this.fileAccessUi.helpSections,
          onClose: (): void => { this.closeFileSavingHelpPanel(); }
        })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .backgroundColor('#80000000')
      .zIndex(902)
    }

    // ===== Floating Menu Overlay =====
    if (this.openMenu !== '') {
      // Click-away layer
      Column() {}
        .width('100%')
        .height('100%')
        .onClick(() => {
          this.closeFileRecentMenu();
          this.applyMenuState(createClearedMenuState(this.menuOffsetX));
        })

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
