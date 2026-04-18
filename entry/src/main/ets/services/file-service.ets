import { fileIo as fs } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { TreeNode } from '../models/editor-models';

function isSupportedTextFile(name: string): boolean {
  return name.endsWith('.md') || name.endsWith('.txt') || name.endsWith('.markdown');
}

export function pathExists(path: string): boolean {
  return fs.accessSync(path);
}

export function readTextSync(path: string): string {
  const file = fs.openSync(path, fs.OpenMode.READ_ONLY);
  const stat = fs.statSync(path);
  const buf = new ArrayBuffer(stat.size);
  fs.readSync(file.fd, buf);
  fs.closeSync(file);
  const textDecoder = util.TextDecoder.create('utf-8');
  return textDecoder.decodeToString(new Uint8Array(buf));
}

export async function readText(path: string): Promise<string> {
  return readTextSync(path);
}

export function createTextFile(path: string, content: string): void {
  const file = fs.openSync(path, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY);
  fs.writeSync(file.fd, content);
  fs.closeSync(file);
}

export function writeText(path: string, content: string): void {
  const file = fs.openSync(path, fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
  fs.writeSync(file.fd, content);
  fs.closeSync(file);
}

export function writeTextCreate(path: string, content: string): void {
  const file = fs.openSync(path, fs.OpenMode.WRITE_ONLY | fs.OpenMode.CREATE);
  fs.writeSync(file.fd, content);
  fs.closeSync(file);
}

export function createDirectory(path: string): void {
  fs.mkdirSync(path);
}

export function deleteFile(path: string): void {
  fs.unlinkSync(path);
}

export function listTreeNodesSync(dirPath: string, depth: number): TreeNode[] {
  const names: string[] = fs.listFileSync(dirPath);
  const items: TreeNode[] = [];
  for (const name of names) {
    const node = new TreeNode();
    node.name = name;
    node.uri = dirPath + '/' + name;
    node.depth = depth;
    try {
      const stat = fs.statSync(node.uri);
      node.isDir = stat.isDirectory();
    } catch {
      node.isDir = !name.includes('.');
    }
    if (!node.isDir && !isSupportedTextFile(name)) {
      continue;
    }
    items.push(node);
  }
  items.sort((a, b) => {
    if (a.isDir !== b.isDir) {
      return a.isDir ? -1 : 1;
    }
    return a.name.localeCompare(b.name);
  });
  return items;
}

export async function listTreeNodes(dirPath: string, depth: number): Promise<TreeNode[]> {
  const names: string[] = await fs.listFile(dirPath);
  const items: TreeNode[] = [];
  for (const name of names) {
    const node = new TreeNode();
    node.name = name;
    node.uri = dirPath + '/' + name;
    node.depth = depth;
    try {
      const stat = fs.statSync(node.uri);
      node.isDir = stat.isDirectory();
    } catch {
      node.isDir = !name.includes('.');
    }
    if (!node.isDir && !isSupportedTextFile(name)) {
      continue;
    }
    items.push(node);
  }
  items.sort((a, b) => {
    if (a.isDir !== b.isDir) {
      return a.isDir ? -1 : 1;
    }
    return a.name.localeCompare(b.name);
  });
  return items;
}

export function deleteDirectoryRecursive(dirPath: string): void {
  const names: string[] = fs.listFileSync(dirPath);
  for (const name of names) {
    const childPath = dirPath + '/' + name;
    try {
      const stat = fs.statSync(childPath);
      if (stat.isDirectory()) {
        deleteDirectoryRecursive(childPath);
      } else {
        fs.unlinkSync(childPath);
      }
    } catch {
      // ignore individual errors
    }
  }
  fs.rmdirSync(dirPath);
}

export function copyDirectoryRecursive(srcPath: string, destPath: string): void {
  fs.mkdirSync(destPath);
  const names: string[] = fs.listFileSync(srcPath);
  for (const name of names) {
    const srcChild = srcPath + '/' + name;
    const destChild = destPath + '/' + name;
    try {
      const stat = fs.statSync(srcChild);
      if (stat.isDirectory()) {
        copyDirectoryRecursive(srcChild, destChild);
      } else {
        createTextFile(destChild, readTextSync(srcChild));
      }
    } catch {
      // ignore individual errors
    }
  }
}
