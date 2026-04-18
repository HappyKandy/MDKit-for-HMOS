export function offsetToLine(text: string, offset: number): number {
  let line = 1;
  for (let i = 0; i < offset && i < text.length; i++) {
    if (text[i] === '\n') {
      line++;
    }
  }
  return line;
}

export function lineToOffset(text: string, line: number): number {
  let currentLine = 1;
  for (let i = 0; i < text.length; i++) {
    if (currentLine >= line) {
      return i;
    }
    if (text[i] === '\n') {
      currentLine++;
    }
  }
  return text.length;
}

export function calcEditorContentHeight(text: string, viewHeight: number): number {
  const lines = text.split('\n').length;
  const lineHeight = 22;
  const padding = 24;
  return Math.max(lines * lineHeight + padding, viewHeight);
}

export function getLineNumbers(text: string): number[] {
  const count = text.split('\n').length;
  const nums: number[] = [];
  for (let i = 1; i <= count; i++) {
    nums.push(i);
  }
  return nums;
}

export function escapeJs(str: string): string {
  return str
    .replace(/\\/g, '\\\\')
    .replace(/`/g, '\\`')
    .replace(/\$/g, '\\$')
    .replace(/\r/g, '');
}
