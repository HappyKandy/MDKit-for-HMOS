import { OpenFile } from '../../models/editor-models';

export class MobileExplorerSyncResult {
  explorerFiles: string[] = [];
  changed: boolean = false;
}

export function rememberMobileExplorerFile(
  explorerFiles: string[],
  uri: string,
  filesDir: string
): MobileExplorerSyncResult {
  const result = new MobileExplorerSyncResult();
  result.explorerFiles = [...explorerFiles];
  if (!uri || uri.startsWith(filesDir + '/') || explorerFiles.includes(uri)) {
    return result;
  }
  result.explorerFiles = [...explorerFiles, uri];
  result.changed = true;
  return result;
}

export function removeMobileExplorerFileByUri(
  explorerFiles: string[],
  uri: string
): MobileExplorerSyncResult {
  const result = new MobileExplorerSyncResult();
  const next = explorerFiles.filter((item: string) => item !== uri);
  result.explorerFiles = next;
  result.changed = next.length !== explorerFiles.length;
  return result;
}

export function syncMobileExplorerWithOpenFiles(
  explorerFiles: string[],
  openFiles: OpenFile[],
  filesDir: string
): MobileExplorerSyncResult {
  const result = new MobileExplorerSyncResult();
  const merged: string[] = [];
  for (const uri of explorerFiles) {
    if (uri && !uri.startsWith(filesDir + '/') && !merged.includes(uri)) {
      merged.push(uri);
    }
  }
  for (const file of openFiles) {
    if (file.uri && !file.uri.startsWith(filesDir + '/') && !merged.includes(file.uri)) {
      merged.push(file.uri);
    }
  }
  result.explorerFiles = merged;
  result.changed =
    merged.length !== explorerFiles.length ||
    merged.some((uri: string, index: number) => uri !== explorerFiles[index]);
  return result;
}
