import { FileAccessHelpSection, FileAccessUiConfig, RuntimeDeviceType } from '../models/device-file-access-models';
import { isMobileSandboxedDevice } from './device-mode-service';

function createHelpSection(title: string, accent: string, lines: string[]): FileAccessHelpSection {
  const section = new FileAccessHelpSection();
  section.title = title;
  section.accent = accent;
  section.lines = [...lines];
  return section;
}

function createMobileMessage(deviceLabel: string): string {
  return `Current device: ${deviceLabel}\n\n` +
    'Files imported from the system are edited as copies inside MarkFlow workspace.\n\n' +
    'Tag meaning:\n' +
    'LINK = a workspace file inside MarkFlow workspace.\n' +
    'COPY = an imported copy that came from an external file.\n\n' +
    'No matter which save action you choose, MarkFlow writes the latest edits into the imported workspace copy first.\n\n' +
    'Save Back to This Copy keeps changes only in the imported workspace copy.\n' +
    'Save Back to Original... first updates the imported copy, then tries to overwrite the original file.\n' +
    'Save As... first updates the imported copy, then exports the current file to a new location.\n' +
    'If HarmonyOS no longer allows direct access to the original external file, MarkFlow may ask you to choose the original location again.\n\n' +
    'This is caused by HarmonyOS file access rules, not by document corruption inside MarkFlow.';
}

function createTwoInOneMessage(): string {
  return 'Current device: 2-in-1\n\n' +
    'Files opened from the system are edited as linked files.\n\n' +
    'Save writes changes back to the original file.\n' +
    'Save As... exports a new copy.\n\n' +
    'MarkFlow uses the system file access model available on 2-in-1 devices.';
}

function createMobileHelpSections(): FileAccessHelpSection[] {
  return [
    createHelpSection('LINK', 'linked', [
      'Workspace File inside MarkFlow Files.',
      'Save writes directly to that workspace file.',
      'Save As... inside MarkFlow Files creates another workspace file.',
      'Save As... outside MarkFlow Files only exports a copy and does not add it to the Linked list.'
    ]),
    createHelpSection('COPY', 'copy', [
      'Imported Copy created from an external file.',
      'Every save action writes the latest edits into the workspace copy first.',
      'Save Back to This Copy only updates the imported copy.',
      'Save Back to Original... updates the copy, then tries to overwrite the original file.',
      'Save As... updates the copy, then exports the current content to a new location.'
    ]),
    createHelpSection('Tag Status', 'status', [
      'COPY with an orange dot means the workspace copy is newer than the original external file.',
      'COPY without the orange dot means your latest successful Save As... or Save Back to Original... already counted as updated.',
      'A white dot means the current tab has unsaved changes.',
      'LINK is a workspace file marker, not an external file marker.'
    ]),
    createHelpSection('Save Flow', 'flow', [
      'On phone and tablet, Save Back to Original... and Save As... are explicit actions.',
      'If HarmonyOS no longer grants access to the original external file, MarkFlow may ask you to choose the location again.',
      'That behavior comes from HarmonyOS file access rules, not from data corruption inside MarkFlow.'
    ])
  ];
}

function createTwoInOneHelpSections(): FileAccessHelpSection[] {
  return [
    createHelpSection('Linked Files', 'linked', [
      'Files opened from the system are edited as linked files.',
      'Save writes back to the original file.',
      'Save As... exports a new copy to another location.'
    ]),
    createHelpSection('Platform Model', 'flow', [
      'MarkFlow uses the system file access model available on 2-in-1 devices.',
      'This is why 2-in-1 behaves differently from phone and tablet.'
    ])
  ];
}

export function getFileAccessUiConfig(deviceType: RuntimeDeviceType): FileAccessUiConfig {
  const config = new FileAccessUiConfig();
  if (isMobileSandboxedDevice(deviceType)) {
    config.deviceLabel = deviceType === RuntimeDeviceType.TABLET ? 'tablet' : 'phone';
    config.fileMenuOpenLabel = 'Import File...';
    config.fileMenuSaveLabel = 'Save Back to This Copy';
    config.fileMenuSecondarySaveLabel = 'Save Back to Original...';
    config.fileMenuSecondarySaveShortcut = 'Ctrl+Alt+S';
    config.fileMenuSaveAsLabel = 'Save As...';
    config.helpMessage = createMobileMessage(config.deviceLabel);
    config.helpSections = createMobileHelpSections();
    config.firstLaunchMessage = createMobileMessage(config.deviceLabel) +
      '\n\nUse Help -> How File Saving Works later if you need to read this again.';
    return config;
  }

  config.deviceLabel = '2-in-1';
  config.fileMenuOpenLabel = 'Open File...';
  config.fileMenuSaveLabel = 'Save';
  config.fileMenuSaveAsLabel = 'Save As...';
  config.helpMessage = createTwoInOneMessage();
  config.helpSections = createTwoInOneHelpSections();
  config.firstLaunchMessage = createTwoInOneMessage() +
    '\n\nUse Help -> How File Saving Works later if you need to read this again.';
  return config;
}
