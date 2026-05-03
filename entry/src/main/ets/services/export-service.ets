import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { print } from '@kit.BasicServicesKit';
import { picker, fileIo as fs } from '@kit.CoreFileKit';
import { escapeJs } from '../helpers/editor-helpers';

function stripMarkdownExtension(fileName: string): string {
  if (!fileName) {
    return 'document';
  }
  return fileName
    .replace(/\.markdown$/i, '')
    .replace(/\.md$/i, '')
    .replace(/\.txt$/i, '') || 'document';
}

function isMarkdownFileName(fileName: string): boolean {
  const lower = String(fileName || '').toLowerCase();
  return lower.endsWith('.md') || lower.endsWith('.markdown');
}

function resolveExportCodeLanguage(fileName: string): string {
  const lower = String(fileName || '').toLowerCase();
  if (!lower) {
    return '';
  }
  if (lower === 'dockerfile') {
    return 'dockerfile';
  }
  if (lower === '.gitignore' || lower === '.gitattributes' || lower === '.editorconfig') {
    return '';
  }
  if (lower === 'makefile') {
    return 'makefile';
  }
  if (lower === 'cmakelists.txt') {
    return 'cmake';
  }

  const dotIndex = lower.lastIndexOf('.');
  const extension = dotIndex >= 0 ? lower.substring(dotIndex + 1) : '';
  switch (extension) {
    case 'txt':
    case 'log':
      return '';
    case 'js':
    case 'jsx':
      return 'javascript';
    case 'ts':
    case 'tsx':
      return 'typescript';
    case 'json':
      return 'json';
    case 'css':
    case 'scss':
    case 'sass':
    case 'less':
      return 'css';
    case 'html':
    case 'htm':
      return 'html';
    case 'xml':
    case 'svg':
      return 'xml';
    case 'yml':
    case 'yaml':
      return 'yaml';
    case 'toml':
      return 'toml';
    case 'ini':
    case 'conf':
    case 'properties':
      return 'ini';
    case 'c':
    case 'h':
      return 'c';
    case 'cpp':
    case 'cxx':
    case 'cc':
    case 'hpp':
    case 'hh':
      return 'cpp';
    case 'java':
      return 'java';
    case 'kt':
    case 'kts':
      return 'kotlin';
    case 'cs':
      return 'csharp';
    case 'go':
      return 'go';
    case 'rs':
      return 'rust';
    case 'py':
      return 'python';
    case 'sh':
    case 'bash':
    case 'zsh':
      return 'bash';
    case 'ps1':
    case 'psm1':
    case 'psd1':
      return 'powershell';
    case 'php':
      return 'php';
    case 'rb':
      return 'ruby';
    case 'sql':
      return 'sql';
    case 'lua':
      return 'lua';
    case 'dart':
      return 'dart';
    case 'swift':
      return 'swift';
    case 'vue':
      return 'vue';
    case 'proto':
      return 'protobuf';
    case 'diff':
    case 'patch':
      return 'diff';
    default:
      return '';
  }
}

export function getDefaultPdfFileName(documentName: string): string {
  return `${stripMarkdownExtension(documentName)}.pdf`;
}

function delay(ms: number): Promise<void> {
  return new Promise((resolve: () => void): void => {
    setTimeout((): void => resolve(), ms);
  });
}

function mmToInches(mm: number): number {
  return mm / 25.4;
}

