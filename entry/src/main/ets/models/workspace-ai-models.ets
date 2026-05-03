export class WorkspaceAiRange {
  startLine: number = 0;
  startCh: number = 0;
  endLine: number = 0;
  endCh: number = 0;
}

export class WorkspaceAiCursor {
  line: number = 0;
  ch: number = 0;
}

export class WorkspaceAiDocumentContext {
  hasActiveFile: boolean = false;
  fileName: string = '';
  language: string = '';
  documentKind: string = 'text';
  content: string = '';
}

export class WorkspaceAiSelectionContext {
  hasActiveFile: boolean = false;
  fileName: string = '';
  language: string = '';
  documentKind: string = 'text';
  selectionText: string = '';
  hasSelection: boolean = false;
  range: WorkspaceAiRange = new WorkspaceAiRange();
  cursor: WorkspaceAiCursor = new WorkspaceAiCursor();
}

export class WorkspaceAiEditorContext {
  hasActiveFile: boolean = false;
  fileName: string = '';
  language: string = '';
  documentKind: string = 'text';
  content: string = '';
  selectionText: string = '';
  hasSelection: boolean = false;
  range: WorkspaceAiRange = new WorkspaceAiRange();
  cursor: WorkspaceAiCursor = new WorkspaceAiCursor();
}
