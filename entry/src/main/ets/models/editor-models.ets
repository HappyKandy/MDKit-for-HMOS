export class OpenFile {
  name: string = '';
  uri: string = '';
  content: string = '';
  isModified: boolean = false;
}

export class TreeNode {
  name: string = '';
  uri: string = '';
  isDir: boolean = false;
  depth: number = 0;
  expanded: boolean = false;
}

export class WorkspaceTabItem {
  name: string = '';
  isModified: boolean = false;
}

export class EditorSessionState {
  openFiles: OpenFile[] = [];
  activeTabIndex: number = -1;
  currentContent: string = '';
}

export class TreeClipboardState {
  path: string = '';
  name: string = '';
  isDir: boolean = false;
}

export class ExplorerDeleteResult {
  deletedPath: string = '';
  isDir: boolean = false;
  treeNodes: TreeNode[] = [];
}

export class WorkspaceExplorerState {
  folderName: string = '';
  treeVisible: boolean = false;
  treeWidth: number = 160;
  clipboardReady: boolean = false;
  treeNodes: TreeNode[] = [];
}
