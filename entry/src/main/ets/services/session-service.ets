import { EditorSessionState, ExplorerDeleteResult, OpenFile } from '../models/editor-models';

export function findOpenFileIndex(openFiles: OpenFile[], uri: string): number {
  if (!uri) {
    return -1;
  }
  return openFiles.findIndex((file: OpenFile) => file.uri === uri);
}

export function appendAndActivateOpenFile(state: EditorSessionState, file: OpenFile): number {
  syncActiveFileContent(state);
  state.openFiles.push(file);
  state.openFiles = [...state.openFiles];
  state.activeTabIndex = state.openFiles.length - 1;
  state.currentContent = file.content;
  return state.activeTabIndex;
}

export function getFileContentForSave(state: EditorSessionState, index: number): string {
  if (index < 0 || index >= state.openFiles.length) {
    return '';
  }
  return index === state.activeTabIndex ? state.currentContent : state.openFiles[index].content;
}

export function markOpenFileSaved(openFiles: OpenFile[], index: number, content?: string): OpenFile[] {
  if (index < 0 || index >= openFiles.length) {
    return openFiles;
  }
  if (content !== undefined) {
    openFiles[index].content = content;
  }
  openFiles[index].isModified = false;
  return [...openFiles];
}

export function updateOpenFileAfterSaveAs(openFiles: OpenFile[], index: number, uri: string, name: string, content: string): OpenFile[] {
  if (index < 0 || index >= openFiles.length || !uri) {
    return openFiles;
  }
  openFiles[index].uri = uri;
  openFiles[index].name = name;
  openFiles[index].content = content;
  openFiles[index].isModified = false;
  return [...openFiles];
}

export function syncActiveFileContent(state: EditorSessionState): void {
  if (state.activeTabIndex >= 0 && state.activeTabIndex < state.openFiles.length) {
    state.openFiles[state.activeTabIndex].content = state.currentContent;
  }
}

export function switchToTab(state: EditorSessionState, index: number): boolean {
  if (index < 0 || index >= state.openFiles.length) {
    return false;
  }
  syncActiveFileContent(state);
  state.activeTabIndex = index;
  state.currentContent = state.openFiles[index].content;
  return true;
}

export function closeTabInSession(state: EditorSessionState, index: number): boolean {
  if (index < 0 || index >= state.openFiles.length) {
    return false;
  }
  syncActiveFileContent(state);
  const wasActiveTab = index === state.activeTabIndex;
  state.openFiles.splice(index, 1);
  if (state.openFiles.length === 0) {
    state.activeTabIndex = -1;
    state.currentContent = '';
    return true;
  }
  if (wasActiveTab) {
    state.activeTabIndex = Math.min(index, state.openFiles.length - 1);
  } else if (index < state.activeTabIndex) {
    state.activeTabIndex = Math.max(0, state.activeTabIndex - 1);
  }
  state.currentContent = state.openFiles[state.activeTabIndex].content;
  return true;
}

export function removeTabsByPath(state: EditorSessionState, path: string): boolean {
  let changed = false;
  for (let i = state.openFiles.length - 1; i >= 0; i--) {
    if (state.openFiles[i].uri === path) {
      state.openFiles.splice(i, 1);
      changed = true;
    }
  }
  return changed;
}

export function removeTabsByPathPrefix(state: EditorSessionState, pathPrefix: string): boolean {
  let changed = false;
  for (let i = state.openFiles.length - 1; i >= 0; i--) {
    if (state.openFiles[i].uri === pathPrefix || state.openFiles[i].uri.startsWith(pathPrefix + '/')) {
      state.openFiles.splice(i, 1);
      changed = true;
    }
  }
  return changed;
}

export function normalizeActiveTab(state: EditorSessionState): void {
  if (state.openFiles.length === 0) {
    state.activeTabIndex = -1;
    state.currentContent = '';
    return;
  }
  if (state.activeTabIndex >= state.openFiles.length) {
    state.activeTabIndex = state.openFiles.length - 1;
  }
  state.currentContent = state.openFiles[state.activeTabIndex].content;
}

export function removeTabsForExplorerDelete(state: EditorSessionState, result: ExplorerDeleteResult): boolean {
  if (!result.deletedPath) {
    return false;
  }
  const changed = result.isDir ?
    removeTabsByPathPrefix(state, result.deletedPath) :
    removeTabsByPath(state, result.deletedPath);
  if (!changed) {
    return false;
  }
  normalizeActiveTab(state);
  return true;
}
