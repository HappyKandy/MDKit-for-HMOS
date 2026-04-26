import { TreeNode } from '../models/editor-models';

const IMPORTED_DIR_NAME = 'Imported';

function isImportedRootNode(node: TreeNode): boolean {
  return !!node && node.isDir && node.depth === 0 && node.name === IMPORTED_DIR_NAME;
}

function isImportedUri(uri: string, filesDir: string): boolean {
  if (!uri || !filesDir) {
    return false;
  }
  const importedRoot = filesDir + '/' + IMPORTED_DIR_NAME;
  return uri === importedRoot || uri.startsWith(importedRoot + '/');
}

function cloneNodeWithSection(node: TreeNode, section: string): TreeNode {
  const next = new TreeNode();
  next.name = node.name;
  next.uri = node.uri;
  next.isDir = node.isDir;
  next.depth = node.depth;
  next.expanded = node.expanded;
  next.explorerSection = section;
  return next;
}

function appendImportedChildren(root: TreeNode, items: TreeNode[]): TreeNode[] {
  const next: TreeNode[] = [];
  const adjustedRoot = cloneNodeWithSection(root, 'imported');
  adjustedRoot.expanded = true;
  next.push(adjustedRoot);
  for (const item of items) {
    const child = cloneNodeWithSection(item, 'imported');
    next.push(child);
  }
  return next;
}

export function annotateExplorerSections(treeNodes: TreeNode[], filesDir: string): TreeNode[] {
  return treeNodes.map((node: TreeNode) =>
    cloneNodeWithSection(node, isImportedUri(node.uri, filesDir) ? 'imported' : 'linked'));
}

export function createSectionedExplorerTree(treeNodes: TreeNode[], filesDir: string): TreeNode[] {
  const next: TreeNode[] = [];
  let importedRootIndex = -1;
  for (let i = 0; i < treeNodes.length; i++) {
    if (isImportedRootNode(treeNodes[i])) {
      importedRootIndex = i;
      break;
    }
  }

  if (importedRootIndex < 0) {
    return annotateExplorerSections(treeNodes, filesDir);
  }

  const importedRoot = treeNodes[importedRootIndex];
  const importedBranch: TreeNode[] = [];
  let branchEnd = importedRootIndex + 1;
  while (branchEnd < treeNodes.length && treeNodes[branchEnd].depth > importedRoot.depth) {
    importedBranch.push(treeNodes[branchEnd]);
    branchEnd++;
  }

  for (let i = 0; i < treeNodes.length; i++) {
    if (i === importedRootIndex) {
      const importedNodes = appendImportedChildren(importedRoot, importedBranch);
      for (const importedNode of importedNodes) {
        next.push(importedNode);
      }
      i = branchEnd - 1;
      continue;
    }
    next.push(cloneNodeWithSection(treeNodes[i], 'linked'));
  }

  return next;
}
