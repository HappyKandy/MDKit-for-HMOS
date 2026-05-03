import { webview } from '@kit.ArkWeb';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { getFileName } from '../helpers/path-helpers';
import { DOMAIN, TAG } from '../constants/editor-constants';
import { RuntimeDeviceType } from '../models/device-file-access-models';
import { OpenFile, EditorSessionState } from '../models/editor-models';
import { ImportedFileLink } from '../models/imported-file-models';
import { NewFileTemplateOption } from '../models/new-file-models';
import {
  appendAndActivateOpenFile,
  findOpenFileIndex,
  getFileContentForSave,
  markOpenFileSaved,
  updateOpenFileAfterSaveAs
} from './session-service';
import {
  createUntitledDocument,
  loadOpenFile,
  pickDocumentUris,
  saveDocument,
  saveDocumentAs
} from './document-actions-service';
import {
  importExternalFileToWorkspace,
  saveImportedFileBackToOriginal
} from './imported-file-service';
import {
  PdfExportRequest,
  exportCurrentPdf as exportCurrentPdfWithRouting
} from './pdf-export-orchestration-service';
import { showSaveBackToOriginalFailedDialog } from './dialog-service';

export class WorkspaceFileControllerHost {
  getAbilityContext: () => common.UIAbilityContext = () => ({} as common.UIAbilityContext);
  getEditorController: () => webview.WebviewController = () => new webview.WebviewController();
  getRuntimeDeviceType: () => RuntimeDeviceType = () => RuntimeDeviceType.PHONE;
  getAppLanguage: () => string = () => 'zh';
  getFilesDir: () => string = () => '';
  getNewFileTargetDir: () => string = () => '';
  getIsEditorReady: () => boolean = () => false;
  getOpenFiles: () => OpenFile[] = () => [];
  setOpenFiles: (openFiles: OpenFile[]) => void = (_: OpenFile[]): void => {};
  getActiveTabIndex: () => number = () => -1;
  setActiveTabIndex: (index: number) => void = (_: number): void => {};
  getCurrentContent: () => string = () => '';
  setCurrentContent: (content: string) => void = (_: string): void => {};
  getImportedFileLinks: () => ImportedFileLink[] = () => [];
  getSkipImportCopyNotice: () => boolean = () => false;
  getPendingImportUris: () => string[] = () => [];
  openImportCopyNotice: (uris: string[]) => void = (_: string[]): void => {};
  closeImportCopyNotice: () => void = (): void => {};
  persistWorkspacePreferences: () => void = (): void => {};
  applyImportedMetadata: (file: OpenFile) => OpenFile = (file: OpenFile): OpenFile => file;
  rememberFile: (file: OpenFile) => void = (_: OpenFile): void => {};
  rememberExplorerFile: (uri: string) => void = (_: string): void => {};
  removeExplorerFileByUri: (uri: string) => void = (_: string): void => {};
  rememberImportedFileLink: (copyUri: string, sourceUri: string, sourceName: string) => void =
    (_copyUri: string, _sourceUri: string, _sourceName: string): void => {};
  syncExplorerWithOpenFiles: () => void = (): void => {};
  refreshActiveWorkspaceView: () => void = (): void => {};
  updateWorkspaceExplorer: () => void = (): void => {};
  refreshTree: () => void = (): void => {};
  buildSessionState: () => EditorSessionState = () => new EditorSessionState();
  applySessionState: (state: EditorSessionState) => void = (_: EditorSessionState): void => {};
  switchTab: (index: number) => void = (_: number): void => {};
  updateWorkspaceTabs: () => void = (): void => {};
  updateWorkspaceLayout: () => void = (): void => {};
  closeNewFilePanel: () => void = (): void => {};
  getPdfMarginVertical: () => number = () => 26;
  getPdfMarginHorizontal: () => number = () => 30;
  getPdfFontSize: () => number = () => 14;
  getPdfLineHeight: () => number = () => 162;
}

export class WorkspaceFileController {
  private readonly host: WorkspaceFileControllerHost;

  constructor(host: WorkspaceFileControllerHost) {
    this.host = host;
  }

  async openFilePicker(): Promise<void> {
    try {
      const uris = await pickDocumentUris(50);
      if (!uris || uris.length === 0) {
        return;
      }
      if (this.host.getRuntimeDeviceType() !== RuntimeDeviceType.TWO_IN_ONE && !this.host.getSkipImportCopyNotice()) {
        this.host.openImportCopyNotice(uris);
        return;
      }
      await this.openPickedFiles(uris);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Open file failed: %{public}s', JSON.stringify(err));
    }
  }

  async continueImportCopyOpen(): Promise<void> {
    const uris = [...this.host.getPendingImportUris()];
    this.host.closeImportCopyNotice();
    this.host.persistWorkspacePreferences();
    await this.openPickedFiles(uris);
  }

