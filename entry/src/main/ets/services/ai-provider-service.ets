import http from '@ohos.net.http';
import { AiProviderConfig } from '../models/ai-provider-models';
import { WorkspaceAiEditorContext } from '../models/workspace-ai-models';

class ChatMessagePayload {
  role: string = '';
  content: string = '';
}

class ChatCompletionRequestPayload {
  model: string = '';
  temperature: number = 0.3;
  messages: ChatMessagePayload[] = [];
}

class ChatCompletionContentPartPayload {
  text: string = '';
}

class ChatCompletionResponseMessagePayload {
  content: string | ChatCompletionContentPartPayload[] = '';
}

class ChatCompletionChoicePayload {
  message: ChatCompletionResponseMessagePayload = new ChatCompletionResponseMessagePayload();
}

class ChatCompletionResponsePayload {
  choices: ChatCompletionChoicePayload[] = [];
}

function isZh(appLanguage: string): boolean {
  return appLanguage === 'zh';
}

function normalizeBaseUrl(baseUrl: string): string {
  return String(baseUrl || '').trim().replace(/\/+$/, '');
}

function normalizeModel(model: string): string {
  return String(model || '').trim();
}

function normalizeApiKey(apiKey: string): string {
  return String(apiKey || '').trim();
}

function compactText(value: string, limit: number): string {
  const normalized = String(value || '').trim();
  if (normalized.length <= limit) {
    return normalized;
  }
  return normalized.slice(0, Math.max(0, limit - 1)) + '…';
}

function stringifyError(error: Object): string {
  return JSON.stringify(error);
}

function buildSystemPrompt(appLanguage: string): string {
  if (isZh(appLanguage)) {
    return [
      '你是 MDKit 内置的 AI 助手。',
      '你的任务是帮助用户处理技术文档、Markdown、代码、公式和算法学习内容。',
      '输出必须适合直接写回编辑器，避免客套，优先给出结构化、可执行结果。',
      '如果输入是代码，重点解释思路、边界条件、复杂度和潜在错误。',
      '如果输入是文档，重点总结结构、润色内容并补全表达。'
    ].join('\n');
  }
  return [
    'You are the built-in AI assistant for MDKit.',
    'Help the user with technical documents, Markdown, code, formulas, and algorithm learning content.',
    'Return content that can be written back into the editor directly.',
    'Avoid filler and prefer structured, actionable output.',
    'For code, focus on logic, edge cases, complexity, and bug risks.',
    'For documents, focus on summary, rewrite quality, and structure.'
  ].join('\n');
}

function buildContextEnvelope(appLanguage: string, context: WorkspaceAiEditorContext, selectionLimit: number, documentLimit: number): string {
  const selectionBlock = context.hasSelection ?
    `\n[SELECTION]\n${compactText(context.selectionText, selectionLimit)}\n` :
    `\n[SELECTION]\n${isZh(appLanguage) ? '无选区' : 'No selection'}\n`;
  const contentBlock = context.hasActiveFile ?
    `\n[DOCUMENT]\n${compactText(context.content, documentLimit)}\n` :
    `\n[DOCUMENT]\n${isZh(appLanguage) ? '当前没有活动文档' : 'No active document'}\n`;
  const header = [
    `[FILE] ${context.fileName || 'Untitled'}`,
    `[LANGUAGE] ${context.language || context.documentKind || 'text'}`,
    `[HAS_SELECTION] ${context.hasSelection ? 'true' : 'false'}`
  ].join('\n');
  return `${header}${selectionBlock}${contentBlock}`;
}

function buildActionTask(appLanguage: string, commandId: string): string {
  if (isZh(appLanguage)) {
    switch (commandId) {
      case 'summarize':
        return '请总结当前文档，输出适合直接写回 Markdown 的结构化摘要。';
      case 'explainSelection':
        return '请重点解释当前选区内容。如果没有选区，请简短说明需要先选中内容。';
      case 'explainCode':
        return '请从程序员和算法选手视角解释当前代码，重点分析逻辑、复杂度、边界条件和潜在 Bug。';
      default:
        return '请根据当前上下文给出可直接写回编辑器的结果。';
    }
  }
  switch (commandId) {
    case 'summarize':
      return 'Summarize the current document and return a structured Markdown-friendly result.';
    case 'explainSelection':
      return 'Explain the current selection. If there is no selection, state that the user should select content first.';
    case 'explainCode':
      return 'Explain the current code for programmers and algorithm contestants, focusing on logic, complexity, edge cases, and bug risks.';
    default:
      return 'Return a useful result based on the current editor context.';
  }
}

function buildActionPrompt(appLanguage: string, commandId: string, context: WorkspaceAiEditorContext): string {
  const selectionLimit = commandId === 'explainSelection' ? 5000 : 2500;
  const documentLimit = commandId === 'summarize' ? 12000 :
    commandId === 'explainCode' ? 7000 : 3000;
  return `${buildActionTask(appLanguage, commandId)}\n\n${buildContextEnvelope(appLanguage, context, selectionLimit, documentLimit)}`;
}

function buildCustomPrompt(appLanguage: string, userPrompt: string, context: WorkspaceAiEditorContext): string {
  const task = isZh(appLanguage) ?
    `请根据下面的用户问题作答，并尽可能结合当前文档上下文。\n\n[USER_PROMPT]\n${compactText(userPrompt, 4000)}` :
    `Answer the following user request and use the current document context when helpful.\n\n[USER_PROMPT]\n${compactText(userPrompt, 4000)}`;
  return `${task}\n\n${buildContextEnvelope(appLanguage, context, 3000, 8000)}`;
}

