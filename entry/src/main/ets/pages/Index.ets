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
import {
  EditorSessionState,
  ExplorerDeleteResult,
  OpenFile,
  RecentFileItem,
  StoredAiChatMessage,
  StoredAiChatSession,
  TreeClipboardState,
  TreeNode,
  WorkspacePreferencesState
} from '../models/editor-models';
import { FileAccessUiConfig, RuntimeDeviceType } from '../models/device-file-access-models';
import { ImportedFileLink } from '../models/imported-file-models';
import { AiProviderConfig } from '../models/ai-provider-models';
import { ColorScheme, MenuOverlayState, MenuPosition, MenuShadow, TreeContextOverlayState } from '../models/ui-models';
import { NewFileTemplateOption } from '../models/new-file-models';
import { WorkspaceConsoleMessage } from '../models/workspace-message-models';
import { WorkspaceAiEditorContext } from '../models/workspace-ai-models';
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
import { AiPanel } from '../builders/ai-panel.builder';
import { AboutPanel } from '../builders/about-panel.builder';
import { FileSavingHelpPanel } from '../builders/file-saving-help-panel.builder';
import { FileModeNoticePanel } from '../builders/file-mode-notice-panel.builder';
import { NewFilePanel } from '../builders/new-file-panel.builder';
import {
  WorkspaceSearchOverlayBuilder
} from '../builders/workspace-overlays.builder';
import { TreeContextMenuBuilder } from '../builders/tree-context-menu.builder';
import { SettingsPanel } from '../builders/settings-panel.builder';
import {
  getImportCopyNoticeMessage,
  normalizeAppLanguage,
  t
} from '../services/localization-service';
import {
  createTextFile,
  pathExists,
  readTextSync
} from '../services/file-service';
import { PrintWarmupController } from '../services/print-warmup-service';
import {
  WorkspaceFileController,
  WorkspaceFileControllerHost
} from '../services/workspace-file-controller-service';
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
  AiChatMessage,
  AiChatSessionSummary,
  AiPanelAction,
  buildAiSessionTitle,
  createAiAssistantMessage,
  createAiPanelActions,
  createAiPendingMessage,
  createAiUserMessage,
  getAiActionLabel,
  getAiPanelAutoSyncHint,
  getAiPanelContextBadge,
  getAiPanelEmptyHint,
  getAiPanelInputPlaceholder,
  getAiSelectionPreview,
  getAiPanelSubtitle,
  getAiPanelTitle
} from '../services/ai-panel-service';
import {
  formatAiRequestError,
  formatAiConfigError,
  requestAiCompletion,
  requestAiFreeformCompletion,
  validateAiProviderConfig
} from '../services/ai-provider-service';
import {
  createClearedSearchStatus,
  createSearchCommand,
  parseSearchStatusPayload
} from '../services/search-service';
import {
  cloneWorkspacePreferencesState,
  createWorkspacePreferencesState
} from '../services/workspace-preferences-mapper-service';
import { loadOpenFile } from '../services/document-actions-service';
import {
  showDeleteNodeDialog,
  showDeleteAiSessionDialog,
  showPdfExportFailedDialog,
  showUnsavedTabDialog
} from '../services/dialog-service';
import { resolveRuntimeDeviceType } from '../services/device-mode-service';
import { getFileAccessUiConfig } from '../services/file-access-ui-config-service';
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
  removeTabsForExplorerDelete,
  switchToTab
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
  syncWorkspaceViewportRefresh,
  syncWorkspaceZoom
} from '../services/workspace-host-service';
import {
  appendWorkspaceAiTextToDocument,
  getWorkspaceAiEditorContext,
  insertWorkspaceAiTextAtCursor,
  replaceWorkspaceAiSelection
} from '../services/workspace-ai-bridge-service';

@Entry
@Component
struct Index {
  // Theme & Language
  @State currentTheme: string = 'dark';
  @State appLanguage: string = 'zh';
  @State aiBaseUrl: string = '';
  @State aiApiKey: string = '';
  @State aiModel: string = '';
  @State aiMarkdownFontSize: number = 17;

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
  @State fileAccessUi: FileAccessUiConfig = getFileAccessUiConfig(RuntimeDeviceType.PHONE, 'zh');
  @State pendingImportUris: string[] = [];
  @State fileSavingHelpVisible: boolean = false;
  @State aboutPanelVisible: boolean = false;
  @State aiVisible: boolean = false;
  @State aiBusy: boolean = false;
  @State aiResultText: string = '';
  @State aiMessages: AiChatMessage[] = [];
  @State aiSessions: AiChatSessionSummary[] = [];
  @State aiActiveSessionId: string = '';
  @State aiActiveMessageId: string = '';
  @State aiInputText: string = '';
  @State aiContextBadge: string = '';
  @State aiSelectionPreview: string = '';
  @State aiCanReplaceSelection: boolean = false;
  @State aiAutoSyncHint: string = getAiPanelAutoSyncHint('zh', false);
  @State aiActions: AiPanelAction[] = createAiPanelActions('zh');
  @State aiSessionManagerVisible: boolean = false;
  @State aiMessageRenderVersion: number = 0;
  @State aiPanelWidth: number = 360;
  @State aiPanelResizing: boolean = false;
  @State aiPanelPreviewWidth: number = 360;
  @State aiPanelExpansionMaskVisible: boolean = false;
  @State aiPanelExpansionMaskWidth: number = 0;
  @State workspaceBodyWidth: number = 0;

