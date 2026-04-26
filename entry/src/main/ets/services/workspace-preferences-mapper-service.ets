import { RecentFileItem, RecentWorkspaceItem, WorkspacePreferencesState } from '../models/editor-models';
import { ImportedFileLink } from '../models/imported-file-models';

export function createWorkspacePreferencesState(
  currentTheme: string,
  treeVisible: boolean,
  treeWidth: number,
  previewCollapsed: boolean,
  editorWeight: number,
  workspaceZoom: number,
  editorFontSize: number,
  editorLineHeight: number,
  pdfMarginVertical: number,
  pdfMarginHorizontal: number,
  pdfFontSize: number,
  pdfLineHeight: number,
  recentFiles: RecentFileItem[],
  explorerFiles: string[],
  importedFileLinks: ImportedFileLink[],
  workspaceRootUri: string,
  workspaceRootName: string,
  recentWorkspaces: RecentWorkspaceItem[],
  skipFirstLaunchFileModeNotice: boolean,
  skipImportCopyNotice: boolean
): WorkspacePreferencesState {
  const state = new WorkspacePreferencesState();
  state.currentTheme = currentTheme;
  state.treeVisible = treeVisible;
  state.treeWidth = treeWidth;
  state.previewCollapsed = previewCollapsed;
  state.editorWeight = editorWeight;
  state.workspaceZoom = workspaceZoom;
  state.editorFontSize = editorFontSize;
  state.editorLineHeight = editorLineHeight;
  state.pdfMarginVertical = pdfMarginVertical;
  state.pdfMarginHorizontal = pdfMarginHorizontal;
  state.pdfFontSize = pdfFontSize;
  state.pdfLineHeight = pdfLineHeight;
  state.recentFiles = [...recentFiles];
  state.explorerFiles = [...explorerFiles];
  state.importedFileLinks = [...importedFileLinks];
  state.workspaceRootUri = workspaceRootUri;
  state.workspaceRootName = workspaceRootName;
  state.recentWorkspaces = [...recentWorkspaces];
  state.skipFirstLaunchFileModeNotice = skipFirstLaunchFileModeNotice;
  state.skipImportCopyNotice = skipImportCopyNotice;
  return state;
}

export function cloneWorkspacePreferencesState(state: WorkspacePreferencesState): WorkspacePreferencesState {
  return createWorkspacePreferencesState(
    state.currentTheme,
    state.treeVisible,
    state.treeWidth,
    state.previewCollapsed,
    state.editorWeight,
    state.workspaceZoom,
    state.editorFontSize,
    state.editorLineHeight,
    state.pdfMarginVertical,
    state.pdfMarginHorizontal,
    state.pdfFontSize,
    state.pdfLineHeight,
    state.recentFiles,
    state.explorerFiles,
    state.importedFileLinks,
    state.workspaceRootUri,
    state.workspaceRootName,
    state.recentWorkspaces,
    state.skipFirstLaunchFileModeNotice,
    state.skipImportCopyNotice
  );
}
