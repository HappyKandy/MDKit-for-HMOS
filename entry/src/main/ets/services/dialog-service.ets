export function showUnsavedTabDialog(
  fileName: string,
  onDontSave: () => void,
  onSave: () => void
): void {
  AlertDialog.show({
    title: 'Save Changes?',
    message: `"${fileName}" has unsaved changes.`,
    alignment: DialogAlignment.Center,
    buttons: [
      {
        value: "Don't Save",
        action: onDontSave
      },
      {
        value: 'Cancel',
        action: (): void => {}
      },
      {
        value: 'Save',
        action: onSave
      }
    ]
  });
}

export function showDeleteNodeDialog(
  nodeName: string,
  isDir: boolean,
  onDelete: () => void
): void {
  AlertDialog.show({
    title: 'Confirm Delete',
    message: `Delete "${nodeName}"?${isDir ? ' Everything inside this folder will also be deleted.' : ''}`,
    alignment: DialogAlignment.Center,
    buttons: [
      { value: 'Cancel', action: (): void => {} },
      { value: 'Delete', action: onDelete }
    ]
  });
}

export function showAboutDialog(): void {
  AlertDialog.show({
    title: 'MDKit',
    message: 'A Markdown editor for HarmonyOS\nVersion 1.0.0',
    alignment: DialogAlignment.Center,
    buttons: [{ value: 'OK', action: (): void => {} }]
  });
}
