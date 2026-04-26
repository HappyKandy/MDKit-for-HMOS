import { common } from '@kit.AbilityKit';
import { picker } from '@kit.CoreFileKit';

export async function pickWorkspaceFolderUri(context: common.UIAbilityContext): Promise<string> {
  const docPicker = new picker.DocumentViewPicker(context);
  const uris = await docPicker.select({
    maxSelectNumber: 1,
    selectMode: picker.DocumentSelectMode.FOLDER
  });
  if (!uris || uris.length === 0) {
    return '';
  }
  return uris[0];
}
