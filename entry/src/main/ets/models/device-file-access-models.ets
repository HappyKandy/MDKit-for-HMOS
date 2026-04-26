export enum RuntimeDeviceType {
  PHONE = 'phone',
  TABLET = 'tablet',
  TWO_IN_ONE = '2in1'
}

export class FileAccessHelpSection {
  title: string = '';
  accent: string = 'neutral';
  lines: string[] = [];
}

export class FileAccessUiConfig {
  deviceLabel: string = 'phone';
  fileMenuOpenLabel: string = 'Open File...';
  fileMenuSaveLabel: string = 'Save';
  fileMenuSecondarySaveLabel: string = '';
  fileMenuSecondarySaveShortcut: string = '';
  fileMenuSaveAsLabel: string = 'Save As...';
  helpTitle: string = 'How File Saving Works';
  helpMessage: string = '';
  helpSections: FileAccessHelpSection[] = [];
  firstLaunchTitle: string = 'How MarkFlow Saves Files';
  firstLaunchMessage: string = '';
}
