import { dirFromUri, getFileName } from '../helpers/path-helpers';

export const PRIVATE_WORKSPACE_NAME = 'MarkFlow Files';

export function isPrivateWorkspaceRoot(workspaceRootUri: string, privateRootUri: string): boolean {
  return !!workspaceRootUri && !!privateRootUri && workspaceRootUri === privateRootUri;
}

export function getWorkspaceRootName(
  workspaceRootUri: string,
  privateRootUri: string,
  preferredName: string = ''
): string {
  if (isPrivateWorkspaceRoot(workspaceRootUri, privateRootUri)) {
    return PRIVATE_WORKSPACE_NAME;
  }
  return preferredName || getFileName(workspaceRootUri) || 'Workspace';
}

export function isUriInsideWorkspaceRoot(uri: string, workspaceRootUri: string): boolean {
  if (!uri || !workspaceRootUri) {
    return false;
  }
  return uri === workspaceRootUri || uri.startsWith(workspaceRootUri + '/');
}

export function resolveWorkspaceRootFromFile(uri: string): string {
  return dirFromUri(uri);
}

export function shouldSwitchWorkspaceRootForOpenedFile(
  currentWorkspaceRootUri: string,
  privateRootUri: string,
  fileUri: string
): boolean {
  if (!fileUri) {
    return false;
  }
  if (!currentWorkspaceRootUri) {
    return true;
  }
  if (isUriInsideWorkspaceRoot(fileUri, currentWorkspaceRootUri)) {
    return false;
  }
  return isPrivateWorkspaceRoot(currentWorkspaceRootUri, privateRootUri);
}
