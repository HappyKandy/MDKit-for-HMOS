import { WorkspaceAiEditorContext } from '../models/workspace-ai-models';

export class AiPanelAction {
  id: string = '';
  label: string = '';
  subtitle: string = '';
}

export class AiChatMessage {
  id: string = '';
  role: string = 'assistant';
  title: string = '';
  content: string = '';
  pending: boolean = false;
  writable: boolean = false;
}

export class AiChatSessionSummary {
  id: string = '';
  title: string = '';
  updatedAt: number = 0;
}

function isZh(appLanguage: string): boolean {
  return appLanguage === 'zh';
}

function compactText(value: string, limit: number = 220): string {
  const normalized = String(value || '').replace(/\s+/g, ' ').trim();
  if (!normalized) {
    return '';
  }
  if (normalized.length <= limit) {
    return normalized;
  }
  return normalized.slice(0, Math.max(0, limit - 3)) + '...';
}

export function createAiPanelActions(appLanguage: string): AiPanelAction[] {
  const items: [string, string, string][] = isZh(appLanguage) ? [
    ['summarize', '总结当前文档', '读取活动文档并生成结构化摘要'],
    ['explainSelection', '解释选中内容', '优先围绕当前选区做解释'],
    ['explainCode', '解释当前代码', '面向程序员与算法选手的代码分析']
  ] : [
    ['summarize', 'Summarize Document', 'Read the active document and produce a structured summary'],
    ['explainSelection', 'Explain Selection', 'Focus on the current selection first'],
    ['explainCode', 'Explain Code', 'Analyze the active code for programmers and contestants']
  ];

  return items.map((item: [string, string, string]) => {
    const action = new AiPanelAction();
    action.id = item[0];
    action.label = item[1];
    action.subtitle = item[2];
    return action;
  });
}

export function getAiActionLabel(appLanguage: string, actionId: string): string {
  const actions = createAiPanelActions(appLanguage);
  const matched = actions.find((item: AiPanelAction) => item.id === actionId);
  if (matched) {
    return matched.label;
  }
  return isZh(appLanguage) ? '自由提问' : 'Custom Prompt';
}

export function getAiPanelTitle(appLanguage: string): string {
  return isZh(appLanguage) ? 'AI 工作台' : 'AI Workbench';
}

export function getAiPanelSubtitle(appLanguage: string): string {
  return isZh(appLanguage) ?
    '围绕当前文档、代码与公式进行问答、分析与写回。' :
    'Ask, analyze, and write back around the current document, code, and formulas.';
}

export function getAiPanelEmptyHint(appLanguage: string): string {
  return isZh(appLanguage) ?
    '从下方输入栏提问，或点一个快捷命令开始。' :
    'Ask from the input bar below, or start with one of the quick actions.';
}

export function getAiPanelInputPlaceholder(appLanguage: string): string {
  return isZh(appLanguage) ? '输入你的问题' : 'Ask anything';
}

export function getAiPanelContextBadge(appLanguage: string, context: WorkspaceAiEditorContext): string {
  if (!context.hasActiveFile) {
    return isZh(appLanguage) ? '未打开文件' : 'No Active File';
  }
  const selection = context.hasSelection ? (isZh(appLanguage) ? '有选区' : 'Selection') :
    (isZh(appLanguage) ? '无选区' : 'No Selection');
  const fileName = context.fileName || (isZh(appLanguage) ? '未命名' : 'Untitled');
  return `${fileName} | ${context.language || context.documentKind} | ${selection}`;
}

export function getAiPanelAutoSyncHint(appLanguage: string, syncing: boolean): string {
  if (syncing) {
    return isZh(appLanguage) ? '上下文自动同步中' : 'Context auto-sync active';
  }
  return isZh(appLanguage) ? '上下文待同步' : 'Context sync idle';
}

export function createAiPendingMessage(appLanguage: string, actionId: string, id: string): AiChatMessage {
  const message = new AiChatMessage();
  message.id = id;
  message.role = 'assistant';
  message.title = getAiActionLabel(appLanguage, actionId);
  message.content = isZh(appLanguage) ? '正在生成，请稍候...' : 'Generating, please wait...';
  message.pending = true;
  message.writable = false;
  return message;
}

export function createAiUserMessage(appLanguage: string, actionId: string, id: string, customText: string = ''): AiChatMessage {
  const message = new AiChatMessage();
  message.id = id;
  message.role = 'user';
  message.title = isZh(appLanguage) ? '你' : 'You';
  message.content = customText.trim() ? customText : getAiActionLabel(appLanguage, actionId);
  message.writable = false;
  return message;
}

export function createAiAssistantMessage(title: string, content: string, id: string, writable: boolean = true): AiChatMessage {
  const message = new AiChatMessage();
  message.id = id;
  message.role = 'assistant';
  message.title = title;
  message.content = content;
  message.writable = writable;
  return message;
}

export function getAiSelectionPreview(appLanguage: string, context: WorkspaceAiEditorContext): string {
  if (context.hasSelection) {
    return compactText(context.selectionText, 180);
  }
  return isZh(appLanguage) ?
    '当前没有选区，AI 会优先使用活动文档上下文。' :
    'There is no active selection. AI will use the active document context first.';
}

export function buildAiSessionTitle(appLanguage: string, seed: string): string {
  const normalized = compactText(seed, 28);
  if (normalized) {
    return normalized;
  }
  return isZh(appLanguage) ? '新对话' : 'New Chat';
}
