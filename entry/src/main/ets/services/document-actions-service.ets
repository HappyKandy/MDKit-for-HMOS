import { picker } from '@kit.CoreFileKit';
import { getFileName } from '../helpers/path-helpers';
import { OpenFile } from '../models/editor-models';
import { createTextFile, pathExists, readText, writeText, writeTextCreate } from './file-service';

export async function pickDocumentUris(maxSelectNumber: number): Promise<string[]> {
  const docPicker = new picker.DocumentViewPicker();
  const uris = await docPicker.select({
    maxSelectNumber,
    fileSuffixFilters: ['.md', '.markdown', '.txt']
  });
  return uris ? [...uris] : [];
}

export async function loadOpenFile(uri: string, fileName?: string): Promise<OpenFile> {
  const file = new OpenFile();
  file.name = fileName || getFileName(uri);
  file.uri = uri;
  file.content = await readText(uri);
  file.isModified = false;
  return file;
}

export function saveDocument(uri: string, content: string): void {
  writeText(uri, content);
}

export async function saveDocumentAs(defaultFileName: string, content: string): Promise<string> {
  const saveOpts = new picker.DocumentSaveOptions();
  saveOpts.newFileNames = [defaultFileName || 'document.md'];
  const docPicker = new picker.DocumentViewPicker();
  const uris = await docPicker.save(saveOpts);
  if (!uris || uris.length === 0) {
    return '';
  }
  writeTextCreate(uris[0], content);
  return uris[0];
}

export function createUntitledDocument(baseDir: string): OpenFile {
  let name = 'untitled.md';
  let path = baseDir + '/' + name;
  let counter = 1;
  while (pathExists(path)) {
    name = `untitled_${counter}.md`;
    path = baseDir + '/' + name;
    counter++;
  }
  createTextFile(path, '');
  const file = new OpenFile();
  file.name = name;
  file.uri = path;
  file.content = '';
  file.isModified = false;
  return file;
}
