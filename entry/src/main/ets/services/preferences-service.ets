import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { decodeDisplayName, getFileName } from '../helpers/path-helpers';
import { OpenFile, RecentFileItem, RecentWorkspaceItem, StoredAiChatMessage, StoredAiChatSession, WorkspacePreferencesState } from '../models/editor-models';
import { ImportedFileLink } from '../models/imported-file-models';
import {
  PDF_EXPORT_DEFAULT_FONT_SIZE,
  PDF_EXPORT_DEFAULT_LINE_HEIGHT,
  PDF_EXPORT_DEFAULT_MARGIN_HORIZONTAL,
  PDF_EXPORT_DEFAULT_MARGIN_VERTICAL
} from '../models/pdf-export-models';
import { normalizeImportedFileLinks } from './imported-file-link-service';
import { normalizeAppLanguage } from './localization-service';

const STORE_NAME = 'mdkit_workspace_preferences';
const KEY_THEME = 'currentTheme';
const KEY_APP_LANGUAGE = 'appLanguage';
const KEY_AI_BASE_URL = 'aiBaseUrl';
const KEY_AI_API_KEY = 'aiApiKey';
const KEY_AI_MODEL = 'aiModel';
const KEY_AI_MARKDOWN_FONT_SIZE = 'aiMarkdownFontSize';
const KEY_AI_CHAT_SESSIONS = 'aiChatSessions';
const KEY_AI_ACTIVE_SESSION_ID = 'aiActiveSessionId';
const KEY_AI_CHAT_MESSAGES = 'aiChatMessages';
const KEY_AI_ACTIVE_MESSAGE_ID = 'aiActiveMessageId';
const KEY_THEME_DEFAULT_MIGRATION = 'themeDefaultMigration20260422';
const KEY_TREE_VISIBLE = 'treeVisible';
const KEY_TREE_WIDTH = 'treeWidth';
const KEY_PREVIEW_COLLAPSED = 'previewCollapsed';
const KEY_EDITOR_WEIGHT = 'editorWeight';
const KEY_WORKSPACE_ZOOM = 'workspaceZoom';
const KEY_EDITOR_FONT_SIZE = 'editorFontSize';
const KEY_EDITOR_LINE_HEIGHT = 'editorLineHeight';
const KEY_PDF_MARGIN_VERTICAL = 'pdfMarginVertical';
const KEY_PDF_MARGIN_HORIZONTAL = 'pdfMarginHorizontal';
const KEY_PDF_FONT_SIZE = 'pdfFontSize';
const KEY_PDF_LINE_HEIGHT = 'pdfLineHeight';
const KEY_RECENT_FILES = 'recentFiles';
const KEY_EXPLORER_FILES = 'explorerFiles';
const KEY_IMPORTED_FILE_LINKS = 'importedFileLinks';
const KEY_WORKSPACE_ROOT_URI = 'workspaceRootUri';
const KEY_WORKSPACE_ROOT_NAME = 'workspaceRootName';
const KEY_RECENT_WORKSPACES = 'recentWorkspaces';
const KEY_SKIP_FIRST_LAUNCH_FILE_MODE_NOTICE = 'skipFirstLaunchFileModeNotice';
const KEY_SKIP_IMPORT_COPY_NOTICE = 'skipImportCopyNotice';
const MAX_RECENT_FILES = 8;
const MAX_RECENT_WORKSPACES = 8;
const MAX_AI_CHAT_MESSAGES = 40;
const MAX_AI_CHAT_SESSIONS = 12;

function clampNumber(value: number, min: number, max: number, fallback: number): number {
  if (isNaN(value)) {
    return fallback;
  }
  return Math.max(min, Math.min(max, Math.round(value)));
}

function getStore(context: common.Context): preferences.Preferences {
  return preferences.getPreferencesSync(context, { name: STORE_NAME });
}

function valueAsString(value: preferences.ValueType, fallback: string): string {
  return typeof value === 'string' ? value : fallback;
}