  // Menu
  @State openMenu: string = '';
  @State hoveredItem: string = '';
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
  private aiPanelResizeBaseWidth: number = 360;
  private aiPanelMaskTicket: number = 0;
  private aiContextSyncTicket: number = 0;
  private aiMessageSeq: number = 0;
  private aiLastContextSignature: string = '';
  private aiSessionSeq: number = 0;
  private aiSessionStore: StoredAiChatSession[] = [];
  private printWarmupController: PrintWarmupController = new PrintWarmupController();
  private fileController: WorkspaceFileController = new WorkspaceFileController({
    getAbilityContext: (): common.UIAbilityContext => this.getAbilityContext(),
    getEditorController: (): webview.WebviewController => this.editorController,
    getRuntimeDeviceType: (): RuntimeDeviceType => this.runtimeDeviceType,
    getAppLanguage: (): string => this.appLanguage,
    getFilesDir: (): string => this.filesDir,
    getNewFileTargetDir: (): string => this.newFileTargetDir,
    getIsEditorReady: (): boolean => this.isEditorReady,
    getOpenFiles: (): OpenFile[] => this.openFiles,
    setOpenFiles: (openFiles: OpenFile[]): void => { this.openFiles = openFiles; },
    getActiveTabIndex: (): number => this.activeTabIndex,
    setActiveTabIndex: (index: number): void => { this.activeTabIndex = index; },
    getCurrentContent: (): string => this.currentContent,
    setCurrentContent: (content: string): void => { this.currentContent = content; },
    getImportedFileLinks: (): ImportedFileLink[] => this.importedFileLinks,
    getSkipImportCopyNotice: (): boolean => this.skipImportCopyNotice,
    getPendingImportUris: (): string[] => this.pendingImportUris,
    openImportCopyNotice: (uris: string[]): void => { this.openImportCopyNotice(uris); },
    closeImportCopyNotice: (): void => { this.closeImportCopyNotice(); },
    persistWorkspacePreferences: (): void => { this.persistWorkspacePreferences(); },
    applyImportedMetadata: (file: OpenFile): OpenFile => this.applyImportedMetadata(file),
    rememberFile: (file: OpenFile): void => { this.rememberFile(file); },
    rememberExplorerFile: (uri: string): void => { this.rememberExplorerFile(uri); },
    removeExplorerFileByUri: (uri: string): void => { this.removeExplorerFileByUri(uri); },
    rememberImportedFileLink: (copyUri: string, sourceUri: string, sourceName: string): void => {
      this.rememberImportedFileLink(copyUri, sourceUri, sourceName);
    },
    syncExplorerWithOpenFiles: (): void => { this.syncExplorerWithOpenFiles(); },
    refreshActiveWorkspaceView: (): void => { this.refreshActiveWorkspaceView(); },
    updateWorkspaceExplorer: (): void => { this.updateWorkspaceExplorer(); },
    refreshTree: (): void => { this.refreshTree(); },
    buildSessionState: (): EditorSessionState => this.buildSessionState(),
    applySessionState: (state: EditorSessionState): void => { this.applySessionState(state); },
    switchTab: (index: number): void => { this.switchTab(index); },
    updateWorkspaceTabs: (): void => { this.updateWorkspaceTabs(); },
    updateWorkspaceLayout: (): void => { this.updateWorkspaceLayout(); },
    closeNewFilePanel: (): void => { this.closeNewFilePanel(); },
    getPdfMarginVertical: (): number => this.pdfMarginVertical,
    getPdfMarginHorizontal: (): number => this.pdfMarginHorizontal,
    getPdfFontSize: (): number => this.pdfFontSize,
    getPdfLineHeight: (): number => this.pdfLineHeight
  } as WorkspaceFileControllerHost);
  // VS Code color system
  private readonly COLORS_DARK: ColorScheme = new ColorScheme();
  private readonly COLORS_LIGHT: ColorScheme = new ColorScheme();

