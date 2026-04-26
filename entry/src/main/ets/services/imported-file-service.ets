import { OpenFile } from '../models/editor-models';
import { ImportedFileLink } from '../models/imported-file-models';
import { getFileName } from '../helpers/path-helpers';
import { createDirectory, createTextFile, pathExists, readText, writeText } from './file-service';
import { findImportedFileLinkBySourceUri } from './imported-file-link-service';

const IMPORTED_DIR_NAME = 'Imported';

export class ImportedFileResult {
  file: OpenFile = new OpenFile();
  link: ImportedFileLink = new ImportedFileLink();
}

export class SaveBackToOriginalResult {
  status: string = 'failed';
  targetUri: string = '';
}

function splitFileNameParts(fileName: string): [string, string] {
  const normalized = fileName || 'document.txt';
  if (normalized.startsWith('.') && normalized.indexOf('.', 1) < 0) {
    return [normalized, ''];
  }
  const dotIndex = normalized.lastIndexOf('.');
  if (dotIndex <= 0) {
    return [normalized, ''];
  }
  return [normalized.substring(0, dotIndex), normalized.substring(dotIndex)];
}

export function getImportedWorkspaceDir(filesDir: string): string {
  return filesDir + '/' + IMPORTED_DIR_NAME;
}

export function ensureImportedWorkspaceDir(filesDir: string): string {
  const importedDir = getImportedWorkspaceDir(filesDir);
  if (!pathExists(importedDir)) {
    createDirectory(importedDir);
  }
  return importedDir;
}

function buildUniqueImportedCopyPath(baseDir: string, fileName: string): string {
  const parts = splitFileNameParts(fileName);
  const baseName = parts[0];
  const suffix = parts[1];
  let nextName = baseName + suffix;
  let nextPath = baseDir + '/' + nextName;
  let counter = 1;
  while (pathExists(nextPath)) {
    nextName = `${baseName}_${counter}${suffix}`;
    nextPath = baseDir + '/' + nextName;
    counter++;
  }
  return nextPath;
}

function createImportedOpenFile(copyUri: string, sourceUri: string, content: string): OpenFile {
  const file = new OpenFile();
  file.name = getFileName(copyUri);
  file.uri = copyUri;
  file.content = content;
  file.isModified = false;
  file.fileOrigin = 'imported-copy';
  file.originalSourceUri = sourceUri;
  file.originalSyncState = 'synced';
  return file;
}

export async function importExternalFileToWorkspace(
  filesDir: string,
  sourceUri: string,
  existingLinks: ImportedFileLink[]
): Promise<ImportedFileResult> {
  const existingLink = findImportedFileLinkBySourceUri(existingLinks, sourceUri);
  if (existingLink && existingLink.copyUri && pathExists(existingLink.copyUri)) {
    const content = await readText(existingLink.copyUri);
    const result = new ImportedFileResult();
    result.file = createImportedOpenFile(existingLink.copyUri, existingLink.sourceUri, content);
    result.link = existingLink;
    return result;
  }

  const importedDir = ensureImportedWorkspaceDir(filesDir);
  const sourceName = getFileName(sourceUri);
  const copyUri = buildUniqueImportedCopyPath(importedDir, sourceName);
  const content = await readText(sourceUri);
  createTextFile(copyUri, content);

  const result = new ImportedFileResult();
  result.file = createImportedOpenFile(copyUri, sourceUri, content);
  result.link.copyUri = copyUri;
  result.link.sourceUri = sourceUri;
  result.link.sourceName = sourceName;
  return result;
}

export function applyImportedFileMetadata(file: OpenFile, sourceUri: string): OpenFile {
  file.fileOrigin = 'imported-copy';
  file.originalSourceUri = sourceUri;
  if (!file.originalSyncState) {
    file.originalSyncState = 'synced';
  }
  return file;
}

export async function saveImportedFileBackToOriginal(
  file: OpenFile,
  content: string,
  saveFallback: (defaultFileName: string, body: string) => Promise<string>
): Promise<SaveBackToOriginalResult> {
  const result = new SaveBackToOriginalResult();
  if (file.originalSourceUri) {
    try {
      writeText(file.originalSourceUri, content);
      result.status = 'saved';
      result.targetUri = file.originalSourceUri;
      return result;
    } catch (_) {
    }
  }
  const fallbackUri = await saveFallback(file.name || 'document.txt', content);
  if (!fallbackUri) {
    result.status = 'cancelled';
    return result;
  }
  result.status = 'saved';
  result.targetUri = fallbackUri;
  return result;
}