function valueAsBoolean(value: preferences.ValueType, fallback: boolean): boolean {
  return typeof value === 'boolean' ? value : fallback;
}

function valueAsNumber(value: preferences.ValueType, fallback: number): number {
  return typeof value === 'number' ? value : fallback;
}

function createRecentFileItem(name: string, uri: string, lastOpenedAt: number): RecentFileItem {
  const item = new RecentFileItem();
  item.name = decodeDisplayName(name || getFileName(uri));
  item.uri = uri;
  item.lastOpenedAt = lastOpenedAt;
  return item;
}

function createRecentWorkspaceItem(name: string, uri: string, lastOpenedAt: number): RecentWorkspaceItem {
  const item = new RecentWorkspaceItem();
  item.name = decodeDisplayName(name || getFileName(uri));
  item.uri = uri;
  item.lastOpenedAt = lastOpenedAt;
  return item;
}

export function normalizeRecentFiles(items: RecentFileItem[]): RecentFileItem[] {
  const normalized: RecentFileItem[] = [];
  const seen: string[] = [];
  for (const item of items) {
    if (!item || !item.uri || seen.includes(item.uri)) {
      continue;
    }
    seen.push(item.uri);
    normalized.push(createRecentFileItem(item.name, item.uri, item.lastOpenedAt || 0));
    if (normalized.length >= MAX_RECENT_FILES) {
      break;
    }
  }
  return normalized;
}

export function rememberRecentFile(items: RecentFileItem[], file: OpenFile): RecentFileItem[] {
  if (!file || !file.uri) {
    return normalizeRecentFiles(items);
  }
  const next: RecentFileItem[] = [createRecentFileItem(file.name, file.uri, Date.now())];
  for (const item of items) {
    if (item.uri !== file.uri) {
      next.push(item);
    }
  }
  return normalizeRecentFiles(next);
}

export function normalizeRecentWorkspaces(items: RecentWorkspaceItem[]): RecentWorkspaceItem[] {
  const normalized: RecentWorkspaceItem[] = [];
  const seen: string[] = [];
  for (const item of items) {
    if (!item || !item.uri || seen.includes(item.uri)) {
      continue;
    }
    seen.push(item.uri);
    normalized.push(createRecentWorkspaceItem(item.name, item.uri, item.lastOpenedAt || 0));
    if (normalized.length >= MAX_RECENT_WORKSPACES) {
      break;
    }
  }
  return normalized;
}

export function rememberRecentWorkspace(
  items: RecentWorkspaceItem[],
  uri: string,
  name: string
): RecentWorkspaceItem[] {
  if (!uri) {
    return normalizeRecentWorkspaces(items);
  }
  const next: RecentWorkspaceItem[] = [createRecentWorkspaceItem(name, uri, Date.now())];
  for (const item of items) {
    if (item.uri !== uri) {
      next.push(item);
    }
  }
  return normalizeRecentWorkspaces(next);
}

function parseRecentFiles(raw: string): RecentFileItem[] {
  try {
    const parsed = JSON.parse(raw) as RecentFileItem[];
    if (!Array.isArray(parsed)) {
      return [];
    }
    return normalizeRecentFiles(parsed);
  } catch (_) {
    return [];
  }
}

function parseRecentWorkspaces(raw: string): RecentWorkspaceItem[] {
  try {
    const parsed = JSON.parse(raw) as RecentWorkspaceItem[];
    if (!Array.isArray(parsed)) {
      return [];
    }
    return normalizeRecentWorkspaces(parsed);
  } catch (_) {
    return [];
  }
}

function parseExplorerFiles(raw: string): string[] {
  try {
    const parsed = JSON.parse(raw) as string[];
    if (!Array.isArray(parsed)) {
      return [];
    }
    const normalized: string[] = [];
    for (const item of parsed) {
      if (typeof item !== 'string' || !item || normalized.includes(item)) {
        continue;
      }
      normalized.push(item);
    }
    return normalized;
  } catch (_) {
    return [];
  }
}

