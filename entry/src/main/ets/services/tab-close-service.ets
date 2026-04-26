import { OpenFile } from '../models/editor-models';

export class TabCloseRequestHandlers {
  showUnsavedDialog: (
    fileName: string,
    onSave: () => void,
    onDontSave: () => void,
    onCancel?: () => void
  ) => void = (): void => {};
  saveFileAt: (index: number) => Promise<boolean> = async (): Promise<boolean> => false;
  closeTabAt: (index: number) => void = (): void => {};
}

export function requestTabClose(
  openFiles: OpenFile[],
  index: number,
  handlers: TabCloseRequestHandlers
): boolean {
  if (index < 0 || index >= openFiles.length) {
    return false;
  }

  const file = openFiles[index];
  if (!file.isModified) {
    handlers.closeTabAt(index);
    return true;
  }

  handlers.showUnsavedDialog(
    file.name,
    (): void => {
      void handlers.saveFileAt(index).then((saved: boolean): void => {
        if (saved) {
          handlers.closeTabAt(index);
        }
      });
    },
    (): void => {
      handlers.closeTabAt(index);
    },
    (): void => {}
  );
  return true;
}
