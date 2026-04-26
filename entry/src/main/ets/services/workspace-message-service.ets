import { WorkspaceConsoleMessage, WorkspaceTreeContextMessage } from '../models/workspace-message-models';

const WORKSPACE_CONSOLE_PREFIX = 'MDKIT_WORKSPACE:';

function clampRounded(value: number, min: number, max: number): number {
  return Math.round(Math.max(min, Math.min(max, value)));
}

function parseInteger(payload: string): number {
  const value = parseInt(payload, 10);
  return isNaN(value) ? -1 : value;
}

function parseTreeContext(payload: string): WorkspaceTreeContextMessage {
  const context = new WorkspaceTreeContextMessage();
  const parts = payload.split(',');
  if (parts.length < 3) {
    return context;
  }
  const index = parseInt(parts[0], 10);
  const x = parseFloat(parts[1]);
  const y = parseFloat(parts[2]);
  if (isNaN(index)) {
    return context;
  }
  context.index = index;
  context.x = isNaN(x) ? 0 : Math.max(0, x);
  context.y = isNaN(y) ? 0 : Math.max(0, y);
  return context;
}

export function parseWorkspaceConsoleMessage(rawMessage: string): WorkspaceConsoleMessage {
  const message = new WorkspaceConsoleMessage();
  const prefixIndex = rawMessage.indexOf(WORKSPACE_CONSOLE_PREFIX);
  if (prefixIndex < 0) {
    return message;
  }

  message.handled = true;
  const data = rawMessage.substring(prefixIndex + WORKSPACE_CONSOLE_PREFIX.length);
  if (data === 'ready') {
    message.type = 'ready';
    return message;
  }

  const colonIndex = data.indexOf(':');
  if (colonIndex < 0) {
    return message;
  }

  message.type = data.substring(0, colonIndex);
  message.payload = data.substring(colonIndex + 1);

  if (message.type === 'change') {
    message.textValue = decodeURIComponent(message.payload);
  } else if (message.type === 'tab-switch' || message.type === 'tab-close' ||
    message.type === 'tree-open' || message.type === 'tree-toggle') {
    message.numericValue = parseInteger(message.payload);
  } else if (message.type === 'shortcut') {
    message.textValue = message.payload;
  } else if (message.type === 'split') {
    const value = parseFloat(message.payload);
    message.numericValue = isNaN(value) ? -1 : clampRounded(value, 15, 85);
  } else if (message.type === 'tree-width') {
    const value = parseFloat(message.payload);
    message.numericValue = isNaN(value) ? -1 : clampRounded(value, 0, 560);
  } else if (message.type === 'tree-visibility') {
    message.booleanValue = message.payload === 'show';
  } else if (message.type === 'tree-context') {
    message.treeContext = parseTreeContext(message.payload);
  }

  return message;
}