function parseImportedFileLinks(raw: string): ImportedFileLink[] {
  try {
    const parsed = JSON.parse(raw) as ImportedFileLink[];
    if (!Array.isArray(parsed)) {
      return [];
    }
    return normalizeImportedFileLinks(parsed);
  } catch (_) {
    return [];
  }
}

function parseAiChatMessages(raw: string): StoredAiChatMessage[] {
  try {
    const parsed = JSON.parse(raw) as StoredAiChatMessage[];
    if (!Array.isArray(parsed)) {
      return [];
    }
    const normalized: StoredAiChatMessage[] = [];
    for (const item of parsed) {
      if (!item || typeof item.id !== 'string' || !item.id) {
        continue;
      }
      const next = new StoredAiChatMessage();
      next.id = item.id;
      next.role = item.role === 'user' ? 'user' : 'assistant';
      next.title = typeof item.title === 'string' ? item.title : '';
      next.content = typeof item.content === 'string' ? item.content : '';
      next.writable = typeof item.writable === 'boolean' ? item.writable : false;
      normalized.push(next);
      if (normalized.length >= MAX_AI_CHAT_MESSAGES) {
        break;
      }
    }
    return normalized;
  } catch (_) {
    return [];
  }
}

function parseAiChatSessions(raw: string): StoredAiChatSession[] {
  try {
    const parsed = JSON.parse(raw) as StoredAiChatSession[];
    if (!Array.isArray(parsed)) {
      return [];
    }
    const normalized: StoredAiChatSession[] = [];
    for (const item of parsed) {
      if (!item || typeof item.id !== 'string' || !item.id) {
        continue;
      }
      const next = new StoredAiChatSession();
      next.id = item.id;
      next.title = typeof item.title === 'string' ? item.title : '';
      next.updatedAt = typeof item.updatedAt === 'number' ? item.updatedAt : 0;
      next.messages = parseAiChatMessages(JSON.stringify(item.messages || []));
      normalized.push(next);
      if (normalized.length >= MAX_AI_CHAT_SESSIONS) {
        break;
      }
    }
    return normalized;
  } catch (_) {
    return [];
  }
}

