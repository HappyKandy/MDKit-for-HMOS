import { pathExists } from './file-service';
import { RecentWorkspaceItem } from '../models/editor-models';
import { rememberRecentWorkspace } from './preferences-service';
import { getWorkspaceRootName, isPrivateWorkspaceRoot } from './workspace-folder-service';

export class RestoredWorkspaceRootState {
  uri: string = '';
  name: string = '';
}

export function resolveStartupWorkspaceRoot(
  savedWorkspaceRootUri: string,
  savedWorkspaceRootName: string,
  privateRootUri: string
): RestoredWorkspaceRootState {
  const state = new RestoredWorkspaceRootState();
  if (savedWorkspaceRootUri && pathExists(savedWorkspaceRootUri)) {
    state.uri = savedWorkspaceRootUri;
    state.name = getWorkspaceRootName(savedWorkspaceRootUri, privateRootUri, savedWorkspaceRootName);
    return state;
  }
  state.uri = privateRootUri;
  state.name = getWorkspaceRootName(privateRootUri, privateRootUri);
  return state;
}

export function rememberWorkspaceFolder(
  recentWorkspaces: RecentWorkspaceItem[],
  workspaceRootUri: string,
  workspaceRootName: string,
  privateRootUri: string
): RecentWorkspaceItem[] {
  if (!workspaceRootUri || isPrivateWorkspaceRoot(workspaceRootUri, privateRootUri)) {
    return [...recentWorkspaces];
  }
  return rememberRecentWorkspace(recentWorkspaces, workspaceRootUri, workspaceRootName);
}
