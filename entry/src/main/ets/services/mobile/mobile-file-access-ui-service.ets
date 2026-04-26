import { OpenFile } from '../../models/editor-models';
import { FileAccessUiConfig, RuntimeDeviceType } from '../../models/device-file-access-models';

export class ImportCopyNoticeState {
  showImportCopyNotice: boolean = false;
  pendingImportUris: string[] = [];
}

export function shouldShowFileModeNotice(skipFirstLaunchFileModeNotice: boolean): boolean {
  return !skipFirstLaunchFileModeNotice;
}

export function toggleNoticePreference(currentValue: boolean): boolean {
  return !currentValue;
}

export function openImportCopyNoticeState(uris: string[]): ImportCopyNoticeState {
  const state = new ImportCopyNoticeState();
  state.showImportCopyNotice = true;
  state.pendingImportUris = [...uris];
  return state;
}

export function closeImportCopyNoticeState(): ImportCopyNoticeState {
  return new ImportCopyNoticeState();
}

export function getActiveFileOriginStatus(
  openFiles: OpenFile[],
  activeTabIndex: number
): string {
  if (activeTabIndex < 0 || activeTabIndex >= openFiles.length) {
    return '';
  }
  const file = openFiles[activeTabIndex];
  if (file.fileOrigin === 'imported-copy') {
    return file.originalSyncState === 'stale' ?
      'Imported Copy · Original Not Updated' :
      'Imported Copy · Original Up to Date';
  }
  if (file.fileOrigin === 'linked-file') {
    return 'Workspace File';
  }
  return '';
}

export function shouldUseImportedCopyActions(
  runtimeDeviceType: RuntimeDeviceType,
  openFiles: OpenFile[],
  activeTabIndex: number
): boolean {
  if (runtimeDeviceType === RuntimeDeviceType.TWO_IN_ONE) {
    return false;
  }
  if (activeTabIndex < 0 || activeTabIndex >= openFiles.length) {
    return false;
  }
  return openFiles[activeTabIndex].fileOrigin === 'imported-copy';
}

export function getCurrentFileMenuSaveLabel(
  fileAccessUi: FileAccessUiConfig,
  runtimeDeviceType: RuntimeDeviceType,
  openFiles: OpenFile[],
  activeTabIndex: number
): string {
  return shouldUseImportedCopyActions(runtimeDeviceType, openFiles, activeTabIndex) ?
    fileAccessUi.fileMenuSaveLabel :
    'Save';
}

export function getCurrentFileMenuSecondarySaveLabel(
  fileAccessUi: FileAccessUiConfig,
  runtimeDeviceType: RuntimeDeviceType,
  openFiles: OpenFile[],
  activeTabIndex: number
): string {
  return shouldUseImportedCopyActions(runtimeDeviceType, openFiles, activeTabIndex) ?
    fileAccessUi.fileMenuSecondarySaveLabel :
    '';
}

export function getCurrentFileMenuSecondarySaveShortcut(
  fileAccessUi: FileAccessUiConfig,
  runtimeDeviceType: RuntimeDeviceType,
  openFiles: OpenFile[],
  activeTabIndex: number
): string {
  return shouldUseImportedCopyActions(runtimeDeviceType, openFiles, activeTabIndex) ?
    fileAccessUi.fileMenuSecondarySaveShortcut :
    '';
}