export function loadWorkspacePreferences(context: common.Context): WorkspacePreferencesState {
  const state = new WorkspacePreferencesState();
  try {
    const store = getStore(context);
    const themeDefaultMigrated = valueAsBoolean(store.getSync(KEY_THEME_DEFAULT_MIGRATION, false), false);
    if (themeDefaultMigrated) {
      const theme = valueAsString(store.getSync(KEY_THEME, state.currentTheme), state.currentTheme);
      state.currentTheme = theme === 'light' ? 'light' : 'dark';
    } else {
      state.currentTheme = 'dark';
      store.putSync(KEY_THEME, 'dark');
      store.putSync(KEY_THEME_DEFAULT_MIGRATION, true);
      store.flushSync();
    }
    state.appLanguage = normalizeAppLanguage(valueAsString(store.getSync(KEY_APP_LANGUAGE, state.appLanguage), state.appLanguage));
    state.aiBaseUrl = valueAsString(store.getSync(KEY_AI_BASE_URL, state.aiBaseUrl), state.aiBaseUrl);
    state.aiApiKey = valueAsString(store.getSync(KEY_AI_API_KEY, state.aiApiKey), state.aiApiKey);
    state.aiModel = valueAsString(store.getSync(KEY_AI_MODEL, state.aiModel), state.aiModel);
    state.aiMarkdownFontSize = clampNumber(
      valueAsNumber(store.getSync(KEY_AI_MARKDOWN_FONT_SIZE, state.aiMarkdownFontSize), state.aiMarkdownFontSize),
      9,
      24,
      state.aiMarkdownFontSize
    );
    state.aiChatSessions = parseAiChatSessions(valueAsString(store.getSync(KEY_AI_CHAT_SESSIONS, '[]'), '[]'));
    state.aiActiveSessionId = valueAsString(store.getSync(KEY_AI_ACTIVE_SESSION_ID, ''), '');
    state.aiChatMessages = parseAiChatMessages(valueAsString(store.getSync(KEY_AI_CHAT_MESSAGES, '[]'), '[]'));
    state.aiActiveMessageId = valueAsString(store.getSync(KEY_AI_ACTIVE_MESSAGE_ID, ''), '');
    state.treeVisible = valueAsBoolean(store.getSync(KEY_TREE_VISIBLE, state.treeVisible), state.treeVisible);
    state.treeWidth = clampNumber(valueAsNumber(store.getSync(KEY_TREE_WIDTH, state.treeWidth), state.treeWidth), 0, 560, state.treeWidth);
    state.previewCollapsed = valueAsBoolean(store.getSync(KEY_PREVIEW_COLLAPSED, state.previewCollapsed), state.previewCollapsed);
    state.editorWeight = clampNumber(valueAsNumber(store.getSync(KEY_EDITOR_WEIGHT, state.editorWeight), state.editorWeight), 15, 85, state.editorWeight);
    state.workspaceZoom = clampNumber(valueAsNumber(store.getSync(KEY_WORKSPACE_ZOOM, state.workspaceZoom), state.workspaceZoom), 80, 125, state.workspaceZoom);
    state.editorFontSize = clampNumber(valueAsNumber(store.getSync(KEY_EDITOR_FONT_SIZE, state.editorFontSize), state.editorFontSize), 11, 24, state.editorFontSize);
    state.editorLineHeight = clampNumber(valueAsNumber(store.getSync(KEY_EDITOR_LINE_HEIGHT, state.editorLineHeight), state.editorLineHeight), 16, 36, state.editorLineHeight);
    state.pdfMarginVertical = clampNumber(valueAsNumber(store.getSync(KEY_PDF_MARGIN_VERTICAL, state.pdfMarginVertical), state.pdfMarginVertical), 0, 60, state.pdfMarginVertical);
    state.pdfMarginHorizontal = clampNumber(valueAsNumber(store.getSync(KEY_PDF_MARGIN_HORIZONTAL, state.pdfMarginHorizontal), state.pdfMarginHorizontal), 0, 60, state.pdfMarginHorizontal);
    state.pdfFontSize = clampNumber(valueAsNumber(store.getSync(KEY_PDF_FONT_SIZE, state.pdfFontSize), state.pdfFontSize), 10, 24, state.pdfFontSize);
    state.pdfLineHeight = clampNumber(valueAsNumber(store.getSync(KEY_PDF_LINE_HEIGHT, state.pdfLineHeight), state.pdfLineHeight), 120, 220, state.pdfLineHeight);
    state.recentFiles = parseRecentFiles(valueAsString(store.getSync(KEY_RECENT_FILES, '[]'), '[]'));
    state.explorerFiles = parseExplorerFiles(valueAsString(store.getSync(KEY_EXPLORER_FILES, '[]'), '[]'));
    state.importedFileLinks = parseImportedFileLinks(valueAsString(store.getSync(KEY_IMPORTED_FILE_LINKS, '[]'), '[]'));
    state.workspaceRootUri = valueAsString(store.getSync(KEY_WORKSPACE_ROOT_URI, ''), '');
    state.workspaceRootName = valueAsString(store.getSync(KEY_WORKSPACE_ROOT_NAME, ''), '');
    state.recentWorkspaces = parseRecentWorkspaces(valueAsString(store.getSync(KEY_RECENT_WORKSPACES, '[]'), '[]'));
    state.skipFirstLaunchFileModeNotice = valueAsBoolean(
      store.getSync(KEY_SKIP_FIRST_LAUNCH_FILE_MODE_NOTICE, state.skipFirstLaunchFileModeNotice),
      state.skipFirstLaunchFileModeNotice
    );
    state.skipImportCopyNotice = valueAsBoolean(
      store.getSync(KEY_SKIP_IMPORT_COPY_NOTICE, state.skipImportCopyNotice),
      state.skipImportCopyNotice
    );
  } catch (_) {
    return state;
  }
  return state;
}

