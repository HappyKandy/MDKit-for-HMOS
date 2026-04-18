import { dirFromUri } from '../helpers/path-helpers';
import { TreeNode } from '../models/editor-models';

export function appendTreeNodes(treeNodes: TreeNode[], items: TreeNode[]): TreeNode[] {
  return [...treeNodes, ...items];
}

export function collapseTreeDirectory(treeNodes: TreeNode[], index: number): TreeNode[] {
  const node = treeNodes[index];
  if (!node || !node.isDir) {
    return [...treeNodes];
  }
  node.expanded = false;
  let count = 0;
  for (let i = index + 1; i < treeNodes.length && treeNodes[i].depth > node.depth; i++) {
    count++;
  }
  const nextNodes = [...treeNodes];
  nextNodes.splice(index + 1, count);
  return nextNodes;
}

export function expandTreeDirectory(treeNodes: TreeNode[], index: number, childItems: TreeNode[]): TreeNode[] {
  const node = treeNodes[index];
  if (!node || !node.isDir) {
    return [...treeNodes];
  }
  node.expanded = true;
  const nextNodes = [...treeNodes];
  const after = nextNodes.splice(index + 1);
  return [...nextNodes, ...childItems, ...after];
}

export function getDirectoryForNode(node: TreeNode): string {
  if (node.isDir) {
    return node.uri;
  }
  return dirFromUri(node.uri);
}

export function countNodeBranch(treeNodes: TreeNode[], index: number): number {
  const node = treeNodes[index];
  if (!node) {
    return 0;
  }
  let removeCount = 1;
  if (node.isDir) {
    for (let i = index + 1; i < treeNodes.length && treeNodes[i].depth > node.depth; i++) {
      removeCount++;
    }
  }
  return removeCount;
}

export function removeTreeNodeBranch(treeNodes: TreeNode[], index: number): TreeNode[] {
  const removeCount = countNodeBranch(treeNodes, index);
  if (removeCount <= 0) {
    return [...treeNodes];
  }
  const nextNodes = [...treeNodes];
  nextNodes.splice(index, removeCount);
  return nextNodes;
}

export function buildPasteTargetPath(
  destDir: string,
  clipboardPath: string,
  clipboardName: string,
  clipboardIsDir: boolean,
  exists: (path: string) => boolean
): string {
  if (!clipboardPath || destDir.startsWith(clipboardPath)) {
    return '';
  }
  let destName = clipboardName;
  let destPath = destDir + '/' + destName;
  let counter = 1;
  while (exists(destPath)) {
    const dotIdx = clipboardName.lastIndexOf('.');
    if (dotIdx > 0 && !clipboardIsDir) {
      destName = clipboardName.substring(0, dotIdx) + `_${counter}` + clipboardName.substring(dotIdx);
    } else {
      destName = `${clipboardName}_${counter}`;
    }
    destPath = destDir + '/' + destName;
    counter++;
  }
  return destPath;
}
