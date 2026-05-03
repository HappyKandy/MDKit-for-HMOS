import { webview } from '@kit.ArkWeb';
import { escapeJs } from '../helpers/editor-helpers';

export function setAiPreviewTheme(
  webController: webview.WebviewController,
  isReady: boolean,
  colorMode: string
): void {
  if (!isReady) {
    return;
  }
  webController.runJavaScript(`window.setAiPreviewTheme('${colorMode}')`);
}

export function setAiPreviewMarkdown(
  webController: webview.WebviewController,
  isReady: boolean,
  markdown: string
): void {
  if (!isReady) {
    return;
  }
  const escaped = escapeJs(markdown);
  webController.runJavaScript(`window.setAiPreviewMarkdown(\`${escaped}\`)`);
}
