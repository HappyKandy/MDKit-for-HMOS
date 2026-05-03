import { TreeNode } from '../../models/editor-models';
import { getImportedWorkspaceDir } from '../imported-file-service';
import { normalizeAppLanguage } from '../localization-service';

export function getMobileDeleteNodeDetailMessage(node: TreeNode, filesDir: string, appLanguage: string): string {
  if (!node || !filesDir) {
    return '';
  }
  const importedRoot = getImportedWorkspaceDir(filesDir);
  if (node.uri === importedRoot || node.uri.startsWith(importedRoot + '/')) {
    if (normalizeAppLanguage(appLanguage) === 'zh') {
      return '这里只会删除 MarkFlow 工作区中的导入副本，不会删除原始外部文件。请先确认你已经把需要保留的内容导出或保存回原文件。';
    }
    return 'This only deletes the Imported copy inside MarkFlow workspace. The original external file will not be deleted. Please confirm you have already exported or saved back anything you want to keep.';
  }
  return '';
}