export async function printCurrentWebViewAsPdf(
  webController: webview.WebviewController,
  context: common.Context,
  documentName: string,
  markdownContent: string,
  pdfMarginVertical: number,
  pdfMarginHorizontal: number,
  pdfFontSize: number,
  pdfLineHeight: number
): Promise<void> {
  const escapedContent = escapeJs(markdownContent);
  let restoreDone = false;

  const restoreExportView = async (): Promise<void> => {
    if (restoreDone) {
      return;
    }
    restoreDone = true;
    try {
      await webController.runJavaScript('window.endPdfExport()');
    } catch (_) {
    }
  };

  try {
    await webController.runJavaScript('window.endPdfExport()');
    await webController.runJavaScript(
      `window.setPdfExportPreferences(${pdfMarginVertical}, ${pdfMarginHorizontal}, ${pdfFontSize}, ${pdfLineHeight})`
    );
    if (isMarkdownFileName(documentName)) {
      await webController.runJavaScript(`window.beginPdfExport(\`${escapedContent}\`)`);
    } else {
      const language = resolveExportCodeLanguage(documentName);
      await webController.runJavaScript(
        `window.beginPdfCodeExport(\`${escapeJs(documentName)}\`, \`${escapedContent}\`, \`${escapeJs(language)}\`)`
      );
    }
    await delay(120);

    const jobName = getDefaultPdfFileName(documentName);
    const printAdapter = webController.createWebPrintDocumentAdapter(jobName);
    const printAttributes: print.PrintAttributes = {
      pageSize: print.PrintPageType.PAGE_ISO_A4,
      directionMode: print.PrintDirectionMode.DIRECTION_MODE_PORTRAIT,
      colorMode: print.PrintColorMode.COLOR_MODE_COLOR
    };

    const printTask = await print.print(jobName, printAdapter, printAttributes, context);
    printTask.on('succeed', (): void => { void restoreExportView(); });
    printTask.on('fail', (): void => { void restoreExportView(); });
    printTask.on('cancel', (): void => { void restoreExportView(); });
    printTask.on('block', (): void => { void restoreExportView(); });
  } catch (err) {
    await restoreExportView();
    throw new Error(JSON.stringify(err));
  }
}

export async function exportWebViewAsPdfFile(
  webController: webview.WebviewController,
  context: common.Context,
  documentName: string,
  markdownContent: string,
  pdfMarginVertical: number,
  pdfMarginHorizontal: number,
  pdfFontSize: number,
  pdfLineHeight: number
): Promise<void> {
  const escapedContent = escapeJs(markdownContent);
  let restoreDone = false;

  const restoreExportView = async (): Promise<void> => {
    if (restoreDone) {
      return;
    }
    restoreDone = true;
    try {
      await webController.runJavaScript('window.endPdfExport()');
    } catch (_) {
    }
  };

  const jobName = getDefaultPdfFileName(documentName);

  try {
    await webController.runJavaScript('window.endPdfExport()');
    await webController.runJavaScript(
      `window.setPdfExportPreferences(${pdfMarginVertical}, ${pdfMarginHorizontal}, ${pdfFontSize}, ${pdfLineHeight})`
    );
    if (isMarkdownFileName(documentName)) {
      await webController.runJavaScript(`window.beginPdfExport(\`${escapedContent}\`)`);
    } else {
      const language = resolveExportCodeLanguage(documentName);
      await webController.runJavaScript(
        `window.beginPdfCodeExport(\`${escapeJs(documentName)}\`, \`${escapedContent}\`, \`${escapeJs(language)}\`)`
      );
    }
    await delay(120);

    const pdfConfig: webview.PdfConfiguration = {
      width: 8.27,
      height: 11.69,
      marginTop: mmToInches(pdfMarginVertical),
      marginBottom: mmToInches(pdfMarginVertical),
      marginLeft: mmToInches(pdfMarginHorizontal),
      marginRight: mmToInches(pdfMarginHorizontal),
      shouldPrintBackground: true
    };

    const pdfData: webview.PdfData = await webController.createPdf(pdfConfig);
    const pdfBuffer: Uint8Array = pdfData.pdfArrayBuffer();

    const saveOpts = new picker.DocumentSaveOptions();
    saveOpts.newFileNames = [jobName];
    const docPicker = new picker.DocumentViewPicker();
    const uris = await docPicker.save(saveOpts);

    if (uris && uris.length > 0) {
      const publicFile = fs.openSync(uris[0], fs.OpenMode.WRITE_ONLY | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
      const pdfBytes = pdfBuffer.buffer.slice(
        pdfBuffer.byteOffset,
        pdfBuffer.byteOffset + pdfBuffer.byteLength
      ) as ArrayBuffer;
      fs.writeSync(publicFile.fd, pdfBytes);
      fs.closeSync(publicFile);
    }

    await restoreExportView();
  } catch (err) {
    await restoreExportView();
    throw new Error(JSON.stringify(err));
  }
}
