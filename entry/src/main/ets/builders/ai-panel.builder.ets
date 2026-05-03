import { RuntimeDeviceType } from '../models/device-file-access-models';
import { webview } from '@kit.ArkWeb';
import { ColorScheme } from '../models/ui-models';
import { AiChatMessage, AiChatSessionSummary, AiPanelAction } from '../services/ai-panel-service';
import { escapeJs } from '../helpers/editor-helpers';

class AiMarkdownBlock {
  type: string = 'paragraph';
  level: number = 0;
  language: string = '';
  text: string = '';
  items: string[] = [];
  headers: string[] = [];
  alignments: string[] = [];
  rows: string[][] = [];
}

class AiInlineSegment {
  text: string = '';
  bold: boolean = false;
  italic: boolean = false;
  strike: boolean = false;
  code: boolean = false;
  math: boolean = false;
}


class AiInlineRenderPiece {
  text: string = '';
  bold: boolean = false;
  italic: boolean = false;
  strike: boolean = false;
  code: boolean = false;
  math: boolean = false;
}

class AiMathMeasure {
  width: number = 0;
  height: number = 0;
}

function isEscaped(text: string, index: number): boolean {
  let slashCount = 0;
  let cursor = index - 1;
  while (cursor >= 0 && text[cursor] === '\\') {
    slashCount += 1;
    cursor -= 1;
  }
  return slashCount % 2 === 1;
}

function findInlineMathEnd(text: string, start: number): number {
  let index = start + 1;
  while (index < text.length) {
    if (text[index] === '$' && !isEscaped(text, index)) {
      return index;
    }
    index += 1;
  }
  return -1;
}

function splitInlineRenderPieces(content: string): string[] {
  const parts = String(content || '').split(/(\s+)/);
  const filtered: string[] = [];
  parts.forEach((part: string) => {
    if (part.length > 0) {
      filtered.push(part);
    }
  });
  return filtered;
}

function splitMarkdownTableRow(row: string): string[] {
  let value = String(row || '').trim();
  if (value.startsWith('|')) {
    value = value.slice(1);
  }
  if (value.endsWith('|')) {
    value = value.slice(0, -1);
  }
  const cells: string[] = [];
  let buffer = '';
  for (let index = 0; index < value.length; index += 1) {
    const current = value[index];
    if (current === '|' && !isEscaped(value, index)) {
      cells.push(buffer.trim().replace(/\\\|/g, '|'));
      buffer = '';
      continue;
    }
    buffer += current;
  }
  cells.push(buffer.trim().replace(/\\\|/g, '|'));
  return cells;
}

function isMarkdownTableSeparator(row: string): boolean {
  const cells = splitMarkdownTableRow(row);
  if (cells.length <= 0) {
    return false;
  }
  for (let index = 0; index < cells.length; index += 1) {
    if (!/^:?-{3,}:?$/.test(cells[index])) {
      return false;
    }
  }
  return true;
}

function parseMarkdownTableAlignments(row: string): string[] {
  const cells = splitMarkdownTableRow(row);
  return cells.map((cell: string) => {
    const trimmed = cell.trim();
    const left = trimmed.startsWith(':');
    const right = trimmed.endsWith(':');
    if (left && right) {
      return 'center';
    }
    if (right) {
      return 'right';
    }
    return 'left';
  });
}

function looksLikeMarkdownTableHeader(row: string): boolean {
  return String(row || '').includes('|');
}

function splitTableCellLines(content: string): string[] {
  return String(content || '')
    .replace(/<br\s*\/?>/gi, '\n')
    .split('\n')
    .map((line: string) => line.trim())
    .filter((line: string) => line.length > 0);
}