  async openPickedFiles(uris: string[]): Promise<void> {
    for (const uri of uris) {
      if (!uri) {
        continue;
      }
      if (this.host.getRuntimeDeviceType() === RuntimeDeviceType.TWO_IN_ONE) {
        const existIdx = findOpenFileIndex(this.host.getOpenFiles(), uri);
        if (existIdx >= 0) {
          this.host.switchTab(existIdx);
          this.host.rememberFile(this.host.getOpenFiles()[existIdx]);
          continue;
        }
        const state = this.host.buildSessionState();
        appendAndActivateOpenFile(state, this.host.applyImportedMetadata(await loadOpenFile(uri)));
        this.host.applySessionState(state);
        this.host.rememberExplorerFile(uri);
        continue;
      }

      const imported = await importExternalFileToWorkspace(
        this.host.getFilesDir(),
        uri,
        this.host.getImportedFileLinks()
      );
      const existIdx = findOpenFileIndex(this.host.getOpenFiles(), imported.file.uri);
      if (existIdx >= 0) {
        this.host.switchTab(existIdx);
        this.host.rememberFile(this.host.getOpenFiles()[existIdx]);
      } else {
        const state = this.host.buildSessionState();
        appendAndActivateOpenFile(state, imported.file);
        this.host.applySessionState(state);
      }
      this.host.rememberImportedFileLink(imported.link.copyUri, imported.link.sourceUri, imported.link.sourceName);
    }
    this.host.syncExplorerWithOpenFiles();
    this.host.refreshActiveWorkspaceView();
    const activeIndex = this.host.getActiveTabIndex();
    const openFiles = this.host.getOpenFiles();
    if (activeIndex >= 0 && activeIndex < openFiles.length) {
      this.host.rememberFile(openFiles[activeIndex]);
    }
  }

  async saveFileAt(index: number): Promise<boolean> {
    const openFiles = this.host.getOpenFiles();
    if (index < 0 || index >= openFiles.length) {
      return false;
    }
    const file = openFiles[index];
    const content = getFileContentForSave(this.host.buildSessionState(), index);
    try {
      if (file.uri) {
        saveDocument(file.uri, content);
        const nextOpenFiles = markOpenFileSaved([...openFiles], index, content);
        if (nextOpenFiles[index].fileOrigin === 'imported-copy') {
          nextOpenFiles[index].originalSyncState = 'stale';
        }
        this.host.setOpenFiles(nextOpenFiles);
        this.host.updateWorkspaceTabs();
        this.host.updateWorkspaceLayout();
        this.host.rememberFile(nextOpenFiles[index]);
        return true;
      }

      const savedUri = await saveDocumentAs(file.name || 'document.md', content);
      if (!savedUri) {
        return false;
      }
      const nextOpenFiles = updateOpenFileAfterSaveAs([...openFiles], index, savedUri, getFileName(savedUri), content);
      this.host.setOpenFiles(nextOpenFiles);
      this.host.updateWorkspaceTabs();
      this.host.rememberFile(nextOpenFiles[index]);
      this.host.rememberExplorerFile(savedUri);
      this.host.refreshTree();
      return true;
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Save failed: %{public}s', JSON.stringify(err));
      return false;
    }
  }

  async saveFileBackToOriginalAt(index: number): Promise<boolean> {
    const openFiles = this.host.getOpenFiles();
    if (index < 0 || index >= openFiles.length) {
      return false;
    }
    const file = openFiles[index];
    const content = getFileContentForSave(this.host.buildSessionState(), index);
    try {
      if (this.host.getRuntimeDeviceType() !== RuntimeDeviceType.TWO_IN_ONE && file.fileOrigin === 'imported-copy') {
        if (!this.saveImportedCopyIfNeeded(index, content)) {
          return false;
        }
        const saveResult = await saveImportedFileBackToOriginal(
          file,
          content,
          async (defaultFileName: string, body: string): Promise<string> => await saveDocumentAs(defaultFileName, body)
        );
        if (saveResult.status === 'saved' && saveResult.targetUri) {
          const nextOpenFiles = [...this.host.getOpenFiles()];
          nextOpenFiles[index].content = content;
          nextOpenFiles[index].isModified = false;
          nextOpenFiles[index].originalSourceUri = saveResult.targetUri;
          nextOpenFiles[index].originalSyncState = 'synced';
          this.host.setOpenFiles(nextOpenFiles);
          this.host.updateWorkspaceTabs();
          this.host.rememberImportedFileLink(file.uri, saveResult.targetUri, file.name);
          this.host.rememberFile(nextOpenFiles[index]);
          return true;
        }
        if (saveResult.status === 'cancelled') {
          return false;
        }
        showSaveBackToOriginalFailedDialog(this.host.getAppLanguage());
        return false;
      }
      return await this.saveFileAt(index);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Save back to original failed: %{public}s', JSON.stringify(err));
      showSaveBackToOriginalFailedDialog(this.host.getAppLanguage());
      return false;
    }
  }

