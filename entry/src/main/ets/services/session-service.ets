import { EditorSessionState } from '../models/editor-models';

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
  state.openFiles.splice(index, 1);
  if (state.openFiles.length === 0) {
    state.activeTabIndex = -1;
    state.currentContent = '';
    return true;
  }
  if (index <= state.activeTabIndex) {
    const newIdx = Math.max(0, state.activeTabIndex - 1);
    state.activeTabIndex = newIdx;
    state.currentContent = state.openFiles[newIdx].content;
    return true;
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
