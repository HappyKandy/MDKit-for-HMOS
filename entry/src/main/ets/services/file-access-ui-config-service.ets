import { FileAccessHelpSection, FileAccessUiConfig, RuntimeDeviceType } from '../models/device-file-access-models';
import { t } from './localization-service';
import { isMobileSandboxedDevice } from './device-mode-service';

function createHelpSection(title: string, accent: string, lines: string[]): FileAccessHelpSection {
  const section = new FileAccessHelpSection();
  section.title = title;
  section.accent = accent;
  section.lines = [...lines];
  return section;
}

function createMobileMessage(deviceLabel: string, appLanguage: string): string {
  if (appLanguage === 'zh') {
    return `当前设备：${deviceLabel}\n\n` +
      '从系统导入的文件会以副本形式在 MarkFlow 工作区内编辑。\n\n' +
      '标签含义：\n' +
      'LINK = MarkFlow 工作区内的工作区文件。\n' +
      'COPY = 从外部文件导入的副本。\n\n' +
      '无论使用哪种保存操作，MarkFlow 都会先把最新编辑写入导入到工作区的副本。\n\n' +
      '保存到此副本：只保留在导入副本中。\n' +
      '保存回原文件...：先更新副本，再尝试覆盖原始文件。\n' +
      '另存为...：先更新副本，再导出当前文件到新位置。\n' +
      '如果 HarmonyOS 不再允许直接访问原始外部文件，MarkFlow 可能会要求你重新选择原位置。\n\n' +
      '这是 HarmonyOS 文件访问规则导致的，不是 MarkFlow 文档损坏。';
  }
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

function createTwoInOneMessage(appLanguage: string): string {
  if (appLanguage === 'zh') {
    return '当前设备：二合一\n\n' +
      '从系统打开的文件会以关联文件方式编辑。\n\n' +
      '保存 会直接写回原始文件。\n' +
      '另存为... 会导出一个新副本。\n\n' +
      'MarkFlow 在二合一设备上使用系统提供的文件访问模型。';
  }
  return 'Current device: 2-in-1\n\n' +
    'Files opened from the system are edited as linked files.\n\n' +
    'Save writes changes back to the original file.\n' +
    'Save As... exports a new copy.\n\n' +
    'MarkFlow uses the system file access model available on 2-in-1 devices.';
}

function createMobileHelpSections(appLanguage: string): FileAccessHelpSection[] {
  if (appLanguage === 'zh') {
    return [
      createHelpSection('LINK', 'linked', [
        'MarkFlow 文件目录中的工作区文件。',
        '保存 会直接写入该工作区文件。',
        '在 MarkFlow 文件目录内另存为 会创建另一个工作区文件。',
        '在 MarkFlow 文件目录外另存为 只会导出副本，不会加入关联列表。'
      ]),
      createHelpSection('COPY', 'copy', [
        '从外部文件创建的导入副本。',
        '每一种保存操作都会先把最新编辑写入工作区副本。',
        '保存到此副本 只更新导入副本。',
        '保存回原文件... 会先更新副本，再尝试覆盖原文件。',
        '另存为... 会先更新副本，再导出当前内容到新位置。'
      ]),
      createHelpSection('状态标记', 'status', [
        '带橙色圆点的 COPY 表示工作区副本比原始外部文件更新。',
        '不带橙色圆点的 COPY 表示最近一次成功的另存为 或 保存回原文件... 已经同步完成。',
        '白色圆点表示当前标签页仍有未保存更改。',
        'LINK 表示这是工作区文件，不表示外部文件。'
      ]),
      createHelpSection('保存流程', 'flow', [
        '在手机和平板上，保存回原文件... 和 另存为... 都是显式操作。',
        '如果 HarmonyOS 不再授予原始外部文件访问权限，MarkFlow 可能要求重新选择位置。',
        '这是 HarmonyOS 文件访问规则导致的，不是数据损坏。'
      ])
    ];
  }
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

function createTwoInOneHelpSections(appLanguage: string): FileAccessHelpSection[] {
  if (appLanguage === 'zh') {
    return [
      createHelpSection('关联文件', 'linked', [
        '从系统打开的文件会以关联文件方式编辑。',
        '保存 会写回原始文件。',
        '另存为... 会导出一个新副本到其他位置。'
      ]),
      createHelpSection('平台模型', 'flow', [
        'MarkFlow 在二合一设备上使用系统提供的文件访问模型。',
        '这也是二合一与手机、平板行为不同的原因。'
      ])
    ];
  }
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

export function getFileAccessUiConfig(deviceType: RuntimeDeviceType, appLanguage: string): FileAccessUiConfig {
  const config = new FileAccessUiConfig();
  config.helpTitle = t(appLanguage, 'help_file_saving');
  config.firstLaunchTitle = appLanguage === 'zh' ? 'MarkFlow 文件保存方式' : 'How MarkFlow Saves Files';

  if (isMobileSandboxedDevice(deviceType)) {
    config.deviceLabel = deviceType === RuntimeDeviceType.TABLET ?
      (appLanguage === 'zh' ? '平板' : 'tablet') :
      (appLanguage === 'zh' ? '手机' : 'phone');
    config.fileMenuOpenLabel = appLanguage === 'zh' ? '导入文件...' : 'Import File...';
    config.fileMenuSaveLabel = appLanguage === 'zh' ? '保存到此副本' : 'Save Back to This Copy';
    config.fileMenuSecondarySaveLabel = appLanguage === 'zh' ? '保存回原文件...' : 'Save Back to Original...';
    config.fileMenuSecondarySaveShortcut = 'Ctrl+Alt+S';
    config.fileMenuSaveAsLabel = appLanguage === 'zh' ? '另存为...' : 'Save As...';
    config.helpMessage = createMobileMessage(config.deviceLabel, appLanguage);
    config.helpSections = createMobileHelpSections(appLanguage);
    config.firstLaunchMessage = config.helpMessage +
      (appLanguage === 'zh' ? '\n\n后续可以通过“帮助 -> 文件保存说明”再次查看。' :
        '\n\nUse Help -> How File Saving Works later if you need to read this again.');
    return config;
  }

  config.deviceLabel = appLanguage === 'zh' ? '二合一' : '2-in-1';
  config.fileMenuOpenLabel = appLanguage === 'zh' ? '打开文件...' : 'Open File...';
  config.fileMenuSaveLabel = t(appLanguage, 'save_plain');
  config.fileMenuSaveAsLabel = appLanguage === 'zh' ? '另存为...' : 'Save As...';
  config.helpMessage = createTwoInOneMessage(appLanguage);
  config.helpSections = createTwoInOneHelpSections(appLanguage);
  config.firstLaunchMessage = config.helpMessage +
    (appLanguage === 'zh' ? '\n\n后续可以通过“帮助 -> 文件保存说明”再次查看。' :
      '\n\nUse Help -> How File Saving Works later if you need to read this again.');
  return config;
}
