export const APP_LANGUAGE_EN = 'en';
export const APP_LANGUAGE_ZH = 'zh';

export class AppLanguageOption {
  value: string = APP_LANGUAGE_EN;
  label: string = '';
}

function isZh(appLanguage: string): boolean {
  return appLanguage === APP_LANGUAGE_ZH;
}

export function normalizeAppLanguage(appLanguage: string): string {
  return isZh(appLanguage) ? APP_LANGUAGE_ZH : APP_LANGUAGE_EN;
}

export function createAppLanguageOption(value: string, label: string): AppLanguageOption {
  const option = new AppLanguageOption();
  option.value = value;
  option.label = label;
  return option;
}

export function getAppLanguageOptions(): AppLanguageOption[] {
  return [
    createAppLanguageOption(APP_LANGUAGE_ZH, '简体中文'),
    createAppLanguageOption(APP_LANGUAGE_EN, 'English')
  ];
}

export function t(appLanguage: string, key: string): string {
  const zh = isZh(normalizeAppLanguage(appLanguage));
  switch (key) {
    case 'menu_file':
      return zh ? '文件' : 'File';
    case 'menu_edit':
      return zh ? '编辑' : 'Edit';
    case 'menu_view':
      return zh ? '视图' : 'View';
    case 'menu_help':
      return zh ? '帮助' : 'Help';
    case 'file_new':
      return zh ? '新建文件' : 'New File';
    case 'file_export_pdf':
      return zh ? '导出 PDF / 打印...' : 'Export PDF / Print...';
    case 'edit_undo':
      return zh ? '撤销' : 'Undo';
    case 'edit_redo':
      return zh ? '重做' : 'Redo';
    case 'edit_cut':
      return zh ? '剪切' : 'Cut';
    case 'edit_copy':
      return zh ? '复制' : 'Copy';
    case 'edit_paste':
      return zh ? '粘贴' : 'Paste';
    case 'edit_select_all':
      return zh ? '全选' : 'Select All';
    case 'edit_find_replace':
      return zh ? '查找 / 替换' : 'Find / Replace';
    case 'view_toggle_explorer':
      return zh ? '切换资源管理器' : 'Toggle Explorer';
    case 'view_toggle_preview':
      return zh ? '切换预览' : 'Toggle Preview';
    case 'view_toggle_theme':
      return zh ? '切换主题' : 'Toggle Theme';
    case 'help_file_saving':
      return zh ? '文件保存说明' : 'How File Saving Works';
    case 'help_about':
      return zh ? '关于 MarkFlow' : 'About MarkFlow';
    case 'settings_title':
      return zh ? '设置' : 'Settings';
    case 'settings_appearance':
      return zh ? '外观' : 'Appearance';
    case 'settings_theme':
      return zh ? '主题' : 'Theme';
    case 'settings_language':
      return zh ? '语言' : 'Language';
    case 'settings_light':
      return zh ? '浅色' : 'Light';
    case 'settings_dark':
      return zh ? '深色' : 'Dark';
    case 'settings_workspace_zoom':
      return zh ? '工作区缩放' : 'Workspace Zoom';
    case 'settings_editor':
      return zh ? '编辑器' : 'Editor';
    case 'settings_font_size':
      return zh ? '字号' : 'Font Size';
    case 'settings_line_height':
      return zh ? '行高' : 'Line Height';
    case 'settings_reset_editor_typography':
      return zh ? '重置编辑器排版' : 'Reset Editor Typography';
    case 'settings_export_pdf':
      return zh ? '导出 PDF' : 'Export PDF';
    case 'settings_preset':
      return zh ? '预设' : 'Preset';
    case 'settings_page_margin_vertical':
      return zh ? '页边距(纵向)' : 'Page Margin V';
    case 'settings_page_margin_horizontal':
      return zh ? '页边距(水平)' : 'Page Margin H';
    case 'settings_reset_pdf_export':
      return zh ? '重置 PDF 导出' : 'Reset PDF Export';
    case 'search_title':
      return zh ? '搜索' : 'Search';
    case 'search_find':
      return zh ? '查找' : 'Find';
    case 'search_replace':
      return zh ? '替换' : 'Replace';
    case 'search_replace_button':
      return zh ? '替换' : 'Replace';
    case 'search_all':
      return zh ? '全部' : 'All';
    case 'search_no_results':
      return zh ? '无结果' : 'No results';
    case 'context_new_file':
      return zh ? '新建文件' : 'New File';
    case 'context_new_folder':
      return zh ? '新建文件夹' : 'New Folder';
    case 'context_copy':
      return zh ? '复制' : 'Copy';
    case 'context_paste':
      return zh ? '粘贴' : 'Paste';
    case 'context_delete':
      return zh ? '删除' : 'Delete';
    case 'notice_dont_show_again':
      return zh ? '不再显示' : "Don't show this again";
    case 'notice_continue':
      return zh ? '继续' : 'Continue';
    case 'notice_cancel':
      return zh ? '取消' : 'Cancel';
    case 'imported_copy_title':
      return zh ? '导入副本' : 'Imported Copy';
    case 'loading_workspace':
      return zh ? '正在加载工作区...' : 'Loading workspace...';
    case 'preparing_file':
      return zh ? '正在准备文件' : 'Preparing file';
    case 'status_default':
      return zh ? 'MarkFlow' : 'MarkFlow';
    case 'status_zoom':
      return zh ? '缩放' : 'Zoom';
    case 'status_switch_to_dark':
      return zh ? '深色' : 'Dark';
    case 'status_switch_to_light':
      return zh ? '浅色' : 'Light';
    case 'new_file_title':
      return zh ? '新建文件' : 'New File';
    case 'dialog_save_changes_title':
      return zh ? '保存更改？' : 'Save Changes?';
    case 'dialog_save':
      return zh ? '保存' : 'Save';
    case 'dialog_dont_save':
      return zh ? '不保存' : "Don't Save";
    case 'dialog_ok':
      return 'OK';
    case 'dialog_confirm_delete_title':
      return zh ? '确认删除' : 'Confirm Delete';
    case 'dialog_delete':
      return zh ? '删除' : 'Delete';
    case 'dialog_about_message':
      return zh ? 'HarmonyOS Markdown 编辑器\n版本 1.0.0' : 'A Markdown editor for HarmonyOS\nVersion 1.0.0';
    case 'dialog_save_back_title':
      return zh ? '保存回原文件' : 'Save Back to Original';
    case 'help_panel_subtitle':
      return zh ? 'MarkFlow 会根据文件来源和设备类型使用不同的保存规则。' :
        'MarkFlow uses different file-saving rules depending on file origin and device type.';
    case 'private_workspace_name':
      return zh ? 'MarkFlow 文件' : 'MarkFlow Files';
    case 'workspace_default_name':
      return zh ? '工作区' : 'Workspace';
    case 'status_imported_copy_stale':
      return zh ? '导入副本 · 原文件未更新' : 'Imported Copy · Original Not Updated';
    case 'status_imported_copy_synced':
      return zh ? '导入副本 · 原文件已同步' : 'Imported Copy · Original Up to Date';
    case 'status_workspace_file':
      return zh ? '工作区文件' : 'Workspace File';
    case 'save_plain':
      return zh ? '保存' : 'Save';
    default:
      return key;
  }
}

