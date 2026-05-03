import { webview } from '@kit.ArkWeb';
import { escapeJs } from '../helpers/editor-helpers';

export function setWorkspaceContent(
  webController: webview.WebviewController,
  isReady: boolean,
  content: string
): void {
  if (!isReady) {
    return;
  }
  const escaped = escapeJs(content);
  webController.runJavaScript(`setContent(\`${escaped}\`)`);
}

export function setWorkspaceTheme(
  webController: webview.WebviewController,
  isReady: boolean,
  colorMode: string
): void {
  if (!isReady) {
    return;
  }
  webController.runJavaScript(`setTheme('${colorMode}')`);
}

export function setWorkspaceLayout(
  webController: webview.WebviewController,
  isReady: boolean,
  editorWeight: number,
  previewCollapsed: boolean
): void {
  if (!isReady) {
    return;
  }
  webController.runJavaScript(`setLayout(${editorWeight}, ${previewCollapsed})`);
}

export function setWorkspaceTabs(
  webController: webview.WebviewController,
  isReady: boolean,
  tabsJson: string,
  activeTabIndex: number
): void {
  if (!isReady) {
    return;
  }
  const escaped = escapeJs(tabsJson);
  webController.runJavaScript(`setTabs(\`${escaped}\`, ${activeTabIndex})`);
}

export function setWorkspaceZoom(
  webController: webview.WebviewController,
  isReady: boolean,
  zoomPercent: number
): void {
  if (!isReady) {
    return;
  }
  webController.runJavaScript(`setZoom(${zoomPercent})`);
}

export function setWorkspaceEditorPreferences(
  webController: webview.WebviewController,
  isReady: boolean,
  fontSize: number,
  lineHeight: number
): void {
  if (!isReady) {
    return;
  }
  webController.runJavaScript(`setEditorPreferences(${fontSize}, ${lineHeight})`);
}

export function setWorkspaceExplorer(
  webController: webview.WebviewController,
  isReady: boolean,
  explorerJson: string
): void {
  if (!isReady) {
    return;
  }
  const escaped = escapeJs(explorerJson);
  webController.runJavaScript(`setExplorer(\`${escaped}\`)`);
}

export function runWorkspaceSearchCommand(
  webController: webview.WebviewController,
  isReady: boolean,
  commandJson: string
): void {
  if (!isReady) {
    return;
  }
  const escaped = escapeJs(commandJson);
  webController.runJavaScript(`runSearchCommand(\`${escaped}\`)`);
}

export function refreshWorkspaceViewport(
  webController: webview.WebviewController,
  isReady: boolean
): void {
  if (!isReady) {
    return;
  }
  webController.runJavaScript('window.refreshWorkspaceViewport()');
}