  async saveFileAsAt(index: number): Promise<boolean> {
    const openFiles = this.host.getOpenFiles();
    if (index < 0 || index >= openFiles.length) {
      return false;
    }
    const file = openFiles[index];
    const content = getFileContentForSave(this.host.buildSessionState(), index);
    try {
      if (this.host.getRuntimeDeviceType() !== RuntimeDeviceType.TWO_IN_ONE && file.fileOrigin === 'imported-copy') {
        if (!this.saveImportedCopyIfNeeded(index, content)) {
          return false;
        }
        const savedUri = await saveDocumentAs(file.name || 'document.md', content);
        if (!savedUri) {
          return false;
        }
        const nextOpenFiles = [...this.host.getOpenFiles()];
        nextOpenFiles[index].content = content;
        nextOpenFiles[index].isModified = false;
        nextOpenFiles[index].originalSyncState = 'synced';
        this.host.setOpenFiles(nextOpenFiles);
        this.host.updateWorkspaceTabs();
        this.host.rememberFile(nextOpenFiles[index]);
        return true;
      }

      const savedUri = await saveDocumentAs(file.name || 'document.md', content);
      if (!savedUri) {
        return false;
      }

      const isWorkspaceLinkedFile = this.host.getRuntimeDeviceType() !== RuntimeDeviceType.TWO_IN_ONE &&
        file.fileOrigin === 'linked-file' &&
        !!file.uri &&
        file.uri.startsWith(this.host.getFilesDir() + '/');

      if (isWorkspaceLinkedFile) {
        saveDocument(file.uri, content);
        const nextOpenFiles = markOpenFileSaved([...this.host.getOpenFiles()], index, content);
        if (savedUri.startsWith(this.host.getFilesDir() + '/')) {
          this.host.setOpenFiles(
            updateOpenFileAfterSaveAs(nextOpenFiles, index, savedUri, getFileName(savedUri), content)
          );
          this.host.refreshActiveWorkspaceView();
          this.host.refreshTree();
          this.host.rememberFile(this.host.getOpenFiles()[index]);
        } else {
          this.host.setOpenFiles(nextOpenFiles);
          this.host.refreshActiveWorkspaceView();
          this.host.rememberFile(this.host.getOpenFiles()[index]);
        }
        return true;
      }

      this.host.setOpenFiles(
        updateOpenFileAfterSaveAs([...this.host.getOpenFiles()], index, savedUri, getFileName(savedUri), content)
      );
      this.host.refreshActiveWorkspaceView();
      if (savedUri.startsWith(this.host.getFilesDir() + '/')) {
        this.host.refreshTree();
        this.host.rememberFile(this.host.getOpenFiles()[index]);
      } else {
        this.host.rememberFile(file);
      }
      return true;
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Save As failed: %{public}s', JSON.stringify(err));
      return false;
    }
  }

  async saveCurrentFile(): Promise<void> {
    await this.saveFileAt(this.host.getActiveTabIndex());
  }

  async saveCurrentFileToSecondaryTarget(): Promise<void> {
    await this.saveFileBackToOriginalAt(this.host.getActiveTabIndex());
  }

  async exportCurrentPdf(): Promise<void> {
    const activeIndex = this.host.getActiveTabIndex();
    const openFiles = this.host.getOpenFiles();
    if (activeIndex < 0 || activeIndex >= openFiles.length || !this.host.getIsEditorReady()) {
      return;
    }

    const activeFile = openFiles[activeIndex];
    const request = new PdfExportRequest();
    request.webController = this.host.getEditorController();
    request.context = this.host.getAbilityContext();
    request.runtimeDeviceType = this.host.getRuntimeDeviceType();
    request.documentName = activeFile.name;
    request.markdownContent = this.host.getCurrentContent();
    request.pdfMarginVertical = this.host.getPdfMarginVertical();
    request.pdfMarginHorizontal = this.host.getPdfMarginHorizontal();
    request.pdfFontSize = this.host.getPdfFontSize();
    request.pdfLineHeight = this.host.getPdfLineHeight();
    await exportCurrentPdfWithRouting(request);
  }

  createNewFileFromTemplate(option: NewFileTemplateOption): void {
    try {
      const state = this.host.buildSessionState();
      appendAndActivateOpenFile(
        state,
        this.host.applyImportedMetadata(
          createUntitledDocument(this.host.getNewFileTargetDir() || this.host.getFilesDir(), option.fileName)
        )
      );
      this.host.applySessionState(state);
      this.host.closeNewFilePanel();
      this.host.refreshActiveWorkspaceView();
      this.host.rememberFile(this.host.getOpenFiles()[this.host.getActiveTabIndex()]);
      this.host.refreshTree();
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'New file failed: %{public}s', JSON.stringify(err));
    }
  }

  private saveImportedCopyIfNeeded(index: number, content: string): boolean {
    const openFiles = this.host.getOpenFiles();
    if (index < 0 || index >= openFiles.length) {
      return false;
    }
    const file = openFiles[index];
    if (file.fileOrigin !== 'imported-copy' || !file.uri) {
      return true;
    }
    try {
      saveDocument(file.uri, content);
      const nextOpenFiles = markOpenFileSaved([...openFiles], index, content);
      nextOpenFiles[index].originalSyncState = 'stale';
      this.host.setOpenFiles(nextOpenFiles);
      this.host.updateWorkspaceTabs();
      this.host.updateWorkspaceLayout();
      return true;
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Save imported copy failed: %{public}s', JSON.stringify(err));
      return false;
    }
  }
}
