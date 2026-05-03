import { OpenFile } from '../../models/editor-models';
import { FileAccessUiConfig, RuntimeDeviceType } from '../../models/device-file-access-models';
import { t } from '../localization-service';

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
  activeTabIndex: number,
  appLanguage: string
): string {
  if (activeTabIndex < 0 || activeTabIndex >= openFiles.length) {
    return '';
  }
  const file = openFiles[activeTabIndex];
  if (file.fileOrigin === 'imported-copy') {
    return file.originalSyncState === 'stale' ?
      t(appLanguage, 'status_imported_copy_stale') :
      t(appLanguage, 'status_imported_copy_synced');
  }
  if (file.fileOrigin === 'linked-file') {
    return t(appLanguage, 'status_workspace_file');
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
  activeTabIndex: number,
  appLanguage: string
): string {
  return shouldUseImportedCopyActions(runtimeDeviceType, openFiles, activeTabIndex) ?
    fileAccessUi.fileMenuSaveLabel :
    t(appLanguage, 'save_plain');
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
