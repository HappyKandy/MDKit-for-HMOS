import { TreeNode } from '../models/editor-models';
import { listTreeNodesSync } from './file-service';
import { expandTreeDirectory } from './tree-service';

const IMPORTED_DIR_NAME = 'Imported';

export function expandImportedRootForMobile(treeNodes: TreeNode[]): TreeNode[] {
  const importedIndex = treeNodes.findIndex((node: TreeNode) =>
    node.isDir && node.depth === 0 && node.name === IMPORTED_DIR_NAME);
  if (importedIndex < 0) {
    return [...treeNodes];
  }

  const importedNode = treeNodes[importedIndex];
  const hasVisibleChildren =
    importedIndex + 1 < treeNodes.length && treeNodes[importedIndex + 1].depth > importedNode.depth;
  if (hasVisibleChildren) {
    const nextNodes = [...treeNodes];
    nextNodes[importedIndex].expanded = true;
    return nextNodes;
  }

  const childItems = listTreeNodesSync(importedNode.uri, importedNode.depth + 1);
  return expandTreeDirectory(treeNodes, importedIndex, childItems);
}
