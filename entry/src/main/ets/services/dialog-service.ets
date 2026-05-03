import {
  formatDeleteNodeMessage,
  formatUnsavedTabMessage,
  getSaveBackToOriginalFailedMessage,
  t
} from './localization-service';

export function showUnsavedTabDialog(
  appLanguage: string,
  fileName: string,
  onSave: () => void,
  onDontSave: () => void,
  onCancel: () => void = (): void => {}
): void {
  AlertDialog.show({
    title: t(appLanguage, 'dialog_save_changes_title'),
    message: formatUnsavedTabMessage(appLanguage, fileName),
    alignment: DialogAlignment.Center,
    buttons: [
      {
        value: t(appLanguage, 'dialog_save'),
        action: onSave
      },
      {
        value: t(appLanguage, 'dialog_dont_save'),
        action: onDontSave
      },
      {
        value: t(appLanguage, 'notice_cancel'),
        action: onCancel
      }
    ]
  });
}

export function showDeleteNodeDialog(
  appLanguage: string,
  nodeName: string,
  isDir: boolean,
  onDelete: () => void,
  detailMessage: string = ''
): void {
  AlertDialog.show({
    title: t(appLanguage, 'dialog_confirm_delete_title'),
    message: formatDeleteNodeMessage(appLanguage, nodeName, isDir, detailMessage),
    alignment: DialogAlignment.Center,
    buttons: [
      { value: t(appLanguage, 'notice_cancel'), action: (): void => {} },
      { value: t(appLanguage, 'dialog_delete'), action: onDelete }
    ]
  });
}

export function showAboutDialog(appLanguage: string): void {
  AlertDialog.show({
    title: 'MarkFlow',
    message: t(appLanguage, 'dialog_about_message'),
    alignment: DialogAlignment.Center,
    buttons: [{ value: t(appLanguage, 'dialog_ok'), action: (): void => {} }]
  });
}

export function showFileSavingHelpDialog(title: string, message: string, appLanguage: string): void {
  AlertDialog.show({
    title,
    message,
    alignment: DialogAlignment.Center,
    buttons: [{ value: t(appLanguage, 'dialog_ok'), action: (): void => {} }]
  });
}

export function showSaveBackToOriginalFailedDialog(appLanguage: string): void {
  AlertDialog.show({
    title: t(appLanguage, 'dialog_save_back_title'),
    message: getSaveBackToOriginalFailedMessage(appLanguage),
    alignment: DialogAlignment.Center,
    buttons: [{ value: t(appLanguage, 'dialog_ok'), action: (): void => {} }]
  });
}

export function showPdfExportFailedDialog(appLanguage: string, detailMessage: string): void {
  const zh = appLanguage === 'zh';
  const fallback = zh ? 'MarkFlow 无法导出当前 PDF。' : 'MarkFlow could not export the current PDF.';
  const detail = String(detailMessage || '').trim();
  AlertDialog.show({
    title: zh ? 'PDF 导出失败' : 'PDF Export Failed',
    message: detail ? `${fallback}\n\n${detail}` : fallback,
    alignment: DialogAlignment.Center,
    buttons: [{ value: t(appLanguage, 'dialog_ok'), action: (): void => {} }]
  });
}

export function showDeleteAiSessionDialog(
  appLanguage: string,
  sessionTitle: string,
  onDelete: () => void
): void {
  const zh = appLanguage === 'zh';
  const fallbackTitle = zh ? '新对话' : 'New Chat';
  const normalizedTitle = String(sessionTitle || '').trim() || fallbackTitle;
  AlertDialog.show({
    title: zh ? '删除对话' : 'Delete Conversation',
    message: zh ?
      `确定删除对话“${normalizedTitle}”吗？此操作不可撤销。` :
      `Delete conversation "${normalizedTitle}"? This action cannot be undone.`,
    alignment: DialogAlignment.Center,
    buttons: [
      { value: t(appLanguage, 'notice_cancel'), action: (): void => {} },
      { value: zh ? '删除' : 'Delete', action: onDelete }
    ]
  });
}
