export class WorkspaceShortcutHandlers {
  hasActiveTab: () => boolean = (): boolean => false;
  isSearchVisible: () => boolean = (): boolean => false;
  isSettingsVisible: () => boolean = (): boolean => false;
  isMenuOpen: () => boolean = (): boolean => false;
  isTreeContextVisible: () => boolean = (): boolean => false;

  onSave: () => void = (): void => {};
  onSaveAs: () => void = (): void => {};
  onSaveToOriginal: () => void = (): void => {};
  onOpenFile: () => void = (): void => {};
  onOpenSearch: () => void = (): void => {};
  onOpenReplace: () => void = (): void => {};
  onCloseActiveTab: () => void = (): void => {};
  onToggleExplorer: () => void = (): void => {};
  onTogglePreview: () => void = (): void => {};
  onCloseSearch: () => void = (): void => {};
  onCloseSettings: () => void = (): void => {};
  onCloseMenu: () => void = (): void => {};
  onCloseTreeContext: () => void = (): void => {};
}

function handleEscapeShortcut(handlers: WorkspaceShortcutHandlers): boolean {
  if (handlers.isTreeContextVisible()) {
    handlers.onCloseTreeContext();
    return true;
  }
  if (handlers.isMenuOpen()) {
    handlers.onCloseMenu();
    return true;
  }
  if (handlers.isSearchVisible()) {
    handlers.onCloseSearch();
    return true;
  }
  if (handlers.isSettingsVisible()) {
    handlers.onCloseSettings();
    return true;
  }
  return false;
}

export function handleWorkspaceShortcut(command: string, handlers: WorkspaceShortcutHandlers): boolean {
  switch (command) {
    case 'save':
      handlers.onSave();
      return true;
    case 'saveAs':
      handlers.onSaveAs();
      return true;
    case 'saveToOriginal':
      handlers.onSaveToOriginal();
      return true;
    case 'openFile':
      handlers.onOpenFile();
      return true;
    case 'find':
      handlers.onOpenSearch();
      return true;
    case 'replace':
      handlers.onOpenReplace();
      return true;
    case 'closeTab':
      if (handlers.hasActiveTab()) {
        handlers.onCloseActiveTab();
      }
      return true;
    case 'toggleExplorer':
      handlers.onToggleExplorer();
      return true;
    case 'togglePreview':
      handlers.onTogglePreview();
      return true;
    case 'escape':
      return handleEscapeShortcut(handlers);
    default:
      return false;
  }
}