export function saveWorkspacePreferences(context: common.Context, state: WorkspacePreferencesState): void {
  try {
    const store = getStore(context);
    store.putSync(KEY_THEME, state.currentTheme === 'light' ? 'light' : 'dark');
    store.putSync(KEY_APP_LANGUAGE, normalizeAppLanguage(state.appLanguage));
    store.putSync(KEY_AI_BASE_URL, state.aiBaseUrl);
    store.putSync(KEY_AI_API_KEY, state.aiApiKey);
    store.putSync(KEY_AI_MODEL, state.aiModel);
    store.putSync(KEY_AI_MARKDOWN_FONT_SIZE, clampNumber(state.aiMarkdownFontSize, 9, 24, 17));
    store.putSync(KEY_AI_CHAT_SESSIONS, JSON.stringify(state.aiChatSessions.slice(-MAX_AI_CHAT_SESSIONS)));
    store.putSync(KEY_AI_ACTIVE_SESSION_ID, state.aiActiveSessionId);
    store.putSync(KEY_AI_CHAT_MESSAGES, JSON.stringify(state.aiChatMessages.slice(-MAX_AI_CHAT_MESSAGES)));
    store.putSync(KEY_AI_ACTIVE_MESSAGE_ID, state.aiActiveMessageId);
    store.putSync(KEY_TREE_VISIBLE, state.treeVisible);
    store.putSync(KEY_TREE_WIDTH, clampNumber(state.treeWidth, 0, 560, 160));
    store.putSync(KEY_PREVIEW_COLLAPSED, state.previewCollapsed);
    store.putSync(KEY_EDITOR_WEIGHT, clampNumber(state.editorWeight, 15, 85, 50));
    store.putSync(KEY_WORKSPACE_ZOOM, clampNumber(state.workspaceZoom, 80, 125, 84));
    store.putSync(KEY_EDITOR_FONT_SIZE, clampNumber(state.editorFontSize, 11, 24, 14));
    store.putSync(KEY_EDITOR_LINE_HEIGHT, clampNumber(state.editorLineHeight, 16, 36, 22));
    store.putSync(KEY_PDF_MARGIN_VERTICAL, clampNumber(state.pdfMarginVertical, 0, 60, PDF_EXPORT_DEFAULT_MARGIN_VERTICAL));
    store.putSync(KEY_PDF_MARGIN_HORIZONTAL, clampNumber(state.pdfMarginHorizontal, 0, 60, PDF_EXPORT_DEFAULT_MARGIN_HORIZONTAL));
    store.putSync(KEY_PDF_FONT_SIZE, clampNumber(state.pdfFontSize, 10, 24, PDF_EXPORT_DEFAULT_FONT_SIZE));
    store.putSync(KEY_PDF_LINE_HEIGHT, clampNumber(state.pdfLineHeight, 120, 220, PDF_EXPORT_DEFAULT_LINE_HEIGHT));
    store.putSync(KEY_RECENT_FILES, JSON.stringify(normalizeRecentFiles(state.recentFiles)));
    store.putSync(KEY_EXPLORER_FILES, JSON.stringify(state.explorerFiles));
    store.putSync(KEY_IMPORTED_FILE_LINKS, JSON.stringify(normalizeImportedFileLinks(state.importedFileLinks)));
    store.putSync(KEY_WORKSPACE_ROOT_URI, state.workspaceRootUri);
    store.putSync(KEY_WORKSPACE_ROOT_NAME, state.workspaceRootName);
    store.putSync(KEY_RECENT_WORKSPACES, JSON.stringify(normalizeRecentWorkspaces(state.recentWorkspaces)));
    store.putSync(KEY_SKIP_FIRST_LAUNCH_FILE_MODE_NOTICE, state.skipFirstLaunchFileModeNotice);
    store.putSync(KEY_SKIP_IMPORT_COPY_NOTICE, state.skipImportCopyNotice);
    store.flushSync();
  } catch (_) {
  }
}
