import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { print } from '@kit.BasicServicesKit';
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

export function getDefaultPdfFileName(documentName: string): string {
  return `${stripMarkdownExtension(documentName)}.pdf`;
}

export async function printCurrentWebViewAsPdf(
  webController: webview.WebviewController,
  context: common.Context,
  documentName: string,
  markdownContent: string
): Promise<void> {
  const escapedContent = escapeJs(markdownContent);
  await webController.runJavaScript(`window.beginPdfExport(\`${escapedContent}\`)`);

  let restoreDone = false;
  const restoreExportView = (): void => {
    if (restoreDone) {
      return;
    }
    restoreDone = true;
    webController.runJavaScript('window.endPdfExport()');
  };

  try {
    const jobName = getDefaultPdfFileName(documentName);
    const printAdapter = webController.createWebPrintDocumentAdapter(jobName);
    const printAttributes: print.PrintAttributes = {
      pageSize: print.PrintPageType.PAGE_ISO_A4,
      directionMode: print.PrintDirectionMode.DIRECTION_MODE_PORTRAIT,
      colorMode: print.PrintColorMode.COLOR_MODE_COLOR
    };

    const printTask = await print.print(jobName, printAdapter, printAttributes, context);
    printTask.on('succeed', restoreExportView);
    printTask.on('fail', restoreExportView);
    printTask.on('cancel', restoreExportView);
    printTask.on('block', restoreExportView);
  } catch (err) {
    restoreExportView();
    throw new Error(JSON.stringify(err));
  }
}
