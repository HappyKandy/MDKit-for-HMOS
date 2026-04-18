import {
  copyDirectoryRecursive,
  createDirectory,
  createTextFile,
  deleteDirectoryRecursive,
  deleteFile,
  listTreeNodes,
  listTreeNodesSync,
  pathExists,
  readTextSync
} from './file-service';
import {
  appendTreeNodes,
  buildPasteTargetPath,
  collapseTreeDirectory,
  expandTreeDirectory,
  removeTreeNodeBranch
} from './tree-service';
import { ExplorerDeleteResult, TreeClipboardState, TreeNode } from '../models/editor-models';

export function loadTreeRootSync(treeNodes: TreeNode[], dirPath: string, depth: number): TreeNode[] {
  const items = listTreeNodesSync(dirPath, depth);
  return appendTreeNodes(treeNodes, items);
}

export async function loadTreeRoot(treeNodes: TreeNode[], dirPath: string, depth: number): Promise<TreeNode[]> {
  const items = await listTreeNodes(dirPath, depth);
  return appendTreeNodes(treeNodes, items);
}

export async function toggleExplorerDirectory(treeNodes: TreeNode[], index: number): Promise<TreeNode[]> {
  const node = treeNodes[index];
  if (!node || !node.isDir) {
    return [...treeNodes];
  }
  if (node.expanded) {
    return collapseTreeDirectory(treeNodes, index);
  }
  const childItems = await listTreeNodes(node.uri, node.depth + 1);
  return expandTreeDirectory(treeNodes, index, childItems);
}

export function createFileInDirectory(dirPath: string): void {
  let name = 'new_file.md';
  let path = dirPath + '/' + name;
  let counter = 1;
  while (pathExists(path)) {
    name = `new_file_${counter}.md`;
    path = dirPath + '/' + name;
    counter++;
  }
  createTextFile(path, '');
}

export function createFolderInDirectory(dirPath: string): void {
  let name = 'new_folder';
  let path = dirPath + '/' + name;
  let counter = 1;
  while (pathExists(path)) {
    name = `new_folder_${counter}`;
    path = dirPath + '/' + name;
    counter++;
  }
  createDirectory(path);
}

export function deleteExplorerNode(treeNodes: TreeNode[], index: number): ExplorerDeleteResult {
  const result = new ExplorerDeleteResult();
  const node = treeNodes[index];
  if (!node) {
    result.treeNodes = [...treeNodes];
    return result;
  }

  result.deletedPath = node.uri;
  result.isDir = node.isDir;
  if (node.isDir) {
    deleteDirectoryRecursive(node.uri);
  } else {
    deleteFile(node.uri);
  }
  result.treeNodes = removeTreeNodeBranch(treeNodes, index);
  return result;
}

export function pasteClipboardNode(
  node: TreeNode,
  clipboard: TreeClipboardState
): boolean {
  const destDir = node.isDir ? node.uri : node.uri.substring(0, node.uri.lastIndexOf('/'));
  const destPath = buildPasteTargetPath(
    destDir,
    clipboard.path,
    clipboard.name,
    clipboard.isDir,
    pathExists
  );
  if (!destPath) {
    return false;
  }

  if (clipboard.isDir) {
    copyDirectoryRecursive(clipboard.path, destPath);
  } else {
    createTextFile(destPath, readTextSync(clipboard.path));
  }
  return true;
}
