import { ImportedFileLink } from '../models/imported-file-models';

function createImportedFileLink(copyUri: string, sourceUri: string, sourceName: string): ImportedFileLink {
  const link = new ImportedFileLink();
  link.copyUri = copyUri;
  link.sourceUri = sourceUri;
  link.sourceName = sourceName;
  return link;
}

export function normalizeImportedFileLinks(items: ImportedFileLink[]): ImportedFileLink[] {
  const normalized: ImportedFileLink[] = [];
  const seenCopyUris = new Set<string>();
  for (const item of items) {
    if (!item || !item.copyUri || !item.sourceUri || seenCopyUris.has(item.copyUri)) {
      continue;
    }
    seenCopyUris.add(item.copyUri);
    normalized.push(createImportedFileLink(item.copyUri, item.sourceUri, item.sourceName));
  }
  return normalized;
}

export function rememberImportedFileLink(
  items: ImportedFileLink[],
  copyUri: string,
  sourceUri: string,
  sourceName: string
): ImportedFileLink[] {
  if (!copyUri || !sourceUri) {
    return normalizeImportedFileLinks(items);
  }
  const next: ImportedFileLink[] = [createImportedFileLink(copyUri, sourceUri, sourceName)];
  for (const item of items) {
    if (item.copyUri !== copyUri) {
      next.push(item);
    }
  }
  return normalizeImportedFileLinks(next);
}

export function removeImportedFileLinkByCopyUri(items: ImportedFileLink[], copyUri: string): ImportedFileLink[] {
  return normalizeImportedFileLinks(items.filter((item: ImportedFileLink) => item.copyUri !== copyUri));
}

export function removeImportedFileLinksByCopyPrefix(items: ImportedFileLink[], copyPathPrefix: string): ImportedFileLink[] {
  return normalizeImportedFileLinks(
    items.filter((item: ImportedFileLink) =>
      item.copyUri !== copyPathPrefix && !item.copyUri.startsWith(copyPathPrefix + '/'))
  );
}

export function findImportedFileLinkByCopyUri(items: ImportedFileLink[], copyUri: string): ImportedFileLink | undefined {
  return items.find((item: ImportedFileLink) => item.copyUri === copyUri);
}

export function findImportedFileLinkBySourceUri(items: ImportedFileLink[], sourceUri: string): ImportedFileLink | undefined {
  return items.find((item: ImportedFileLink) => item.sourceUri === sourceUri);
}
