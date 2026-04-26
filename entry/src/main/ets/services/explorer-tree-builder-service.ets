import { TreeNode } from '../models/editor-models';
import { loadTreeRootSync } from './explorer-actions-service';

export function buildWorkspaceTree(workspaceRootUri: string): TreeNode[] {
  if (!workspaceRootUri) {
    return [];
  }
  return loadTreeRootSync([], workspaceRootUri, 0);
}