  aboutToAppear() {
    populateDarkScheme(this.COLORS_DARK);
    populateLightScheme(this.COLORS_LIGHT);

    this.loadSavedWorkspacePreferences();
    this.resolveRuntimeDevice();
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

  private setTreeVisibleWithTransition(visible: boolean): void {
    if (this.treeVisible === visible) {
      return;
    }
    this.treeVisible = visible;
    this.updateWorkspaceExplorer();
    this.persistWorkspacePreferences();
  }

  private toggleExplorerFromActivity(): void {
    if (this.treeVisible) {
      this.setTreeVisibleWithTransition(false);
      return;
    }
    if (this.treeNodes.length === 0 && this.filesDir) {
      this.rebuildExplorerTree();
      this.updateWorkspaceExplorer();
    }
    this.treeVisible = true;
    this.updateWorkspaceExplorer();
    this.persistWorkspacePreferences();
  }

  // ---------- lifecycle ----------

  private initWelcomeFile() {
    try {
      const context = this.getAbilityContext();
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
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  private buildWorkspacePreferencesState(): WorkspacePreferencesState {
    return createWorkspacePreferencesState(
      this.currentTheme,
      this.appLanguage,
      this.aiBaseUrl,
      this.aiApiKey,
      this.aiModel,
      this.aiMarkdownFontSize,
      this.aiSessionStore,
      this.aiActiveSessionId,
      this.aiMessages.map((item: AiChatMessage) => {
        const stored = new StoredAiChatMessage();
        stored.id = item.id;
        stored.role = item.role;
        stored.title = item.title;
        stored.content = item.content;
        stored.writable = item.writable;
        return stored;
      }),
      this.aiActiveMessageId,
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
    this.appLanguage = state.appLanguage;
    this.aiBaseUrl = state.aiBaseUrl;
    this.aiApiKey = state.aiApiKey;
    this.aiModel = state.aiModel;
    this.aiMarkdownFontSize = state.aiMarkdownFontSize;
    this.aiActions = createAiPanelActions(state.appLanguage);
    this.aiAutoSyncHint = getAiPanelAutoSyncHint(state.appLanguage, this.aiVisible);
    this.aiSessionStore = state.aiChatSessions.map((item: StoredAiChatSession) => {
      const session = new StoredAiChatSession();
      session.id = item.id;
      session.title = item.title;
      session.updatedAt = item.updatedAt;
      session.messages = item.messages.map((raw: StoredAiChatMessage) => {
        const stored = new StoredAiChatMessage();
        stored.id = raw.id;
        stored.role = raw.role;
        stored.title = raw.title;
        stored.content = raw.content;
        stored.writable = raw.writable;
        return stored;
      });
      return session;
    });
    this.aiActiveSessionId = state.aiActiveSessionId;
    const restoreLegacyMessages = (): AiChatMessage[] => {
      return state.aiChatMessages.map((item: StoredAiChatMessage) => {
        const message = new AiChatMessage();
        message.id = item.id;
        message.role = item.role;
        message.title = item.title;
        message.content = item.content;
        message.writable = item.writable;
        return message;
      });
    };
    this.aiMessages = [];
    this.aiActiveMessageId = '';
    this.aiResultText = '';
    if (this.aiSessionStore.length <= 0 && state.aiChatMessages.length > 0) {
      const legacyMessages = restoreLegacyMessages();
      const legacyActiveMessageId = state.aiActiveMessageId;
      this.createNewAiSession();
      this.aiMessages = legacyMessages;
      this.aiActiveMessageId = legacyActiveMessageId;
      if (!this.aiMessages.find((item: AiChatMessage) => item.id === this.aiActiveMessageId)) {
        this.aiActiveMessageId = this.aiMessages.length > 0 ? this.aiMessages[this.aiMessages.length - 1].id : '';
      }
      this.aiResultText = this.getActiveAiMessageContent();
      this.syncActiveAiSession(this.aiMessages.length > 0 ? this.aiMessages[0].content : '');
    } else {
      this.refreshAiSessionSummaries();
      if (!this.aiActiveSessionId && this.aiSessions.length > 0) {
        this.aiActiveSessionId = this.aiSessions[0].id;
      }
      if (this.aiActiveSessionId) {
        const matched = this.aiSessionStore.find((session: StoredAiChatSession) => session.id === this.aiActiveSessionId);
        if (matched) {
          this.aiMessages = matched.messages.map((item: StoredAiChatMessage) => {
            const message = new AiChatMessage();
            message.id = item.id;
            message.role = item.role;
            message.title = item.title;
            message.content = item.content;
            message.writable = item.writable;
            return message;
          });
        }
      }
      if (this.aiMessages.length <= 0 && state.aiChatMessages.length > 0) {
        this.aiMessages = restoreLegacyMessages();
      }
      this.aiActiveMessageId = state.aiActiveMessageId;
      if (!this.aiMessages.find((item: AiChatMessage) => item.id === this.aiActiveMessageId)) {
        this.aiActiveMessageId = this.aiMessages.length > 0 ? this.aiMessages[this.aiMessages.length - 1].id : '';
      }
      this.aiResultText = this.getActiveAiMessageContent();
    }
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
    this.fileAccessUi = getFileAccessUiConfig(this.runtimeDeviceType, this.appLanguage);
    this.aiPanelWidth = this.clampAiPanelWidth(this.runtimeDeviceType === RuntimeDeviceType.TWO_IN_ONE ? 440 : 340);
    this.aiPanelPreviewWidth = this.aiPanelWidth;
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

  private adjustAiMarkdownFontSize(delta: number): void {
    const nextSize = Math.max(9, Math.min(24, this.aiMarkdownFontSize + delta));
    if (nextSize === this.aiMarkdownFontSize) {
      return;
    }
    this.aiMarkdownFontSize = nextSize;
    this.persistWorkspacePreferences();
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

  private openAboutPanel(): void {
    this.aboutPanelVisible = true;
    this.openMenu = '';
    this.hoveredItem = '';
  }

  private closeAboutPanel(): void {
    this.aboutPanelVisible = false;
  }

  private closeAiPanel(): void {
    if (!this.aiVisible) {
      return;
    }
    this.stopAiContextAutoSync();
    this.aiSessionManagerVisible = false;
    this.aiVisible = false;
    this.aiPanelResizing = false;
    this.aiPanelPreviewWidth = this.aiPanelWidth;
    if (this.currentTheme === 'light') {
      const maskTicket = ++this.aiPanelMaskTicket;
      this.aiPanelExpansionMaskWidth = this.aiPanelWidth + 10;
      this.aiPanelExpansionMaskVisible = true;
      setTimeout(() => {
        if (this.aiPanelMaskTicket !== maskTicket || this.aiVisible) {
          return;
        }
        this.aiPanelExpansionMaskVisible = false;
      }, 220);
    } else {
      this.aiPanelExpansionMaskVisible = false;
    }
    this.scheduleWorkspaceViewportRefresh();
  }

  private toggleAiPanelFromActivity(): void {
    if (this.aiVisible) {
      this.closeAiPanel();
      return;
    }
    this.aiVisible = true;
    this.aiPanelResizing = false;
    this.aiPanelPreviewWidth = this.aiPanelWidth;
    this.aiPanelExpansionMaskVisible = false;
    this.aiSessionManagerVisible = false;
    this.scheduleWorkspaceViewportRefresh();
    this.openMenu = '';
    this.hoveredItem = '';
    this.settingsVisible = false;
    this.searchVisible = false;
    if (this.aiSessionStore.length <= 0) {
      this.createNewAiSession();
    }
    this.startAiContextAutoSync();
    void this.refreshAiContext();
  }

  private scheduleWorkspaceViewportRefresh(): void {
    syncWorkspaceViewportRefresh(this.editorController, this.isEditorReady);
    setTimeout(() => {
      syncWorkspaceViewportRefresh(this.editorController, this.isEditorReady);
    }, 32);
    setTimeout(() => {
      syncWorkspaceViewportRefresh(this.editorController, this.isEditorReady);
    }, 120);
  }

  private clampAiPanelWidth(width: number): number {
    const minWidth = this.runtimeDeviceType === RuntimeDeviceType.TWO_IN_ONE ? 340 : 260;
    const maxWidth = this.runtimeDeviceType === RuntimeDeviceType.TWO_IN_ONE ? 860 : 620;
    return Math.max(minWidth, Math.min(maxWidth, Math.round(width)));
  }

  private getAiResizePreviewLineX(): number {
    const previewWidth = this.aiPanelResizing ? this.aiPanelPreviewWidth : this.aiPanelWidth;
    return Math.max(48, this.workspaceBodyWidth - previewWidth - 5);
  }

  private beginAiPanelResize(): void {
    this.aiPanelResizeBaseWidth = this.aiPanelWidth;
    this.aiPanelPreviewWidth = this.aiPanelWidth;
    this.aiPanelResizing = true;
  }

  private updateAiPanelResize(offsetX: number): void {
    const nextWidth = this.clampAiPanelWidth(this.aiPanelResizeBaseWidth - offsetX);
    if (nextWidth === this.aiPanelPreviewWidth) {
      return;
    }
    this.aiPanelPreviewWidth = nextWidth;
  }

  private finishAiPanelResize(): void {
    if (!this.aiPanelResizing) {
      return;
    }
    this.aiPanelWidth = this.aiPanelPreviewWidth;
    this.aiPanelResizing = false;
    this.aiPanelResizeBaseWidth = this.aiPanelWidth;
    this.scheduleWorkspaceViewportRefresh();
  }

  private createAiMessageId(prefix: string): string {
    this.aiMessageSeq += 1;
    return `${prefix}-${Date.now()}-${this.aiMessageSeq}`;
  }

  private createAiSessionId(): string {
    this.aiSessionSeq += 1;
    return `session-${Date.now()}-${this.aiSessionSeq}`;
  }

  private buildAiContextSignature(context: WorkspaceAiEditorContext): string {
    return [
      context.hasActiveFile ? '1' : '0',
      context.fileName,
      context.language,
      context.documentKind,
      context.hasSelection ? '1' : '0',
      context.selectionText,
      context.content.length.toString()
    ].join('|');
  }

  private buildAiSessionSummary(session: StoredAiChatSession): AiChatSessionSummary {
    const summary = new AiChatSessionSummary();
    summary.id = session.id;
    summary.title = session.title;
    summary.updatedAt = session.updatedAt;
    return summary;
  }

  private refreshAiSessionSummaries(): void {
    const sorted = [...this.aiSessionStore].sort((a: StoredAiChatSession, b: StoredAiChatSession) => b.updatedAt - a.updatedAt);
    this.aiSessions = sorted.map((session: StoredAiChatSession) => this.buildAiSessionSummary(session));
  }

  private findReusableAiSession(): StoredAiChatSession | undefined {
    return this.aiSessionStore.find((session: StoredAiChatSession) =>
      session.messages.length <= 0 && session.title === buildAiSessionTitle(this.appLanguage, ''));
  }

  private activateAiSession(session: StoredAiChatSession, closeManager: boolean = true): void {
    this.aiActiveSessionId = session.id;
    this.aiMessages = session.messages.map((item: StoredAiChatMessage) => {
      const message = new AiChatMessage();
      message.id = item.id;
      message.role = item.role;
      message.title = item.title;
      message.content = item.content;
      message.writable = item.writable;
      return message;
    });
    this.aiMessageRenderVersion += 1;
    this.aiActiveMessageId = this.aiMessages.length > 0 ? this.aiMessages[this.aiMessages.length - 1].id : '';
    this.aiResultText = this.getActiveAiMessageContent();
    if (closeManager) {
      this.aiSessionManagerVisible = false;
    }
  }

  private ensureActiveAiSession(): void {
    if (!this.aiActiveSessionId) {
      const session = new StoredAiChatSession();
      session.id = this.createAiSessionId();
      session.title = buildAiSessionTitle(this.appLanguage, '');
      session.updatedAt = Date.now();
      session.messages = [];
      this.aiSessionStore = [session, ...this.aiSessionStore];
      this.aiActiveSessionId = session.id;
      this.refreshAiSessionSummaries();
    }
  }

  private syncActiveAiSession(titleSeed: string = ''): void {
    this.ensureActiveAiSession();
    this.aiSessionStore = this.aiSessionStore.map((session: StoredAiChatSession) => {
      if (session.id !== this.aiActiveSessionId) {
        return session;
      }
      const next = new StoredAiChatSession();
      next.id = session.id;
      next.title = session.title && session.title !== buildAiSessionTitle(this.appLanguage, '') ?
        session.title : buildAiSessionTitle(this.appLanguage, titleSeed);
      next.updatedAt = Date.now();
      next.messages = this.aiMessages.map((message: AiChatMessage) => {
        const stored = new StoredAiChatMessage();
        stored.id = message.id;
        stored.role = message.role;
        stored.title = message.title;
        stored.content = message.content;
        stored.writable = message.writable;
        return stored;
      });
      return next;
    });
    this.refreshAiSessionSummaries();
    this.persistAiConversation();
  }

  private createNewAiSession(): void {
    const reusable = this.findReusableAiSession();
    if (reusable) {
      this.activateAiSession(reusable);
      this.persistAiConversation();
      return;
    }
    const session = new StoredAiChatSession();
    session.id = this.createAiSessionId();
    session.title = buildAiSessionTitle(this.appLanguage, '');
    session.updatedAt = Date.now();
    session.messages = [];
    this.aiSessionStore = [session, ...this.aiSessionStore];
    this.aiActiveSessionId = session.id;
    this.aiMessages = [];
    this.aiMessageRenderVersion += 1;
    this.aiActiveMessageId = '';
    this.aiResultText = '';
    this.refreshAiSessionSummaries();
    this.aiSessionManagerVisible = false;
    this.persistAiConversation();
  }

  private switchAiSession(sessionId: string): void {
    const matched = this.aiSessionStore.find((session: StoredAiChatSession) => session.id === sessionId);
    if (!matched) {
      return;
    }
    this.activateAiSession(matched);
    this.persistAiConversation();
  }

  private performDeleteAiSession(sessionId: string): void {
    const nextStore = this.aiSessionStore.filter((session: StoredAiChatSession) => session.id !== sessionId);
    if (nextStore.length === this.aiSessionStore.length) {
      return;
    }
    this.aiSessionStore = nextStore;
    if (this.aiActiveSessionId === sessionId) {
      if (this.aiSessionStore.length > 0) {
        this.switchAiSession(this.aiSessionStore[0].id);
      } else {
      this.aiActiveSessionId = '';
      this.aiMessages = [];
      this.aiMessageRenderVersion += 1;
      this.aiActiveMessageId = '';
      this.aiResultText = '';
      this.createNewAiSession();
      }
    } else {
      this.refreshAiSessionSummaries();
      this.persistAiConversation();
    }
  }

  private deleteAiSession(sessionId: string): void {
    const matched = this.aiSessionStore.find((session: StoredAiChatSession) => session.id === sessionId);
    if (!matched) {
      return;
    }
    showDeleteAiSessionDialog(this.appLanguage, matched.title, (): void => {
      this.performDeleteAiSession(sessionId);
    });
  }

  private openAiSessionManager(): void {
    this.aiSessionManagerVisible = true;
  }

  private closeAiSessionManager(): void {
    this.aiSessionManagerVisible = false;
  }

  private applyAiContext(context: WorkspaceAiEditorContext): void {
    this.aiContextBadge = getAiPanelContextBadge(this.appLanguage, context);
    this.aiSelectionPreview = getAiSelectionPreview(this.appLanguage, context);
    this.aiCanReplaceSelection = context.hasSelection;
    this.aiLastContextSignature = this.buildAiContextSignature(context);
  }

  private getActiveAiMessageContent(): string {
    if (!this.aiActiveMessageId) {
      return '';
    }
    return this.getAiMessageContentById(this.aiActiveMessageId);
  }

  private getAiMessageContentById(messageId: string): string {
    if (!messageId) {
      return '';
    }
    const matched = this.aiMessages.find((item: AiChatMessage) => item.id === messageId);
    if (!matched || matched.role !== 'assistant' || matched.pending || !matched.writable) {
      return '';
    }
    return matched.content;
  }

  private persistAiConversation(): void {
    this.persistWorkspacePreferences();
  }

  private selectAiMessage(messageId: string): void {
    this.aiActiveMessageId = messageId;
    this.aiResultText = this.getActiveAiMessageContent();
    this.persistAiConversation();
  }

  private pushAiMessage(message: AiChatMessage): void {
    this.aiMessages = [...this.aiMessages, message];
    this.aiMessageRenderVersion += 1;
    this.selectAiMessage(message.id);
    if (message.role === 'user') {
      this.syncActiveAiSession(message.content);
    } else {
      this.syncActiveAiSession();
    }
  }

  private replaceAiMessage(messageId: string, nextMessage: AiChatMessage): void {
    this.aiMessages = this.aiMessages.map((item: AiChatMessage) => item.id === messageId ? nextMessage : item);
    this.aiMessageRenderVersion += 1;
    this.selectAiMessage(nextMessage.id);
    this.syncActiveAiSession();
    const activeSession = this.aiSessionStore.find((session: StoredAiChatSession) => session.id === this.aiActiveSessionId);
    if (activeSession) {
      this.activateAiSession(activeSession, false);
    }
  }

  private buildAiProviderConfig(): AiProviderConfig {
    const config = new AiProviderConfig();
    config.baseUrl = this.aiBaseUrl;
    config.apiKey = this.aiApiKey;
    config.model = this.aiModel;
    return config;
  }

  private async refreshAiContext(): Promise<void> {
    try {
      const context = await getWorkspaceAiEditorContext(this.editorController, this.isEditorReady);
      this.applyAiContext(context);
      this.aiAutoSyncHint = getAiPanelAutoSyncHint(this.appLanguage, this.aiVisible);
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'refreshAiContext failed: %{public}s', JSON.stringify(err));
      this.aiContextBadge = this.appLanguage === 'zh' ? '上下文读取失败' : 'Failed to read context';
      this.aiSelectionPreview = this.appLanguage === 'zh' ? '上下文暂不可用。' : 'Context is temporarily unavailable.';
      this.aiCanReplaceSelection = false;
      this.aiAutoSyncHint = this.appLanguage === 'zh' ? '自动同步失败，稍后重试' : 'Auto-sync failed, retrying soon';
    }
  }

  private startAiContextAutoSync(): void {
    const ticket = ++this.aiContextSyncTicket;
    this.aiAutoSyncHint = getAiPanelAutoSyncHint(this.appLanguage, true);
    const loop = () => {
      if (ticket !== this.aiContextSyncTicket || !this.aiVisible) {
        return;
      }
      void this.refreshAiContext();
      setTimeout(loop, 1400);
    };
    setTimeout(loop, 320);
  }

  private stopAiContextAutoSync(): void {
    this.aiContextSyncTicket += 1;
    this.aiAutoSyncHint = getAiPanelAutoSyncHint(this.appLanguage, false);
  }

  private async runAiAction(actionId: string): Promise<void> {
    if (this.aiBusy) {
      return;
    }
    const userMessageId = this.createAiMessageId('user');
    const pendingMessageId = this.createAiMessageId('assistant');
    this.pushAiMessage(createAiUserMessage(this.appLanguage, actionId, userMessageId));
    this.pushAiMessage(createAiPendingMessage(this.appLanguage, actionId, pendingMessageId));
    this.aiBusy = true;
    try {
      const config = this.buildAiProviderConfig();
      const configError = validateAiProviderConfig(config);
      if (configError) {
        const failureText = formatAiConfigError(this.appLanguage, configError);
        this.aiResultText = failureText;
        this.replaceAiMessage(
          pendingMessageId,
          createAiAssistantMessage(getAiActionLabel(this.appLanguage, actionId), failureText, pendingMessageId, false)
        );
        return;
      }
      const context = await getWorkspaceAiEditorContext(this.editorController, this.isEditorReady);
      this.applyAiContext(context);
      if (!context.hasActiveFile) {
        const failureText = this.appLanguage === 'zh' ?
          '当前没有活动文件，无法执行 AI 命令。' :
          'There is no active file, so the AI action cannot run.';
        this.aiResultText = failureText;
        this.replaceAiMessage(
          pendingMessageId,
          createAiAssistantMessage(getAiActionLabel(this.appLanguage, actionId), failureText, pendingMessageId, false)
        );
        return;
      }
      const content = await requestAiCompletion(this.appLanguage, actionId, context, config);
      this.aiResultText = content;
      this.replaceAiMessage(
        pendingMessageId,
        createAiAssistantMessage(getAiActionLabel(this.appLanguage, actionId), content, pendingMessageId)
      );
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'runAiAction failed: %{public}s', JSON.stringify(err));
      const failureText = formatAiRequestError(this.appLanguage, err as Object);
      this.aiResultText = failureText;
      this.replaceAiMessage(
        pendingMessageId,
        createAiAssistantMessage(getAiActionLabel(this.appLanguage, actionId), failureText, pendingMessageId, false)
      );
    } finally {
      this.aiBusy = false;
    }
  }

  private async runAiInputPrompt(): Promise<void> {
    const prompt = this.aiInputText.trim();
    if (!prompt || this.aiBusy) {
      return;
    }
    const userMessageId = this.createAiMessageId('user');
    const pendingMessageId = this.createAiMessageId('assistant');
    this.pushAiMessage(createAiUserMessage(this.appLanguage, 'custom', userMessageId, prompt));
    this.pushAiMessage(createAiPendingMessage(this.appLanguage, 'custom', pendingMessageId));
    this.aiBusy = true;
    this.aiInputText = '';
    try {
      const config = this.buildAiProviderConfig();
      const configError = validateAiProviderConfig(config);
      if (configError) {
        const failureText = formatAiConfigError(this.appLanguage, configError);
        this.aiResultText = failureText;
        this.replaceAiMessage(
          pendingMessageId,
          createAiAssistantMessage(getAiActionLabel(this.appLanguage, 'custom'), failureText, pendingMessageId, false)
        );
        return;
      }
      const context = await getWorkspaceAiEditorContext(this.editorController, this.isEditorReady);
      this.applyAiContext(context);
      const content = await requestAiFreeformCompletion(this.appLanguage, prompt, context, config);
      this.aiResultText = content;
      this.replaceAiMessage(
        pendingMessageId,
        createAiAssistantMessage(getAiActionLabel(this.appLanguage, 'custom'), content, pendingMessageId)
      );
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'runAiInputPrompt failed: %{public}s', JSON.stringify(err));
      const failureText = formatAiRequestError(this.appLanguage, err as Object);
      this.aiResultText = failureText;
      this.replaceAiMessage(
        pendingMessageId,
        createAiAssistantMessage(getAiActionLabel(this.appLanguage, 'custom'), failureText, pendingMessageId, false)
      );
    } finally {
      this.aiBusy = false;
    }
  }

  private async insertAiResult(messageId: string = this.aiActiveMessageId): Promise<void> {
    const content = this.getAiMessageContentById(messageId);
    if (!content) {
      return;
    }
    this.selectAiMessage(messageId);
    try {
      await insertWorkspaceAiTextAtCursor(this.editorController, this.isEditorReady, content);
      await this.refreshAiContext();
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'insertAiResult failed: %{public}s', JSON.stringify(err));
    }
  }

  private async replaceSelectionWithAiResult(messageId: string = this.aiActiveMessageId): Promise<void> {
    const content = this.getAiMessageContentById(messageId);
    if (!content || !this.aiCanReplaceSelection) {
      return;
    }
    this.selectAiMessage(messageId);
    try {
      await replaceWorkspaceAiSelection(this.editorController, this.isEditorReady, content);
      await this.refreshAiContext();
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'replaceSelectionWithAiResult failed: %{public}s', JSON.stringify(err));
    }
  }

  private async appendAiResultToDocument(messageId: string = this.aiActiveMessageId): Promise<void> {
    const content = this.getAiMessageContentById(messageId);
    if (!content) {
      return;
    }
    this.selectAiMessage(messageId);
    try {
      await appendWorkspaceAiTextToDocument(this.editorController, this.isEditorReady, '\n\n' + content);
      await this.refreshAiContext();
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'appendAiResultToDocument failed: %{public}s', JSON.stringify(err));
    }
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

  private changeLanguage(lang: string): void {
    const normalized = normalizeAppLanguage(lang);
    if (this.appLanguage === normalized) {
      return;
    }
    this.appLanguage = normalized;
    this.aiActions = createAiPanelActions(normalized);
    this.fileAccessUi = getFileAccessUiConfig(this.runtimeDeviceType, this.appLanguage);
    this.aiAutoSyncHint = getAiPanelAutoSyncHint(this.appLanguage, this.aiVisible);
    this.persistWorkspacePreferences();
    if (this.aiVisible) {
      void this.refreshAiContext();
    }
  }

  private getActiveFileName(): string {
    return this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length ?
      this.openFiles[this.activeTabIndex].name : '';
  }

  private getActiveFileOriginStatus(): string {
    return resolveActiveFileOriginStatus(this.openFiles, this.activeTabIndex, this.appLanguage);
  }

  private getCurrentFileMenuSaveLabel(): string {
    return resolveCurrentFileMenuSaveLabel(
      this.fileAccessUi,
      this.runtimeDeviceType,
      this.openFiles,
      this.activeTabIndex,
      this.appLanguage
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
    await this.fileController.openFilePicker();
  }

  private async continueImportCopyOpen(): Promise<void> {
    await this.fileController.continueImportCopyOpen();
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
    handlers.showUnsavedDialog = (
      fileName: string,
      onSave: () => void,
      onDontSave: () => void,
      onCancel?: () => void
    ): void => {
      showUnsavedTabDialog(this.appLanguage, fileName, onSave, onDontSave, onCancel);
    };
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
    return await this.fileController.saveFileAt(index);
  }

  private async saveFileAsAt(index: number): Promise<boolean> {
    return await this.fileController.saveFileAsAt(index);
  }

  private async saveCurrentFile() {
    await this.fileController.saveCurrentFile();
  }

  private async saveCurrentFileToSecondaryTarget() {
    await this.fileController.saveCurrentFileToSecondaryTarget();
  }

  private async exportCurrentPdf() {
    try {
      await this.fileController.exportCurrentPdf();
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Export PDF failed: %{public}s', JSON.stringify(err));
      showPdfExportFailedDialog(this.appLanguage, String(err));
    }
  }

  // ---------- new file ----------

  private createNewFileFromTemplate(option: NewFileTemplateOption): void {
    this.fileController.createNewFileFromTemplate(option);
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
    showDeleteNodeDialog(this.appLanguage, node.name, node.isDir, (): void => this.doDeleteNode(index), this.getDeleteNodeDetailMessage(node));
  }

  private getDeleteNodeDetailMessage(node: TreeNode): string {
    return getMobileDeleteNodeDetailMessage(node, this.filesDir, this.appLanguage);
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
      this.appLanguage,
      this.hoveredItem,
      (value: string) => { this.applyMenuState(createHoveredMenuState(this.openMenu, this.menuOffsetX, value)); },
      this.fileAccessUi.fileMenuOpenLabel,
      this.getCurrentFileMenuSaveLabel(),
      this.getCurrentFileMenuSecondarySaveLabel(),
      this.getCurrentFileMenuSecondarySaveShortcut(),
      this.fileAccessUi.fileMenuSaveAsLabel,
      () => { this.applyMenuState(createClearedMenuState(this.menuOffsetX)); this.openNewFilePanel(this.filesDir); },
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
      this.appLanguage,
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
      this.appLanguage,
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
      this.appLanguage,
      this.hoveredItem,
      (value: string) => { this.applyMenuState(createHoveredMenuState(this.openMenu, this.menuOffsetX, value)); },
      () => {
        this.applyMenuState(createClearedMenuState(this.menuOffsetX));
        this.openFileSavingHelpPanel();
      },
      () => {
        this.openAboutPanel();
      }
    )
  }

  @Builder
  treeContextMenuBuilder() {
    TreeContextMenuBuilder(
      this.c(),
      this.appLanguage,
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

        Text(t(this.appLanguage, 'menu_file'))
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

        Text(t(this.appLanguage, 'menu_edit'))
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

        Text(t(this.appLanguage, 'menu_view'))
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

        Text(t(this.appLanguage, 'menu_help'))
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
      Stack() {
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

          Column() {
            Text('AI')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.aiVisible ? this.c().foreground : this.c().secondary)
              .fontFamily('monospace')
          }
          .width(48)
          .height(48)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .borderWidth({ left: 2 })
          .borderColor(this.aiVisible ? this.c().accent : Color.Transparent)
          .onClick(() => {
            this.toggleAiPanelFromActivity();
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
                this.printWarmupController.schedule();
              })

            if (this.editorBooting) {
              Column() {
                Text(t(this.appLanguage, 'loading_workspace'))
                  .fontSize(14)
                  .fontColor(this.c().secondary)
                Text(this.activeTabIndex >= 0 && this.activeTabIndex < this.openFiles.length ? this.openFiles[this.activeTabIndex].name : t(this.appLanguage, 'preparing_file'))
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

        if (this.aiVisible) {
          Stack() {
            Column()
              .width(1)
              .height('100%')
              .backgroundColor(this.aiPanelResizing ? this.c().accent : this.c().divider)
          }
          .width(10)
          .height('100%')
          .backgroundColor(this.aiPanelResizing ? this.c().hover : Color.Transparent)
          .gesture(
            PanGesture({ direction: PanDirection.Horizontal, distance: 1 })
              .onActionStart(() => {
                this.beginAiPanelResize();
              })
              .onActionUpdate((event) => {
                this.updateAiPanelResize(event.offsetX);
              })
              .onActionEnd(() => {
                this.finishAiPanelResize();
              })
              .onActionCancel(() => {
                this.finishAiPanelResize();
              })
          )

          AiPanel({
            colors: this.c(),
            appLanguage: this.appLanguage,
            markdownFontSize: this.aiMarkdownFontSize,
            title: getAiPanelTitle(this.appLanguage),
            subtitle: getAiPanelSubtitle(this.appLanguage),
            contextBadge: this.aiContextBadge,
            autoSyncHint: this.aiAutoSyncHint,
            selectionPreview: this.aiSelectionPreview,
            emptyHint: getAiPanelEmptyHint(this.appLanguage),
              busy: this.aiBusy,
              runtimeDeviceType: this.runtimeDeviceType,
              actions: this.aiActions,
              sessions: this.aiSessions,
              activeSessionId: this.aiActiveSessionId,
              messages: this.aiMessages,
              renderVersion: this.aiMessageRenderVersion,
              activeMessageId: this.aiActiveMessageId,
              canReplaceSelection: this.aiCanReplaceSelection,
            inputText: this.aiInputText,
            inputPlaceholder: getAiPanelInputPlaceholder(this.appLanguage),
            preferredWidth: this.aiPanelWidth,
            sessionManagerVisible: this.aiSessionManagerVisible,
              onRunAction: (id: string) => { void this.runAiAction(id); },
            onSelectMessage: (id: string) => { this.selectAiMessage(id); },
            onInsertMessage: (id: string) => { void this.insertAiResult(id); },
            onReplaceMessage: (id: string) => { void this.replaceSelectionWithAiResult(id); },
              onAppendMessage: (id: string) => { void this.appendAiResultToDocument(id); },
              onInputChange: (value: string) => { this.aiInputText = value; },
              onSendInput: () => { void this.runAiInputPrompt(); },
              onSelectSession: (id: string) => { this.switchAiSession(id); },
              onNewSession: () => { this.createNewAiSession(); },
              onDeleteSession: (id: string) => { this.deleteAiSession(id); },
              onOpenSessionManager: () => { this.openAiSessionManager(); },
              onCloseSessionManager: () => { this.closeAiSessionManager(); },
              onClose: () => { this.closeAiPanel(); }
            })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.c().editor)
      .onAreaChange((_old: Area, newArea: Area) => {
        this.workspaceBodyWidth = Number(newArea.width);
      })

      if (this.aiVisible && this.aiPanelResizing) {
        Column()
          .width(2)
          .height('100%')
          .backgroundColor(this.c().accent)
          .position({ x: this.getAiResizePreviewLineX(), y: 0 })
          .hitTestBehavior(HitTestMode.None)
      }

      if (this.aiPanelExpansionMaskVisible) {
        Column()
          .width(this.aiPanelExpansionMaskWidth)
          .height('100%')
          .backgroundColor(this.c().editor)
          .position({ x: Math.max(48, this.workspaceBodyWidth - this.aiPanelExpansionMaskWidth), y: 0 })
          .hitTestBehavior(HitTestMode.None)
      }

      }
      .width('100%')
      .layoutWeight(1)
      .backgroundColor(this.c().editor)

      // ===== Status Bar =====
      Row() {
        Text(this.getActiveFileOriginStatus() ? `\u2630 ${this.getActiveFileOriginStatus()}` : `\u2630 ${t(this.appLanguage, 'status_default')}`)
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

          Text(`${t(this.appLanguage, 'status_zoom')} ${this.workspaceZoom}%`)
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

        Text(this.currentTheme === 'light' ? `\u263E ${t(this.appLanguage, 'status_switch_to_dark')}` : `\u2600 ${t(this.appLanguage, 'status_switch_to_light')}`)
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

    if (this.settingsVisible) {
      Column() {
        SettingsPanel({
          colors: this.c(),
          currentTheme: this.currentTheme,
          appLanguage: this.appLanguage,
          aiBaseUrl: this.aiBaseUrl,
          aiModel: this.aiModel,
          aiApiKey: this.aiApiKey,
          aiMarkdownFontSize: this.aiMarkdownFontSize,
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
          onLanguageChange: (lang: string) => { this.changeLanguage(lang); },
          onAiBaseUrlChange: (value: string) => {
            this.aiBaseUrl = value;
            this.persistWorkspacePreferences();
          },
          onAiModelChange: (value: string) => {
            this.aiModel = value;
            this.persistWorkspacePreferences();
          },
          onAiApiKeyChange: (value: string) => {
            this.aiApiKey = value;
            this.persistWorkspacePreferences();
          },
          onAiMarkdownFontSizeDown: () => { this.adjustAiMarkdownFontSize(-1); },
          onAiMarkdownFontSizeUp: () => { this.adjustAiMarkdownFontSize(1); },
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
          appLanguage: this.appLanguage,
          title: t(this.appLanguage, 'new_file_title'),
          options: getNewFileTemplateOptions(this.appLanguage),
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
        this.appLanguage,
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
          appLanguage: this.appLanguage,
          title: this.fileAccessUi.firstLaunchTitle,
          sections: this.fileAccessUi.helpSections,
          showClose: false,
          showFooter: true,
          primaryLabel: t(this.appLanguage, 'notice_continue'),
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
          appLanguage: this.appLanguage,
          title: t(this.appLanguage, 'imported_copy_title'),
          message: getImportCopyNoticeMessage(this.appLanguage),
          skipChecked: this.skipImportCopyNotice,
          primaryLabel: t(this.appLanguage, 'notice_continue'),
          secondaryLabel: t(this.appLanguage, 'notice_cancel'),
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
          appLanguage: this.appLanguage,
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

    if (this.aboutPanelVisible) {
      Column() {
        AboutPanel({
          colors: this.c(),
          appLanguage: this.appLanguage,
          onClose: (): void => { this.closeAboutPanel(); }
        })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .backgroundColor('#80000000')
      .zIndex(903)
    }

    // ===== Floating Menu Overlay =====
    if (this.openMenu !== '') {
      // Click-away layer
      Column() {}
        .width('100%')
        .height('100%')
        .onClick(() => {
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
