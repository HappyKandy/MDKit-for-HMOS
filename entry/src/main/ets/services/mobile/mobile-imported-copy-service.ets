import { OpenFile } from '../../models/editor-models';
import { RuntimeDeviceType } from '../../models/device-file-access-models';
import { ImportedFileLink } from '../../models/imported-file-models';
import { applyImportedFileMetadata } from '../imported-file-service';
import {
  findImportedFileLinkByCopyUri,
  rememberImportedFileLink,
  removeImportedFileLinkByCopyUri,
  removeImportedFileLinksByCopyPrefix
} from '../imported-file-link-service';

export function rememberImportedCopyLink(
  importedFileLinks: ImportedFileLink[],
  copyUri: string,
  sourceUri: string,
  sourceName: string
): ImportedFileLink[] {
  return rememberImportedFileLink(importedFileLinks, copyUri, sourceUri, sourceName);
}

export function removeImportedCopyLink(
  importedFileLinks: ImportedFileLink[],
  copyUri: string
): ImportedFileLink[] {
  return removeImportedFileLinkByCopyUri(importedFileLinks, copyUri);
}

export function removeImportedCopyLinksByPrefix(
  importedFileLinks: ImportedFileLink[],
  copyPathPrefix: string
): ImportedFileLink[] {
  return removeImportedFileLinksByCopyPrefix(importedFileLinks, copyPathPrefix);
}

export function applyFileOriginMetadata(
  file: OpenFile,
  importedFileLinks: ImportedFileLink[],
  runtimeDeviceType: RuntimeDeviceType,
  filesDir: string
): OpenFile {
  const link = findImportedFileLinkByCopyUri(importedFileLinks, file.uri);
  if (!link) {
    if (runtimeDeviceType !== RuntimeDeviceType.TWO_IN_ONE) {
      file.fileOrigin = 'linked-file';
    } else if (file.uri && !file.uri.startsWith(filesDir + '/')) {
      file.fileOrigin = 'linked-file';
    } else {
      file.fileOrigin = 'workspace';
    }
    return file;
  }
  return applyImportedFileMetadata(file, link.sourceUri);
}
