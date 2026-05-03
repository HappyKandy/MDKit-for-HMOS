import { ImportedFileLink } from './imported-file-models';

export class StoredAiChatMessage {
  id: string = '';
  role: string = 'assistant';
  title: string = '';
  content: string = '';
  writable: boolean = false;
}

export class StoredAiChatSession {
  id: string = '';
  title: string = '';
  updatedAt: number = 0;
  messages: StoredAiChatMessage[] = [];
}

export class OpenFile {
  name: string = '';
  uri: string = '';
  content: string = '';
  isModified: boolean = false;
  fileOrigin: string = 'workspace';
  originalSourceUri: string = '';
  originalSyncState: string = 'synced';
}

export class TreeNode {
  name: string = '';
  uri: string = '';
  isDir: boolean = false;
  depth: number = 0;
  expanded: boolean = false;
  explorerSection: string = 'linked';
}

export class WorkspaceTabItem {
  name: string = '';
  isModified: boolean = false;
  originBadge: string = '';
  syncMarker: string = '';
}

export class EditorSessionState {
  openFiles: OpenFile[] = [];
  activeTabIndex: number = -1;
  currentContent: string = '';
}

export class TreeClipboardState {
  path: string = '';
  name: string = '';
  isDir: boolean = false;
}

export class ExplorerDeleteResult {
  deletedPath: string = '';
  isDir: boolean = false;
  treeNodes: TreeNode[] = [];
}

export class WorkspaceExplorerState {
  folderName: string = '';
  treeVisible: boolean = false;
  treeWidth: number = 160;
  clipboardReady: boolean = false;
  sectionedLayout: boolean = false;
  activeFileUri: string = '';
  treeNodes: TreeNode[] = [];
}

export class RecentFileItem {
  name: string = '';
  uri: string = '';
  lastOpenedAt: number = 0;
}

export class RecentWorkspaceItem {
  name: string = '';
  uri: string = '';
  lastOpenedAt: number = 0;
}

export class WorkspacePreferencesState {
  currentTheme: string = 'dark';
  appLanguage: string = 'zh';
  aiBaseUrl: string = '';
  aiApiKey: string = '';
  aiModel: string = '';
  aiMarkdownFontSize: number = 17;
  aiChatSessions: StoredAiChatSession[] = [];
  aiActiveSessionId: string = '';
  aiChatMessages: StoredAiChatMessage[] = [];
  aiActiveMessageId: string = '';
  treeVisible: boolean = true;
  treeWidth: number = 160;
  previewCollapsed: boolean = false;
  editorWeight: number = 50;
  workspaceZoom: number = 84;
  editorFontSize: number = 14;
  editorLineHeight: number = 22;
  pdfMarginVertical: number = 26;
  pdfMarginHorizontal: number = 30;
  pdfFontSize: number = 14;
  pdfLineHeight: number = 162;
  recentFiles: RecentFileItem[] = [];
  explorerFiles: string[] = [];
  importedFileLinks: ImportedFileLink[] = [];
  workspaceRootUri: string = '';
  workspaceRootName: string = '';
  recentWorkspaces: RecentWorkspaceItem[] = [];
  skipFirstLaunchFileModeNotice: boolean = false;
  skipImportCopyNotice: boolean = false;
}

export class SearchStatusState {
  count: number = 0;
  index: number = -1;
  query: string = '';
}

export class SearchCommandState {
  type: string = '';
  query: string = '';
  replaceText: string = '';
}
