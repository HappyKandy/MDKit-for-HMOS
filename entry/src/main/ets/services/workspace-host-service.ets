import { webview } from '@kit.ArkWeb';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { DOMAIN, TAG } from '../constants/editor-constants';
import { OpenFile, TreeNode, WorkspaceExplorerState, WorkspaceTabItem } from '../models/editor-models';
import {
  setWorkspaceContent,
  setWorkspaceExplorer,
  setWorkspaceLayout,
  setWorkspaceTabs,
  setWorkspaceTheme,
  setWorkspaceZoom
} from './workspace-bridge-service';

export function syncWorkspaceContent(
  webController: webview.WebviewController,
  isReady: boolean,
  content: string
): void {
  try {
    setWorkspaceContent(webController, isReady, content);
  } catch (err) {
    hilog.error(DOMAIN, TAG, 'setWorkspaceContent failed: %{public}s', JSON.stringify(err));
  }
}

export function syncWorkspaceTheme(
  webController: webview.WebviewController,
  isReady: boolean,
  theme: string
): void {
  try {
    setWorkspaceTheme(webController, isReady, theme);
  } catch (err) {
    hilog.error(DOMAIN, TAG, 'setWorkspaceTheme failed: %{public}s', JSON.stringify(err));
  }
}

export function syncWorkspaceLayout(
  webController: webview.WebviewController,
  isReady: boolean,
  editorWeight: number,
  previewCollapsed: boolean
): void {
  try {
    setWorkspaceLayout(webController, isReady, editorWeight, previewCollapsed);
  } catch (err) {
    hilog.error(DOMAIN, TAG, 'setWorkspaceLayout failed: %{public}s', JSON.stringify(err));
  }
}

export function syncWorkspaceTabs(
  webController: webview.WebviewController,
  isReady: boolean,
  openFiles: OpenFile[],
  activeTabIndex: number
): void {
  try {
    const tabs: WorkspaceTabItem[] = openFiles.map((file: OpenFile) => {
      const tab = new WorkspaceTabItem();
      tab.name = file.name;
      tab.isModified = file.isModified;
      return tab;
    });
    setWorkspaceTabs(webController, isReady, JSON.stringify(tabs), activeTabIndex);
  } catch (err) {
    hilog.error(DOMAIN, TAG, 'setWorkspaceTabs failed: %{public}s', JSON.stringify(err));
  }
}

export function syncWorkspaceZoom(
  webController: webview.WebviewController,
  isReady: boolean,
  zoomPercent: number
): void {
  try {
    setWorkspaceZoom(webController, isReady, zoomPercent);
  } catch (err) {
    hilog.error(DOMAIN, TAG, 'setWorkspaceZoom failed: %{public}s', JSON.stringify(err));
  }
}

export function syncWorkspaceExplorer(
  webController: webview.WebviewController,
  isReady: boolean,
  folderName: string,
  treeVisible: boolean,
  treeWidth: number,
  treeNodes: TreeNode[],
  clipboardReady: boolean
): void {
  try {
    const explorerState = new WorkspaceExplorerState();
    explorerState.folderName = folderName;
    explorerState.treeVisible = treeVisible;
    explorerState.treeWidth = treeWidth;
    explorerState.clipboardReady = clipboardReady;
    explorerState.treeNodes = [...treeNodes];
    setWorkspaceExplorer(webController, isReady, JSON.stringify(explorerState));
  } catch (err) {
    hilog.error(DOMAIN, TAG, 'setWorkspaceExplorer failed: %{public}s', JSON.stringify(err));
  }
}
