import { TreeNode } from '../../models/editor-models';
import { getImportedWorkspaceDir } from '../imported-file-service';

export function getMobileDeleteNodeDetailMessage(node: TreeNode, filesDir: string): string {
  if (!node || !filesDir) {
    return '';
  }
  const importedRoot = getImportedWorkspaceDir(filesDir);
  if (node.uri === importedRoot || node.uri.startsWith(importedRoot + '/')) {
    return 'This only deletes the Imported copy inside MarkFlow workspace. The original external file will not be deleted. Please confirm you have already exported or saved back anything you want to keep.';
  }
  return '';
}