export function formatUnsavedTabMessage(appLanguage: string, fileName: string): string {
  return isZh(normalizeAppLanguage(appLanguage)) ?
    `是否在关闭前保存 "${fileName}" 的更改？` :
    `Do you want to save the changes to "${fileName}" before closing?`;
}

export function formatDeleteNodeMessage(
  appLanguage: string,
  nodeName: string,
  isDir: boolean,
  detailMessage: string = ''
): string {
  const zh = isZh(normalizeAppLanguage(appLanguage));
  const base = zh ?
    `删除 "${nodeName}"？${isDir ? ' 文件夹中的所有内容也会被删除。' : ''}` :
    `Delete "${nodeName}"?${isDir ? ' Everything inside this folder will also be deleted.' : ''}`;
  return detailMessage ? `${base}\n\n${detailMessage}` : base;
}

export function getImportCopyNoticeMessage(appLanguage: string): string {
  return isZh(normalizeAppLanguage(appLanguage)) ?
    '该文件会先导入到 MarkFlow 工作区中。\n\n' +
      '编辑内容会保存到导入副本，而不是原始文件。\n' +
      '如果要覆盖源文件，请使用“保存回原文件...”。' :
    'This file will be imported into MarkFlow workspace.\n\n' +
      'Edits are saved to the imported copy, not the original file.\n' +
      'Use "Save Back to Original..." if you want to overwrite the source file.';
}

export function getSaveBackToOriginalFailedMessage(appLanguage: string): string {
  return isZh(normalizeAppLanguage(appLanguage)) ?
    'MarkFlow 无法写回原始外部文件。\n\n' +
      'HarmonyOS 可能已经撤销了对该文件的先前访问权限。\n\n' +
      '请再次尝试“保存回原文件...”，并在提示时重新选择原始位置；或者使用“另存为...”导出一个新文件。' :
    'MarkFlow could not write back to the original external file.\n\n' +
      'HarmonyOS may have cleared the previous access to that file.\n\n' +
      'Try "Save Back to Original..." again and choose the original location when prompted, or use "Save As..." to export a new file.';
}

export function getPdfPresetLabel(appLanguage: string, presetId: string, fallback: string): string {
  const zh = isZh(normalizeAppLanguage(appLanguage));
  switch (presetId) {
    case 'default':
      return zh ? '默认' : 'Default';
    case 'compact':
      return zh ? '紧凑' : 'Compact';
    case 'reading':
      return zh ? '阅读' : 'Reading';
    case 'paper':
      return zh ? '论文' : 'Paper';
    default:
      return fallback;
  }
}

export function getWorkspaceLocaleJson(appLanguage: string): string {
  const zh = isZh(normalizeAppLanguage(appLanguage));
  return JSON.stringify({
    explorerDefaultTitle: zh ? '资源管理器' : 'EXPLORER',
    explorerLinkedTitle: zh ? '关联文件' : 'Linked',
    explorerImportedTitle: zh ? '导入文件' : 'Imported',
    explorerNoLinkedFiles: zh ? '没有关联文件' : 'No linked files',
    explorerNoImportedFiles: zh ? '没有导入文件' : 'No imported files',
    explorerShowLabel: zh ? '显示资源管理器' : 'Show explorer',
    explorerHideLabel: zh ? '隐藏资源管理器' : 'Hide explorer',
    previewToggleLabel: zh ? '切换预览' : 'Toggle preview',
    emptyWorkspaceTitle: zh ? '未打开文件' : 'No file open',
    emptyWorkspaceSubtitle: zh ? '打开文件或新建一个文件' : 'Open a file or create a new one',
    tabCloseLabel: zh ? '关闭标签页' : 'Close tab',
    tabOriginalNotUpdatedLabel: zh ? '原文件未更新' : 'Original not updated'
  });
}
