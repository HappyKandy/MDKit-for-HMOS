export function showUnsavedTabDialog(
  fileName: string,
  onSave: () => void,
  onDontSave: () => void,
  onCancel: () => void = (): void => {}
): void {
  AlertDialog.show({
    title: 'Save Changes?',
    message: `Do you want to save the changes to "${fileName}" before closing?`,
    alignment: DialogAlignment.Center,
    buttons: [
      {
        value: 'Save',
        action: onSave
      },
      {
        value: "Don't Save",
        action: onDontSave
      },
      {
        value: 'Cancel',
        action: onCancel
      }
    ]
  });
}

export function showDeleteNodeDialog(
  nodeName: string,
  isDir: boolean,
  onDelete: () => void,
  detailMessage: string = ''
): void {
  const suffix = detailMessage ? `\n\n${detailMessage}` : '';
  AlertDialog.show({
    title: 'Confirm Delete',
    message: `Delete "${nodeName}"?${isDir ? ' Everything inside this folder will also be deleted.' : ''}${suffix}`,
    alignment: DialogAlignment.Center,
    buttons: [
      { value: 'Cancel', action: (): void => {} },
      { value: 'Delete', action: onDelete }
    ]
  });
}

export function showAboutDialog(): void {
  AlertDialog.show({
    title: 'MarkFlow',
    message: 'A Markdown editor for HarmonyOS\nVersion 1.0.0',
    alignment: DialogAlignment.Center,
    buttons: [{ value: 'OK', action: (): void => {} }]
  });
}

export function showFileSavingHelpDialog(title: string, message: string): void {
  AlertDialog.show({
    title,
    message,
    alignment: DialogAlignment.Center,
    buttons: [{ value: 'OK', action: (): void => {} }]
  });
}

export function showSaveBackToOriginalFailedDialog(): void {
  AlertDialog.show({
    title: 'Save Back to Original',
    message: 'MarkFlow could not write back to the original external file.\n\n' +
      'HarmonyOS may have cleared the previous access to that file.\n\n' +
      'Try "Save Back to Original..." again and choose the original location when prompted, or use "Save As..." to export a new file.',
    alignment: DialogAlignment.Center,
    buttons: [{ value: 'OK', action: (): void => {} }]
  });
}
