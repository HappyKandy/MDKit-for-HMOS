import { webview } from '@kit.ArkWeb';
import { escapeJs } from '../helpers/editor-helpers';
import {
  WorkspaceAiDocumentContext,
  WorkspaceAiEditorContext,
  WorkspaceAiSelectionContext
} from '../models/workspace-ai-models';

function unwrapJavaScriptResult(raw: Object | string | void): string {
  if (typeof raw !== 'string') {
    return '';
  }
  let text = raw.trim();
  if (!text) {
    return '';
  }
  try {
    const parsed = JSON.parse(text) as Object;
    if (typeof parsed === 'string') {
      text = parsed;
    }
  } catch (_err) {
  }
  try {
    return decodeURIComponent(text);
  } catch (_err) {
    return text;
  }
}

function parseDocumentContext(raw: Object | string | void): WorkspaceAiDocumentContext {
  const context = new WorkspaceAiDocumentContext();
  const text = unwrapJavaScriptResult(raw);
  if (!text) {
    return context;
  }
  const parsed = JSON.parse(text) as WorkspaceAiDocumentContext;
  context.hasActiveFile = parsed.hasActiveFile === true;
  context.fileName = parsed.fileName || '';
  context.language = parsed.language || '';
  context.documentKind = parsed.documentKind || 'text';
  context.content = parsed.content || '';
  return context;
}

function parseSelectionContext(raw: Object | string | void): WorkspaceAiSelectionContext {
  const context = new WorkspaceAiSelectionContext();
  const text = unwrapJavaScriptResult(raw);
  if (!text) {
    return context;
  }
  const parsed = JSON.parse(text) as WorkspaceAiSelectionContext;
  context.hasActiveFile = parsed.hasActiveFile === true;
  context.fileName = parsed.fileName || '';
  context.language = parsed.language || '';
  context.documentKind = parsed.documentKind || 'text';
  context.selectionText = parsed.selectionText || '';
  context.hasSelection = parsed.hasSelection === true;
  context.range.startLine = parsed.range?.startLine ?? 0;
  context.range.startCh = parsed.range?.startCh ?? 0;
  context.range.endLine = parsed.range?.endLine ?? 0;
  context.range.endCh = parsed.range?.endCh ?? 0;
  context.cursor.line = parsed.cursor?.line ?? 0;
  context.cursor.ch = parsed.cursor?.ch ?? 0;
  return context;
}

function parseEditorContext(raw: Object | string | void): WorkspaceAiEditorContext {
  const context = new WorkspaceAiEditorContext();
  const text = unwrapJavaScriptResult(raw);
  if (!text) {
    return context;
  }
  const parsed = JSON.parse(text) as WorkspaceAiEditorContext;
  context.hasActiveFile = parsed.hasActiveFile === true;
  context.fileName = parsed.fileName || '';
  context.language = parsed.language || '';
  context.documentKind = parsed.documentKind || 'text';
  context.content = parsed.content || '';
  context.selectionText = parsed.selectionText || '';
  context.hasSelection = parsed.hasSelection === true;
  context.range.startLine = parsed.range?.startLine ?? 0;
  context.range.startCh = parsed.range?.startCh ?? 0;
  context.range.endLine = parsed.range?.endLine ?? 0;
  context.range.endCh = parsed.range?.endCh ?? 0;
  context.cursor.line = parsed.cursor?.line ?? 0;
  context.cursor.ch = parsed.cursor?.ch ?? 0;
  return context;
}

function parseBooleanResult(raw: Object | string | void): boolean {
  const text = unwrapJavaScriptResult(raw);
  return text === 'true';
}

export async function getWorkspaceAiDocumentContext(
  webController: webview.WebviewController,
  isReady: boolean
): Promise<WorkspaceAiDocumentContext> {
  if (!isReady) {
    return new WorkspaceAiDocumentContext();
  }
  return parseDocumentContext(await webController.runJavaScript('window.getWorkspaceAiDocumentContext()'));
}

export async function getWorkspaceAiSelectionContext(
  webController: webview.WebviewController,
  isReady: boolean
): Promise<WorkspaceAiSelectionContext> {
  if (!isReady) {
    return new WorkspaceAiSelectionContext();
  }
  return parseSelectionContext(await webController.runJavaScript('window.getWorkspaceAiSelectionContext()'));
}

export async function getWorkspaceAiEditorContext(
  webController: webview.WebviewController,
  isReady: boolean
): Promise<WorkspaceAiEditorContext> {
  if (!isReady) {
    return new WorkspaceAiEditorContext();
  }
  return parseEditorContext(await webController.runJavaScript('window.getWorkspaceAiEditorContext()'));
}

export async function insertWorkspaceAiTextAtCursor(
  webController: webview.WebviewController,
  isReady: boolean,
  text: string
): Promise<boolean> {
  if (!isReady) {
    return false;
  }
  const escaped = escapeJs(text);
  return parseBooleanResult(await webController.runJavaScript(`window.insertWorkspaceAiTextAtCursor(\`${escaped}\`)`));
}

export async function replaceWorkspaceAiSelection(
  webController: webview.WebviewController,
  isReady: boolean,
  text: string
): Promise<boolean> {
  if (!isReady) {
    return false;
  }
  const escaped = escapeJs(text);
  return parseBooleanResult(await webController.runJavaScript(`window.replaceWorkspaceAiSelection(\`${escaped}\`)`));
}

export async function appendWorkspaceAiTextToDocument(
  webController: webview.WebviewController,
  isReady: boolean,
  text: string
): Promise<boolean> {
  if (!isReady) {
    return false;
  }
  const escaped = escapeJs(text);
  return parseBooleanResult(await webController.runJavaScript(`window.appendWorkspaceAiTextToDocument(\`${escaped}\`)`));
}