function parseAiMarkdown(markdown: string): AiMarkdownBlock[] {
  const lines = String(markdown || '').replace(/\r/g, '').split('\n');
  const blocks: AiMarkdownBlock[] = [];
  let index = 0;
  while (index < lines.length) {
    const trimmed = lines[index].trim();
    if (!trimmed) {
      index += 1;
      continue;
    }

    const fence = trimmed.match(/^```([A-Za-z0-9_-]+)?$/);
    if (fence) {
      const block = new AiMarkdownBlock();
      const body: string[] = [];
      block.type = 'code';
      block.language = fence[1] || '';
      index += 1;
      while (index < lines.length && !lines[index].trim().startsWith('```')) {
        body.push(lines[index]);
        index += 1;
      }
      block.text = body.join('\n');
      blocks.push(block);
      index += 1;
      continue;
    }

    if (trimmed.startsWith('$$')) {
      const block = new AiMarkdownBlock();
      const body: string[] = [];
      block.type = 'math';
      let singleLine = trimmed;
      if (trimmed.endsWith('$$') && trimmed.length > 4) {
        singleLine = trimmed.slice(2, -2).trim();
        block.text = singleLine;
        blocks.push(block);
        index += 1;
        continue;
      }
      if (trimmed.length > 2) {
        body.push(trimmed.slice(2).trim());
      }
      index += 1;
      while (index < lines.length) {
        const current = lines[index].trim();
        if (current.endsWith('$$')) {
          const finalLine = current.slice(0, -2).trim();
          if (finalLine) {
            body.push(finalLine);
          }
          break;
        }
        body.push(lines[index]);
        index += 1;
      }
      block.text = body.join('\n').trim();
      blocks.push(block);
      index += 1;
      continue;
    }

    if (looksLikeMarkdownTableHeader(trimmed) &&
      index + 1 < lines.length &&
      isMarkdownTableSeparator(lines[index + 1].trim())) {
      const block = new AiMarkdownBlock();
      const headers = splitMarkdownTableRow(trimmed);
      const alignments = parseMarkdownTableAlignments(lines[index + 1].trim());
      const rows: string[][] = [];
      block.type = 'table';
      let columnCount = Math.max(headers.length, alignments.length);
      index += 2;
      while (index < lines.length) {
        const current = lines[index].trim();
        if (!current || !current.includes('|')) {
          break;
        }
        const row = splitMarkdownTableRow(current);
        if (row.length <= 0) {
          break;
        }
        if (row.length > columnCount) {
          columnCount = row.length;
        }
        rows.push(row);
        index += 1;
      }
      while (headers.length < columnCount) {
        headers.push('');
      }
      while (alignments.length < columnCount) {
        alignments.push('left');
      }
      rows.forEach((row: string[]) => {
        while (row.length < columnCount) {
          row.push('');
        }
      });
      block.headers = headers.slice(0, columnCount);
      block.alignments = alignments.slice(0, columnCount);
      block.rows = rows;
      blocks.push(block);
      continue;
    }

    const heading = trimmed.match(/^(#{1,6})\s+(.+)$/);
    if (heading) {
      const block = new AiMarkdownBlock();
      block.type = 'heading';
      block.level = heading[1].length;
      block.text = heading[2];
      blocks.push(block);
      index += 1;
      continue;
    }

    if (/^((\*\s*){3,}|(-\s*){3,}|(_\s*){3,})$/.test(trimmed)) {
      const block = new AiMarkdownBlock();
      block.type = 'hr';
      blocks.push(block);
      index += 1;
      continue;
    }

    if (/^>\s?/.test(trimmed)) {
      const block = new AiMarkdownBlock();
      const parts: string[] = [];
      while (index < lines.length && /^>\s?/.test(lines[index].trim())) {
        parts.push(lines[index].trim().replace(/^>\s?/, ''));
        index += 1;
      }
      block.type = 'quote';
      block.text = parts.join('\n');
      blocks.push(block);
      continue;
    }

    if (/^[-*+]\s+/.test(trimmed)) {
      const block = new AiMarkdownBlock();
      block.type = 'ulist';
      while (index < lines.length && /^[-*+]\s+/.test(lines[index].trim())) {
        block.items.push(lines[index].trim().replace(/^[-*+]\s+/, ''));
        index += 1;
      }
      blocks.push(block);
      continue;
    }

    if (/^\d+\.\s+/.test(trimmed)) {
      const block = new AiMarkdownBlock();
      block.type = 'olist';
      while (index < lines.length && /^\d+\.\s+/.test(lines[index].trim())) {
        block.items.push(lines[index].trim().replace(/^\d+\.\s+/, ''));
        index += 1;
      }
      blocks.push(block);
      continue;
    }

    const paragraphLines: string[] = [trimmed];
    index += 1;
    while (index < lines.length) {
      const next = lines[index].trim();
      if (!next || next.startsWith('#') || next.startsWith('>') || next.startsWith('```') || next.startsWith('$$') ||
        /^[-*+]\s+/.test(next) || /^\d+\.\s+/.test(next)) {
        break;
      }
      paragraphLines.push(next);
      index += 1;
    }
    const block = new AiMarkdownBlock();
    block.type = 'paragraph';
    block.text = paragraphLines.join(' ');
    blocks.push(block);
  }
  return blocks;
}

function parseInlineMarkdown(text: string): AiInlineSegment[] {
  const value = String(text || '');
  const segments: AiInlineSegment[] = [];
  let index = 0;
  let buffer = '';
  let bold = false;
  let italic = false;
  let strike = false;

  const pushBuffer = (code: boolean = false): void => {
    if (!buffer) {
      return;
    }
    const segment = new AiInlineSegment();
    segment.text = buffer;
    segment.bold = bold;
    segment.italic = italic;
    segment.strike = strike;
    segment.code = code;
    segments.push(segment);
    buffer = '';
  };

  while (index < value.length) {
    if (value[index] === '`') {
      pushBuffer();
      const end = value.indexOf('`', index + 1);
      if (end > index + 1) {
        const codeSegment = new AiInlineSegment();
        codeSegment.text = value.slice(index + 1, end);
        codeSegment.code = true;
        segments.push(codeSegment);
        index = end + 1;
        continue;
      }
    }

    if (value[index] === '$' && !isEscaped(value, index)) {
      pushBuffer();
      const end = findInlineMathEnd(value, index);
      if (end > index + 1) {
        const mathSegment = new AiInlineSegment();
        mathSegment.text = value.slice(index + 1, end);
        mathSegment.math = true;
        segments.push(mathSegment);
        index = end + 1;
        continue;
      }
    }

    if (value.startsWith('**', index)) {
      pushBuffer();
      bold = !bold;
      index += 2;
      continue;
    }

    if (value.startsWith('~~', index)) {
      pushBuffer();
      strike = !strike;
      index += 2;
      continue;
    }

    if (value[index] === '*') {
      pushBuffer();
      italic = !italic;
      index += 1;
      continue;
    }

    buffer += value[index];
    index += 1;
  }

  pushBuffer();
  return segments;
}

function formatSessionTime(timestamp: number, appLanguage: string): string {
  if (!timestamp) {
    return appLanguage === 'zh' ? '刚刚' : 'Just now';
  }
  const now = Date.now();
  const diffMinutes = Math.max(0, Math.floor((now - timestamp) / 60000));
  if (diffMinutes < 1) {
    return appLanguage === 'zh' ? '刚刚' : 'Just now';
  }
  if (diffMinutes < 60) {
    return appLanguage === 'zh' ? `${diffMinutes} 分钟前` : `${diffMinutes}m ago`;
  }
  const diffHours = Math.floor(diffMinutes / 60);
  if (diffHours < 24) {
    return appLanguage === 'zh' ? `${diffHours} 小时前` : `${diffHours}h ago`;
  }
  const diffDays = Math.floor(diffHours / 24);
  return appLanguage === 'zh' ? `${diffDays} 天前` : `${diffDays}d ago`;
}

@Component
struct AiInlineMarkdownText {
  @Prop content: string = '';
  @Prop sizePx: number = 17;
  @Prop textColor: string = '#000000';
  @Prop lineHeightPx: number = 29;
  @Prop colors: ColorScheme = new ColorScheme();
  @Prop textAlignValue: TextAlign = TextAlign.Start;
  @Prop fontWeightValue: FontWeight = FontWeight.Regular;

  private isLightTheme(): boolean {
    return this.colors.editor === '#ffffff' || this.colors.menuBg === '#ffffff';
  }

  private inlineCodeColor(): string {
    return this.isLightTheme() ? '#1F2328' : '#E6EDF3';
  }

  private inlineCodeBackground(): string {
    return this.isLightTheme() ? '#EEF2F7' : '#1F2430';
  }

  private pieces(): AiInlineRenderPiece[] {
    const pieces: AiInlineRenderPiece[] = [];
    parseInlineMarkdown(this.content).forEach((segment: AiInlineSegment) => {
      if (segment.math || segment.code) {
        const piece = new AiInlineRenderPiece();
        piece.text = segment.text;
        piece.bold = segment.bold;
        piece.italic = segment.italic;
        piece.strike = segment.strike;
        piece.code = segment.code;
        piece.math = segment.math;
        pieces.push(piece);
        return;
      }
      splitInlineRenderPieces(segment.text).forEach((part: string) => {
        const piece = new AiInlineRenderPiece();
        piece.text = part;
        piece.bold = segment.bold;
        piece.italic = segment.italic;
        piece.strike = segment.strike;
        pieces.push(piece);
      });
    });
    return pieces;
  }

  @Builder
  private renderPiece(piece: AiInlineRenderPiece) {
    if (piece.math) {
      AiInlineMathWebView({
        formula: piece.text,
        fontSize: this.sizePx
      })
        .margin({ left: 0, right: 0 })
    } else {
      Text(piece.text)
        .fontSize(piece.code ? Math.max(13, this.sizePx - 1) : this.sizePx)
        .fontColor(piece.code ? this.inlineCodeColor() : this.textColor)
        .fontWeight(piece.bold ? FontWeight.Bold : this.fontWeightValue)
        .fontStyle(piece.italic ? FontStyle.Italic : FontStyle.Normal)
        .fontFamily(piece.code ? 'monospace' : '')
        .lineHeight(this.lineHeightPx)
        .decoration({
          type: piece.strike ? TextDecorationType.LineThrough : TextDecorationType.None,
          color: piece.code ? this.inlineCodeColor() : this.textColor
        })
        .backgroundColor(piece.code ? this.inlineCodeBackground() : Color.Transparent)
        .borderRadius(piece.code ? 6 : 0)
    }
  }

  build() {
    Flex({ wrap: FlexWrap.Wrap }) {
      ForEach(this.pieces(), (piece: AiInlineRenderPiece, index: number) => {
        this.renderPiece(piece)
      }, (_piece: AiInlineRenderPiece, index: number) => index.toString())
    }
    .width('100%')
  }
}

@Component
struct AiInlineMathWebView {
  @Prop formula: string = '';
  @Prop fontSize: number = 17;
  private controller: webview.WebviewController = new webview.WebviewController();
  @State private isReady: boolean = false;
  @State private measuredWidth: number = 0;
  @State private measuredHeight: number = 0;

  private estimatedWidth(): number {
    const source = String(this.formula || '');
    let width = source.length * (this.fontSize * 0.6);
    width += (source.match(/\\frac/g) || []).length * (this.fontSize * 1.8);
    width += (source.match(/\\sqrt/g) || []).length * (this.fontSize * 1.1);
    width += (source.match(/\\sum|\\int|\\prod|\\lim/g) || []).length * (this.fontSize * 0.9);
    width += (source.match(/\^|_/g) || []).length * 5;
    return Math.max(20, Math.min(520, Math.round(width + 16)));
  }

  private estimatedHeight(): number {
    const source = String(this.formula || '');
    let height = this.fontSize + 12;
    height += (source.match(/\\frac/g) || []).length * 12;
    height += (source.match(/\\sqrt/g) || []).length * 7;
    height += (source.match(/\\sum|\\int|\\prod|\\lim/g) || []).length * 6;
    height += (source.match(/\^|_/g) || []).length * 3;
    return Math.max(this.fontSize + 12, Math.min(84, height));
  }

  private parseMeasurement(raw: Object | string | void): AiMathMeasure {
    const measure = new AiMathMeasure();
    if (typeof raw !== 'string') {
      return measure;
    }
    let text = raw.trim();
    if (!text) {
      return measure;
    }
    try {
      const parsed = JSON.parse(text) as Object;
      if (typeof parsed === 'string') {
        text = parsed;
      }
    } catch (_err) {
    }
    try {
      text = decodeURIComponent(text);
    } catch (_err) {
    }
    try {
      const parsed = JSON.parse(text) as AiMathMeasure;
      measure.width = Number(parsed.width || 0);
      measure.height = Number(parsed.height || 0);
    } catch (_err) {
    }
    return measure;
  }

  private async syncMath(): Promise<void> {
    if (!this.isReady) {
      return;
    }
    const escapedFormula = escapeJs(this.formula);
    await this.controller.runJavaScript(`window.setAiMathTheme('dark')`);
    await this.controller.runJavaScript(`window.setAiMathFormula(\`${escapedFormula}\`, ${this.fontSize}, false)`);
    const measured = this.parseMeasurement(await this.controller.runJavaScript('window.measureAiMath && window.measureAiMath()'));
    if (measured.width > 0) {
      this.measuredWidth = Math.min(520, Math.max(12, measured.width + 12));
    }
    if (measured.height > 0) {
      this.measuredHeight = Math.min(84, Math.max(this.fontSize + 8, measured.height));
    }
  }

  aboutToAppear(): void {
    this.syncMath();
  }

  build() {
    Web({ src: $rawfile('ai-math.html'), controller: this.controller })
      .width(this.measuredWidth > 0 ? this.measuredWidth : this.estimatedWidth())
      .height(this.measuredHeight > 0 ? this.measuredHeight : this.estimatedHeight())
      .backgroundColor(Color.Transparent)
      .javaScriptAccess(true)
      .fileAccess(true)
      .onAppear(() => {
        void this.syncMath();
      })
      .onPageEnd(() => {
        this.isReady = true;
        void this.syncMath();
      })
  }
}

@Component
struct AiMathBlockWebView {
  @Prop formula: string = '';
  @Prop fontSize: number = 18;
  private controller: webview.WebviewController = new webview.WebviewController();
  @State private isReady: boolean = false;

  private estimatedHeight(): number {
    const source = String(this.formula || '');
    let score = 0;
    score += (source.match(/\\frac/g) || []).length * 22;
    score += (source.match(/\\sqrt/g) || []).length * 12;
    score += (source.match(/\\sum|\\int|\\prod|\\lim/g) || []).length * 18;
    score += (source.match(/\n/g) || []).length * 24;
    score += source.length > 80 ? 18 : 0;
    return Math.max(68, Math.min(220, this.fontSize * 2 + 28 + score));
  }

  private syncMath(): void {
    if (!this.isReady) {
      return;
    }
    const escapedFormula = escapeJs(this.formula);
    this.controller.runJavaScript(`window.setAiMathTheme('dark')`);
    this.controller.runJavaScript(`window.setAiMathFormula(\`${escapedFormula}\`, ${this.fontSize}, true)`);
  }

  aboutToAppear(): void {
    this.syncMath();
  }

  build() {
    Web({ src: $rawfile('ai-math.html'), controller: this.controller })
      .width('100%')
      .height(this.estimatedHeight())
      .backgroundColor(Color.Transparent)
      .javaScriptAccess(true)
      .fileAccess(true)
      .onAppear(() => {
        this.syncMath();
      })
      .onAreaChange(() => {
        this.syncMath();
      })
      .onPageEnd(() => {
        this.isReady = true;
        this.syncMath();
      })
  }
}

@Component
struct AiAssistantBody {
  @Prop colors: ColorScheme = new ColorScheme();
  @Prop appLanguage: string = 'zh';
  @Prop title: string = '';
  @Prop content: string = '';
  @Prop pending: boolean = false;
  @Prop baseFontSize: number = 17;

  private blocks(): AiMarkdownBlock[] {
    return parseAiMarkdown(this.content);
  }

  private headingSize(level: number): number {
    if (level <= 2) {
      return this.baseFontSize + 8;
    }
    if (level === 3) {
      return this.baseFontSize + 5;
    }
    return this.baseFontSize + 2;
  }

  @Builder
  private renderBlock(block: AiMarkdownBlock, index: number) {
    if (block.type === 'heading') {
      AiInlineMarkdownText({
        content: block.text,
        sizePx: this.headingSize(block.level),
        textColor: this.colors.foreground,
        lineHeightPx: this.headingSize(block.level) + 10,
        colors: this.colors,
        fontWeightValue: FontWeight.Bold
      })
        .margin({ top: index === 0 ? 2 : 14, bottom: 8 })
    } else if (block.type === 'hr') {
      Divider()
        .vertical(false)
        .strokeWidth(1)
        .color(this.colors.divider)
        .margin({ top: 12, bottom: 14 })
    } else if (block.type === 'math') {
      Column() {
        AiMathBlockWebView({
          formula: block.text,
          fontSize: this.baseFontSize + 2
        })
      }
      .width('100%')
      .padding({ left: 4, right: 4, top: 6, bottom: 6 })
      .margin({ top: 10, bottom: 12 })
    } else if (block.type === 'table') {
      AiTableBlock({
        colors: this.colors,
        headers: block.headers,
        alignments: block.alignments,
        rows: block.rows,
        fontSize: this.baseFontSize
      })
        .margin({ top: 10, bottom: 12 })
    } else if (block.type === 'quote') {
      AiQuoteBlock({
        colors: this.colors,
        content: block.text,
        sizePx: this.baseFontSize,
        lineHeightPx: this.baseFontSize + 12
      })
        .margin({ top: 10, bottom: 10 })
    } else if (block.type === 'code') {
      Column() {
        if (block.language) {
          Text(block.language)
            .width('100%')
            .fontSize(Math.max(10, this.baseFontSize - 3))
            .fontColor(this.colors.secondary)
            .fontFamily('monospace')
            .margin({ bottom: 8 })
        }
        Text(block.text)
          .width('100%')
          .fontSize(Math.max(9, this.baseFontSize - 1))
          .fontColor(this.colors.editor === '#ffffff' ? '#1F2328' : '#E6EDF3')
          .fontFamily('monospace')
          .lineHeight(Math.max(14, this.baseFontSize + 6))
          .copyOption(CopyOptions.LocalDevice)
      }
      .width('100%')
      .padding(14)
      .borderRadius(12)
      .backgroundColor(this.colors.editor === '#ffffff' ? '#F6F8FA' : '#1F2430')
      .margin({ top: 10, bottom: 12 })
    } else if (block.type === 'ulist' || block.type === 'olist') {
      Column() {
        ForEach(block.items, (item: string, itemIndex: number) => {
          Row() {
            Text(block.type === 'olist' ? `${itemIndex + 1}.` : '•')
              .width(block.type === 'olist' ? 30 : 22)
              .fontSize(block.type === 'olist' ? this.baseFontSize - 1 : this.baseFontSize)
              .fontColor(this.colors.foreground)
              .lineHeight(this.baseFontSize + 12)
              .textAlign(TextAlign.End)
              .margin({ right: 8 })
            AiInlineMarkdownText({
              content: item,
              sizePx: this.baseFontSize,
              textColor: this.colors.foreground,
              lineHeightPx: this.baseFontSize + 12,
              colors: this.colors
            })
              .layoutWeight(1)
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)
          .margin({ bottom: 6 })
        }, (_item: string, itemIndex: number) => itemIndex.toString())
      }
      .width('100%')
      .margin({ top: 8, bottom: 10 })
    } else {
      AiInlineMarkdownText({
        content: block.text,
        sizePx: this.baseFontSize,
        textColor: this.colors.foreground,
        lineHeightPx: this.baseFontSize + 13,
        colors: this.colors
      })
        .margin({ top: 6, bottom: 10 })
    }
  }

  build() {
    Column() {
      Row() {
        Text(this.title)
          .fontSize(11)
          .fontColor(this.colors.accent)
          .fontFamily('monospace')
          .fontWeight(FontWeight.Bold)
        Blank()
        if (this.pending) {
          Text(this.appLanguage === 'zh' ? '生成中' : 'RUNNING')
            .fontSize(10)
            .fontColor(this.colors.accent)
            .fontFamily('monospace')
            .fontWeight(FontWeight.Bold)
        }
      }
      .width('100%')
      .margin({ bottom: 6 })

      ForEach(this.blocks(), (block: AiMarkdownBlock, index: number) => {
        this.renderBlock(block, index)
      }, (_block: AiMarkdownBlock, index: number) => index.toString())
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

@Component
struct AiQuoteBlock {
  @Prop colors: ColorScheme = new ColorScheme();
  @Prop content: string = '';
  @Prop sizePx: number = 17;
  @Prop lineHeightPx: number = 29;
  @State private contentHeight: number = 0;

  private getLineHeight(): number {
    return Math.max(24, this.contentHeight - 8);
  }

  build() {
    Row() {
      Column()
        .width(4)
        .height(this.getLineHeight())
        .borderRadius(999)
        .backgroundColor(this.colors.accent)
        .margin({ top: 4, right: 12, bottom: 4 })

      AiInlineMarkdownText({
        content: this.content,
        sizePx: this.sizePx,
        textColor: this.colors.secondary,
        lineHeightPx: this.lineHeightPx,
        colors: this.colors
      })
        .layoutWeight(1)
        .onAreaChange((_oldValue: Area, newValue: Area) => {
          const nextHeight = Number(newValue.height);
          if (!isNaN(nextHeight) && nextHeight > 0 && Math.abs(nextHeight - this.contentHeight) > 1) {
            this.contentHeight = nextHeight;
          }
        })
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }
}

@Component
struct AiTableMeasuredRow {
  @Prop cells: string[] = [];
  @Prop fontSize: number = 16;
  @Prop colors: ColorScheme = new ColorScheme();
  @Prop rowIndex: number = 0;
  @Prop isHeader: boolean = false;
  @Prop isLastRow: boolean = false;
  @Prop columnAlignments: TextAlign[] = [];
  @Prop columnWidths: number[] = [];
  @State private rowHeight: number = 0;

  private columnAlign(index: number): TextAlign {
    return this.columnAlignments[index] ?? TextAlign.Start;
  }

  private columnWidth(index: number): number {
    return this.columnWidths[index] ?? 120;
  }

  @Builder
  private cellContent(content: string, align: TextAlign) {
    Column() {
      ForEach(splitTableCellLines(content), (line: string, lineIndex: number) => {
        AiInlineMarkdownText({
          content: line,
          sizePx: this.fontSize,
          textColor: this.colors.foreground,
          lineHeightPx: this.fontSize + 10,
          colors: this.colors,
          textAlignValue: align
        })
          .margin({ bottom: lineIndex === splitTableCellLines(content).length - 1 ? 0 : 4 })
      }, (line: string, lineIndex: number) => `${lineIndex}-${line}`)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  private cell(content: string, cellIndex: number) {
    Column() {
      this.cellContent(content, this.columnAlign(cellIndex))
    }
    .width(this.columnWidth(cellIndex))
    .height(this.rowHeight > 0 ? this.rowHeight : undefined)
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Center)
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .backgroundColor(this.isHeader ? this.colors.hover : (this.rowIndex % 2 === 0 ? this.colors.editor : this.colors.menuBg))
    .borderWidth({ right: cellIndex === this.cells.length - 1 ? 0 : 1, bottom: this.isLastRow ? 0 : 1 })
    .borderColor(this.colors.divider)
  }

  build() {
    Row() {
      ForEach(this.cells, (cell: string, cellIndex: number) => {
        this.cell(cell, cellIndex)
      }, (_cell: string, cellIndex: number) => `cell-${cellIndex}`)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .onAreaChange((_oldValue: Area, newValue: Area) => {
      const nextHeight = Number(newValue.height);
      if (this.rowHeight > 0) {
        return;
      }
      if (!isNaN(nextHeight) && nextHeight > 0) {
        this.rowHeight = nextHeight;
      }
    })
  }
}

@Component
struct AiTableBlock {
  @Prop colors: ColorScheme = new ColorScheme();
  @Prop headers: string[] = [];
  @Prop alignments: string[] = [];
  @Prop rows: string[][] = [];
  @Prop fontSize: number = 17;
  @State private viewportWidth: number = 0;

  private columnCount(): number {
    let count = this.headers.length;
    this.rows.forEach((row: string[]) => {
      if (row.length > count) {
        count = row.length;
      }
    });
    return Math.max(1, count);
  }

  private cellMinWidth(): number {
    if (this.viewportWidth > 0 && this.viewportWidth < 420) {
      return Math.max(88, this.fontSize * 5);
    }
    return Math.max(104, this.fontSize * 6);
  }

  private columnWeight(index: number): number {
    const headerLength = Math.min(24, (this.headers[index] || '').length);
    let maxLength = headerLength;
    this.rows.forEach((row: string[]) => {
      const lines = splitTableCellLines(row[index] || '');
      lines.forEach((line: string) => {
        const visibleLength = Math.min(36, line.length);
        if (visibleLength > maxLength) {
          maxLength = visibleLength;
        }
      });
    });
    return Math.max(1, maxLength);
  }

  private totalWeight(): number {
    let total = 0;
    for (let index = 0; index < this.columnCount(); index += 1) {
      total += this.columnWeight(index);
    }
    return Math.max(1, total);
  }

  private cellWidth(index: number): number {
    const columns = this.columnCount();
    if (this.viewportWidth <= 0) {
      return this.cellMinWidth();
    }
    const baseWidth = this.cellMinWidth();
    const weightedWidth = Math.floor((this.viewportWidth * this.columnWeight(index)) / this.totalWeight());
    if (this.viewportWidth < baseWidth * columns) {
      return Math.max(baseWidth, weightedWidth);
    }
    return Math.max(baseWidth, weightedWidth);
  }

  private tableContentWidth(): number {
    let total = 0;
    for (let index = 0; index < this.columnCount(); index += 1) {
      total += this.cellWidth(index);
    }
    return total;
  }

  private columnAlign(index: number): TextAlign {
    const alignment = this.alignments[index] || 'left';
    if (alignment === 'right') {
      return TextAlign.End;
    }
    if (alignment === 'center') {
      return TextAlign.Center;
    }
    return TextAlign.Start;
  }

  private normalizedHeader(): string[] {
    const cells: string[] = [];
    for (let index = 0; index < this.columnCount(); index += 1) {
      cells.push(this.headers[index] || '');
    }
    return cells;
  }

  private normalizedRow(row: string[]): string[] {
    const cells: string[] = [];
    for (let index = 0; index < this.columnCount(); index += 1) {
      cells.push(row[index] || '');
    }
    return cells;
  }

  private resolvedColumnAlignments(): TextAlign[] {
    const alignments: TextAlign[] = [];
    for (let index = 0; index < this.columnCount(); index += 1) {
      alignments.push(this.columnAlign(index));
    }
    return alignments;
  }

  private resolvedColumnWidths(): number[] {
    const widths: number[] = [];
    for (let index = 0; index < this.columnCount(); index += 1) {
      widths.push(this.cellWidth(index));
    }
    return widths;
  }

  private tableLayoutSignature(): string {
    return this.resolvedColumnWidths().join('-');
  }

  build() {
    Scroll() {
      Column() {
        Column() {
          ForEach([this.tableLayoutSignature()], (_signature: string) => {
            AiTableMeasuredRow({
              cells: this.normalizedHeader(),
              fontSize: Math.max(14, this.fontSize - 1),
              colors: this.colors,
              isHeader: true,
              isLastRow: false,
              columnAlignments: this.resolvedColumnAlignments(),
              columnWidths: this.resolvedColumnWidths()
            })
          }, (signature: string) => `header-${signature}`)
  
          ForEach(this.rows, (row: string[], rowIndex: number) => {
            AiTableMeasuredRow({
              cells: this.normalizedRow(row),
              fontSize: Math.max(14, this.fontSize - 1),
              colors: this.colors,
              rowIndex,
              isLastRow: rowIndex === this.rows.length - 1,
              columnAlignments: this.resolvedColumnAlignments(),
              columnWidths: this.resolvedColumnWidths()
            })
          }, (_row: string[], rowIndex: number) => `row-${rowIndex}-${this.tableLayoutSignature()}`)
        }
        .alignItems(HorizontalAlign.Start)
        .width(this.tableContentWidth())
        .backgroundColor(this.colors.editor)
        .borderWidth(1)
        .borderColor(this.colors.divider)
        .borderRadius(12)
        .clip(true)
      }
      .alignItems(HorizontalAlign.Start)
      .padding({ bottom: 2 })
    }
    .width('100%')
    .onAreaChange((_oldValue: Area, newValue: Area) => {
      const nextWidth = Number(newValue.width);
      if (!isNaN(nextWidth) && nextWidth > 0 && Math.abs(nextWidth - this.viewportWidth) > 1) {
        this.viewportWidth = nextWidth;
      }
    })
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Auto)
  }
}

@Component
struct AiSessionManagerPage {
  @Prop colors: ColorScheme = new ColorScheme();
  @Prop appLanguage: string = 'zh';
  @Prop sessions: AiChatSessionSummary[] = [];
  @Prop activeSessionId: string = '';
  onBack: () => void = () => {};
  onSelectSession: (id: string) => void = () => {};
  onDeleteSession: (id: string) => void = () => {};
  onNewSession: () => void = () => {};

  private isZh(): boolean {
    return this.appLanguage === 'zh';
  }

  @Builder
  private sessionRow(session: AiChatSessionSummary) {
    Row() {
      Column() {
        Text(session.title || (this.isZh() ? '新对话' : 'New Chat'))
          .width('100%')
          .fontSize(13)
          .fontColor(this.colors.foreground)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Text(formatSessionTime(session.updatedAt, this.appLanguage))
          .fontSize(10)
          .fontColor(this.colors.secondary)
          .margin({ top: 4 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Text(this.isZh() ? '删除' : 'Delete')
        .fontSize(11)
        .fontColor('#f26d6d')
        .padding({ left: 10, right: 10, top: 8, bottom: 8 })
        .borderRadius(12)
        .backgroundColor(this.colors.hover)
        .onClick(() => {
          this.onDeleteSession(session.id);
        })
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 12, bottom: 12 })
    .borderRadius(14)
    .backgroundColor(session.id === this.activeSessionId ? this.colors.hover : this.colors.editor)
    .borderWidth(1)
    .borderColor(session.id === this.activeSessionId ? this.colors.accent : this.colors.divider)
    .margin({ bottom: 10 })
    .onClick(() => {
      this.onSelectSession(session.id);
    })
  }

  build() {
    Column() {
      Row() {
        Text(this.isZh() ? '对话管理' : 'Conversations')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.colors.foreground)
        Blank()
        Text(this.isZh() ? '返回' : 'Back')
          .fontSize(11)
          .fontColor(this.colors.foreground)
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .borderRadius(14)
          .backgroundColor(this.colors.hover)
          .onClick(() => {
            this.onBack();
          })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 16, bottom: 12 })

      Row() {
        Text(this.isZh() ? '+ 新对话' : '+ New Chat')
          .fontSize(11)
          .fontColor(this.colors.foreground)
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .borderRadius(14)
          .backgroundColor(this.colors.hover)
          .onClick(() => {
            this.onNewSession();
          })
      }
      .width('100%')
      .padding({ left: 18, right: 18, bottom: 10 })

      Divider().color(this.colors.divider)

      Scroll() {
        Column() {
          ForEach(this.sessions, (session: AiChatSessionSummary) => {
            this.sessionRow(session)
          }, (session: AiChatSessionSummary) => session.id)
        }
        .width('100%')
        .padding({ left: 18, right: 18, top: 16, bottom: 16 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Auto)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.colors.menuBg)
  }
}

@Component
export struct AiPanel {
  @Prop colors: ColorScheme = new ColorScheme();
  @Prop appLanguage: string = 'zh';
  @Prop markdownFontSize: number = 17;
  @Prop title: string = 'AI Workbench';
  @Prop subtitle: string = '';
  @Prop contextBadge: string = '';
  @Prop autoSyncHint: string = '';
  @Prop selectionPreview: string = '';
  @Prop emptyHint: string = '';
  @Prop busy: boolean = false;
  @Prop runtimeDeviceType: RuntimeDeviceType = RuntimeDeviceType.PHONE;
  @Prop actions: AiPanelAction[] = [];
  @Prop sessions: AiChatSessionSummary[] = [];
  @Prop activeSessionId: string = '';
  @Prop messages: AiChatMessage[] = [];
  @Prop renderVersion: number = 0;
  @Prop activeMessageId: string = '';
  @Prop canReplaceSelection: boolean = false;
  @Prop inputText: string = '';
  @Prop inputPlaceholder: string = '';
  @Prop preferredWidth: number = 440;
  @Prop sessionManagerVisible: boolean = false;
  private chatScroller: Scroller = new Scroller();
  @State private lastAutoScrolledSessionId: string = '';
  onRunAction: (id: string) => void = () => {};
  onSelectMessage: (id: string) => void = () => {};
  onInsertMessage: (id: string) => void = () => {};
  onReplaceMessage: (id: string) => void = () => {};
  onAppendMessage: (id: string) => void = () => {};
  onInputChange: (value: string) => void = () => {};
  onSendInput: () => void = () => {};
  onSelectSession: (id: string) => void = () => {};
  onNewSession: () => void = () => {};
  onDeleteSession: (id: string) => void = () => {};
  onOpenSessionManager: () => void = () => {};
  onCloseSessionManager: () => void = () => {};
  onClose: () => void = () => {};

  private isZh(): boolean {
    return this.appLanguage === 'zh';
  }

  private buildMessageRenderKey(message: AiChatMessage): string {
    const source = `${message.id}|${message.role}|${message.title}|${message.pending ? '1' : '0'}|${message.content}`;
    let hash = 0;
    for (let index = 0; index < source.length; index += 1) {
      hash = ((hash << 5) - hash + source.charCodeAt(index)) | 0;
    }
    return `${this.renderVersion}-${message.id}-${hash}`;
  }

  private scheduleScrollToBottom(): void {
    setTimeout(() => {
      this.scrollToBottom();
    }, 0);
    setTimeout(() => {
      this.scrollToBottom();
    }, 80);
  }

  private scrollToBottom(): void {
    try {
      this.chatScroller.scrollEdge(Edge.Bottom);
    } catch (_) {
    }
  }

  private ensureSessionStartsAtBottom(): void {
    if (!this.activeSessionId || this.lastAutoScrolledSessionId === this.activeSessionId) {
      return;
    }
    this.lastAutoScrolledSessionId = this.activeSessionId;
    this.scheduleScrollToBottom();
  }

  @Builder
  private pill(label: string, enabled: boolean, accent: boolean, onClick: () => void) {
    Text(label)
      .fontSize(11)
      .fontColor(enabled ? (accent ? Color.White : this.colors.foreground) : this.colors.secondary)
      .height(30)
      .padding({ left: 12, right: 12 })
      .borderRadius(15)
      .backgroundColor(enabled ? (accent ? this.colors.accent : this.colors.hover) : this.colors.editor)
      .opacity(enabled ? 1 : 0.55)
      .onClick(() => {
        if (enabled) {
          onClick();
        }
      })
  }

  @Builder
  private quickAction(action: AiPanelAction) {
    Text(action.label)
      .fontSize(11)
      .fontColor(this.colors.foreground)
      .height(28)
      .padding({ left: 12, right: 12 })
      .borderRadius(14)
      .backgroundColor(this.colors.hover)
      .margin({ right: 8, bottom: 6 })
      .onClick(() => {
        this.onRunAction(action.id);
      })
  }

  @Builder
  private userMessage(message: AiChatMessage) {
    Row() {
      Column() {
        Text(message.title)
          .width('100%')
          .fontSize(11)
          .fontColor(this.colors.foreground)
          .fontFamily('monospace')

        Text(message.content)
          .width('100%')
          .fontSize(13)
          .fontColor(this.colors.foreground)
          .lineHeight(21)
          .margin({ top: 6 })
          .copyOption(CopyOptions.LocalDevice)
      }
      .width('84%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .backgroundColor(this.colors.selected)
      .borderRadius(16)
      .onClick(() => {
        this.onSelectMessage(message.id);
      })
    }
    .width('100%')
    .justifyContent(FlexAlign.End)
    .margin({ bottom: 12 })
  }

  @Builder
  private assistantMessage(message: AiChatMessage) {
    Column() {
      AiAssistantBody({
        colors: this.colors,
        appLanguage: this.appLanguage,
        title: message.title,
        content: message.content,
        pending: message.pending,
        baseFontSize: this.markdownFontSize
      })

      if (!message.pending && message.writable) {
        Row() {
          this.pill(this.isZh() ? '插入' : 'Insert', true, true, () => {
            this.onInsertMessage(message.id);
          })
          this.pill(this.isZh() ? '替换' : 'Replace', this.canReplaceSelection, false, () => {
            this.onReplaceMessage(message.id);
          })
          this.pill(this.isZh() ? '追加' : 'Append', true, false, () => {
            this.onAppendMessage(message.id);
          })
        }
        .width('100%')
        .margin({ top: 8, bottom: 4 })
      }
    }
    .width('100%')
    .padding({ left: 0, right: 0, top: 2, bottom: 2 })
    .backgroundColor(Color.Transparent)
    .onClick(() => {
      this.onSelectMessage(message.id);
    })
    .margin({ bottom: 18 })
  }

  @Builder
  private messageNode(message: AiChatMessage) {
    if (message.role === 'user') {
      this.userMessage(message)
    } else {
      this.assistantMessage(message)
    }
  }

  @Builder
  private chatPage() {
    Column() {
      Row() {
        Column() {
          Text(this.title)
            .fontSize(17)
            .fontColor(this.colors.foreground)
            .fontWeight(FontWeight.Bold)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          Text(this.subtitle)
            .fontSize(10)
            .fontColor(this.colors.secondary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ right: 12 })

        this.pill(this.isZh() ? '对话' : 'Chats', true, false, this.onOpenSessionManager)
        this.pill(this.isZh() ? '关闭' : 'Close', true, false, this.onClose)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 16, bottom: 10 })
      .alignItems(VerticalAlign.Center)

      Row() {
        Text(this.contextBadge || (this.isZh() ? '未加载上下文' : 'No context loaded'))
          .layoutWeight(1)
          .fontSize(10)
          .fontColor(this.colors.secondary)
          .fontFamily('monospace')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.busy ? (this.isZh() ? '生成中' : 'RUNNING') : this.autoSyncHint)
          .fontSize(10)
          .fontColor(this.busy ? this.colors.accent : this.colors.secondary)
          .fontFamily('monospace')

      }
      .width('100%')
      .padding({ left: 18, right: 18, bottom: 4 })

      if (this.selectionPreview) {
        Text(this.selectionPreview)
          .width('100%')
          .fontSize(10)
          .fontColor(this.colors.secondary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .padding({ left: 18, right: 18, bottom: 8 })
      }

      Divider().color(this.colors.divider)

      Stack({ alignContent: Alignment.BottomEnd }) {
        Scroll(this.chatScroller) {
          if (this.messages.length > 0) {
          Column() {
            ForEach(this.messages, (message: AiChatMessage) => {
              this.messageNode(message)
            }, (message: AiChatMessage) => this.buildMessageRenderKey(message))
          }
          .width('100%')
        } else {
          Column() {
            Blank()
            Text(this.emptyHint)
                .width('100%')
                .fontSize(13)
                .fontColor(this.colors.secondary)
                .textAlign(TextAlign.Center)
              Blank()
          }
          .width('100%')
          .height('100%')
        }
      }
        .width('100%')
        .height('100%')
        .scrollBar(BarState.Auto)
        .onAppear(() => {
          this.ensureSessionStartsAtBottom();
        })
        .onAreaChange((_oldValue: Area, _newValue: Area) => {
          this.ensureSessionStartsAtBottom();
        })
        if (this.messages.length > 0) {
          Text(this.isZh() ? '↓ 最新' : '↓ Latest')
            .fontSize(11)
            .fontColor(Color.White)
            .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            .borderRadius(16)
            .backgroundColor(this.colors.accent)
            .margin({ right: 12, bottom: 8 })
            .opacity(0.92)
            .onClick(() => {
              this.scrollToBottom();
            })

        }
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 18, right: 18, top: 16, bottom: 10 })
      .backgroundColor(this.colors.editor)

      Divider().color(this.colors.divider)

      Column() {
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.actions, (action: AiPanelAction) => {
            this.quickAction(action)
          }, (action: AiPanelAction) => action.id)
        }
        .width('100%')

        Row() {
          TextInput({ text: this.inputText, placeholder: this.inputPlaceholder })
            .layoutWeight(1)
            .height(42)
            .fontSize(12)
            .fontColor(this.colors.foreground)
            .placeholderColor(this.colors.secondary)
            .backgroundColor(Color.Transparent)
            .borderRadius(18)
            .onChange(this.onInputChange)
            .onSubmit(() => {
              this.onSendInput();
            })
          Row() {
            Text(this.isZh() ? '发送' : 'Send')
              .fontSize(11)
              .fontColor(Color.White)

          }
          .width(58)
          .height(32)
          .borderRadius(16)
          .backgroundColor(this.colors.accent)
          .justifyContent(FlexAlign.Center)
          .alignItems(VerticalAlign.Center)
          .opacity(this.inputText.trim().length > 0 && !this.busy ? 1 : 0.55)
          .onClick(() => {
            if (this.inputText.trim().length > 0 && !this.busy) {
              this.onSendInput();
            }
          })
        }
        .width('100%')
        .height(46)
        .padding({ left: 14, right: 6 })
        .borderRadius(23)
        .backgroundColor(this.colors.hover)
        .alignItems(VerticalAlign.Center)
        .margin({ top: 4 })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 8, bottom: 16 })
      .backgroundColor(this.colors.menuBg)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.colors.menuBg)
  }

  build() {
    Column() {
      if (this.sessionManagerVisible) {
        AiSessionManagerPage({
          colors: this.colors,
          appLanguage: this.appLanguage,
          sessions: this.sessions,
          activeSessionId: this.activeSessionId,
          onBack: this.onCloseSessionManager,
          onSelectSession: this.onSelectSession,
          onDeleteSession: this.onDeleteSession,
          onNewSession: this.onNewSession
        })
      } else {
        this.chatPage()
      }
    }
    .width(this.preferredWidth)
    .height('100%')
    .backgroundColor(this.colors.menuBg)
  }
}
