import { getFileName } from '../helpers/path-helpers';
import { TreeNode } from '../models/editor-models';
import { isSupportedTextFile } from './file-type-service';

export function isUriInsideDirectory(uri: string, dirPath: string): boolean {
  if (!uri || !dirPath) {
    return false;
  }
  return uri === dirPath || uri.startsWith(dirPath + '/');
}

export function buildExplorerTreeWithExternalFiles(
  rootNodes: TreeNode[],
  externalFileUris: string[],
  rootDir: string
): TreeNode[] {
  const nodes: TreeNode[] = [];
  const existingUris = new Set<string>();

  for (const node of rootNodes) {
    nodes.push(node);
    existingUris.add(node.uri);
  }

  const externalUris: string[] = [];
  const seenExternalUris = new Set<string>();
  for (const uri of externalFileUris) {
    if (!uri || seenExternalUris.has(uri) || isUriInsideDirectory(uri, rootDir) || existingUris.has(uri)) {
      continue;
    }
    if (!isSupportedTextFile(getFileName(uri))) {
      continue;
    }
    seenExternalUris.add(uri);
    externalUris.push(uri);
  }

  externalUris.sort((left: string, right: string) => getFileName(left).localeCompare(getFileName(right)));

  for (const uri of externalUris) {
    const node = new TreeNode();
    node.name = getFileName(uri);
    node.uri = uri;
    node.isDir = false;
    node.depth = 0;
    node.expanded = false;
    nodes.push(node);
  }

  return nodes;
}
