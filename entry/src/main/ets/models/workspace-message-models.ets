export class WorkspaceTreeContextMessage {
  index: number = -1;
  x: number = 0;
  y: number = 0;
}

export class WorkspaceConsoleMessage {
  handled: boolean = false;
  type: string = '';
  payload: string = '';
  textValue: string = '';
  numericValue: number = 0;
  booleanValue: boolean = false;
  treeContext: WorkspaceTreeContextMessage = new WorkspaceTreeContextMessage();
}