function parseChatCompletionText(result: string): string {
  const payload = JSON.parse(result) as ChatCompletionResponsePayload;
  if (payload.choices.length <= 0) {
    throw new Error('AI response did not contain choices');
  }
  const content = payload.choices[0].message.content;
  if (typeof content === 'string') {
    const normalized = content.trim();
    if (normalized) {
      return normalized;
    }
    throw new Error('AI response content was empty');
  }
  if (Array.isArray(content) && content.length > 0) {
    const parts: string[] = [];
    for (const item of content) {
      const text = String(item.text || '').trim();
      if (text) {
        parts.push(text);
      }
    }
    if (parts.length > 0) {
      return parts.join('\n');
    }
  }
  throw new Error('AI response did not contain message content');
}

async function requestAiWithPrompt(appLanguage: string, prompt: string, config: AiProviderConfig): Promise<string> {
  const httpRequest = http.createHttp();
  const endpoint = `${normalizeBaseUrl(config.baseUrl)}/chat/completions`;
  const systemMessage = new ChatMessagePayload();
  systemMessage.role = 'system';
  systemMessage.content = buildSystemPrompt(appLanguage);

  const userMessage = new ChatMessagePayload();
  userMessage.role = 'user';
  userMessage.content = prompt;

  const body = new ChatCompletionRequestPayload();
  body.model = normalizeModel(config.model);
  body.temperature = 0.3;
  body.messages = [systemMessage, userMessage];

  try {
    const response = await httpRequest.request(endpoint, {
      method: http.RequestMethod.POST,
      header: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${normalizeApiKey(config.apiKey)}`
      },
      connectTimeout: 20000,
      readTimeout: 90000,
      expectDataType: http.HttpDataType.STRING,
      usingCache: false,
      extraData: JSON.stringify(body)
    });
    if (typeof response.responseCode !== 'number' || response.responseCode < 200 || response.responseCode >= 300) {
      const detail = typeof response.result === 'string' ? compactText(response.result, 400) : '';
      throw new Error(`HTTP ${String(response.responseCode)}${detail ? `: ${detail}` : ''}`);
    }
    if (typeof response.result !== 'string') {
      throw new Error('AI response body was not a string');
    }
    return parseChatCompletionText(response.result);
  } finally {
    httpRequest.destroy();
  }
}

export function validateAiProviderConfig(config: AiProviderConfig): string {
  if (!normalizeBaseUrl(config.baseUrl)) {
    return 'missing_base_url';
  }
  if (!normalizeApiKey(config.apiKey)) {
    return 'missing_api_key';
  }
  if (!normalizeModel(config.model)) {
    return 'missing_model';
  }
  return '';
}

export function formatAiConfigError(appLanguage: string, errorCode: string): string {
  if (isZh(appLanguage)) {
    switch (errorCode) {
      case 'missing_base_url':
        return 'AI 尚未配置 Base URL，请先在设置中填写。';
      case 'missing_api_key':
        return 'AI 尚未配置 API Key，请先在设置中填写。';
      case 'missing_model':
        return 'AI 尚未配置模型名称，请先在设置中填写。';
      default:
        return 'AI 配置不完整。';
    }
  }
  switch (errorCode) {
    case 'missing_base_url':
      return 'AI Base URL is not configured yet.';
    case 'missing_api_key':
      return 'AI API key is not configured yet.';
    case 'missing_model':
      return 'AI model is not configured yet.';
    default:
      return 'AI configuration is incomplete.';
  }
}

export function formatAiRequestError(appLanguage: string, error: Object): string {
  const raw = stringifyError(error);
  if (raw.includes('2300028') || raw.includes('Operation timeout')) {
    return isZh(appLanguage) ?
      'AI 请求超时。当前模型响应较慢，或网络链路不稳定。建议先重试一次；如果仍然超时，请检查 Base URL 是否正确、服务是否可用，或换成更快的模型。' :
      'AI request timed out. The current model may be slow or the network path may be unstable. Retry once first; if it still times out, check the Base URL, service availability, or switch to a faster model.';
  }
  if (raw.includes('2300006') || raw.includes('Failed to resolve the host name')) {
    return isZh(appLanguage) ?
      'AI 请求失败：无法解析域名。请检查 Base URL 格式、设备联网状态，以及当前域名是否可在本机网络环境下访问。' :
      'AI request failed: host name could not be resolved. Check the Base URL format, network connectivity, and whether the domain is reachable from this device.';
  }
  return isZh(appLanguage) ?
    `AI 请求失败。\n\n${raw}` :
    `AI request failed.\n\n${raw}`;
}

export async function requestAiCompletion(
  appLanguage: string,
  commandId: string,
  context: WorkspaceAiEditorContext,
  config: AiProviderConfig
): Promise<string> {
  return await requestAiWithPrompt(appLanguage, buildActionPrompt(appLanguage, commandId, context), config);
}

export async function requestAiFreeformCompletion(
  appLanguage: string,
  userPrompt: string,
  context: WorkspaceAiEditorContext,
  config: AiProviderConfig
): Promise<string> {
  return await requestAiWithPrompt(appLanguage, buildCustomPrompt(appLanguage, userPrompt, context), config);
}
