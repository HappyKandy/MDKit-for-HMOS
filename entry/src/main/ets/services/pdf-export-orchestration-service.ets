import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { RuntimeDeviceType } from '../models/device-file-access-models';
import { exportWebViewAsPdfFile, printCurrentWebViewAsPdf } from './export-service';

export class PdfExportRequest {
  webController: webview.WebviewController = new webview.WebviewController();
  context: common.Context = {} as common.Context;
  runtimeDeviceType: RuntimeDeviceType = RuntimeDeviceType.PHONE;
  documentName: string = '';
  markdownContent: string = '';
  pdfMarginVertical: number = 26;
  pdfMarginHorizontal: number = 30;
  pdfFontSize: number = 14;
  pdfLineHeight: number = 162;
}

export async function exportCurrentPdf(request: PdfExportRequest): Promise<void> {
  if (request.runtimeDeviceType === RuntimeDeviceType.TWO_IN_ONE) {
    await exportWebViewAsPdfFile(
      request.webController,
      request.context,
      request.documentName,
      request.markdownContent,
      request.pdfMarginVertical,
      request.pdfMarginHorizontal,
      request.pdfFontSize,
      request.pdfLineHeight
    );
    return;
  }

  await printCurrentWebViewAsPdf(
    request.webController,
    request.context,
    request.documentName,
    request.markdownContent,
    request.pdfMarginVertical,
    request.pdfMarginHorizontal,
    request.pdfFontSize,
    request.pdfLineHeight
  );
}
