import { ColorScheme } from '../models/ui-models';

@Builder
function MenuItemBuilder(
  label: string,
  shortcut: string,
  itemKey: string,
  hoveredItem: string,
  colors: ColorScheme,
  onHoverChange: (value: string) => void,
  onClick: () => void
) {
  Row() {
    Text(label)
      .fontSize(13)
      .fontColor(colors.foreground)
    Blank()
    Text(shortcut)
      .fontSize(12)
      .fontColor(colors.secondary)
  }
  .width('100%')
  .height(28)
  .padding({ left: 20, right: 16 })
  .alignItems(VerticalAlign.Center)
  .borderRadius(3)
  .backgroundColor(hoveredItem === itemKey ? colors.hover : Color.Transparent)
  .onClick(onClick)
  .onHover((isHover: boolean) => { onHoverChange(isHover ? itemKey : ''); })
}

@Builder
function MenuTextItemBuilder(
  label: string,
  itemKey: string,
  hoveredItem: string,
  colors: ColorScheme,
  onHoverChange: (value: string) => void,
  onClick: () => void
) {
  Row() {
    Text(label)
      .fontSize(13)
      .fontColor(colors.foreground)
    Blank()
  }
  .width('100%')
  .height(28)
  .padding({ left: 20, right: 16 })
  .alignItems(VerticalAlign.Center)
  .borderRadius(3)
  .backgroundColor(hoveredItem === itemKey ? colors.hover : Color.Transparent)
  .onClick(onClick)
  .onHover((isHover: boolean) => { onHoverChange(isHover ? itemKey : ''); })
}

@Builder
export function FileMenuBuilder(
  colors: ColorScheme,
  hoveredItem: string,
  onHoverChange: (value: string) => void,
  onNewFile: () => void,
  onOpenFile: () => void,
  onOpenFolder: () => void,
  onSave: () => void,
  onSaveAs: () => void,
  onExportPdf: () => void
) {
  Column() {
    MenuItemBuilder('New File', 'Ctrl+N', 'file_new', hoveredItem, colors, onHoverChange, onNewFile)
    MenuItemBuilder('Open File...', 'Ctrl+O', 'file_open', hoveredItem, colors, onHoverChange, onOpenFile)
    MenuItemBuilder('Open Folder...', 'Ctrl+K', 'file_folder', hoveredItem, colors, onHoverChange, onOpenFolder)

    Divider().color(colors.divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

    MenuItemBuilder('Save', 'Ctrl+S', 'file_save', hoveredItem, colors, onHoverChange, onSave)
    MenuItemBuilder('Save As...', 'Ctrl+Shift+S', 'file_saveas', hoveredItem, colors, onHoverChange, onSaveAs)

    Divider().color(colors.divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

    MenuTextItemBuilder('Export PDF...', 'file_export_pdf', hoveredItem, colors, onHoverChange, onExportPdf)
  }
  .width(240)
  .padding({ top: 4, bottom: 4 })
  .backgroundColor(colors.menuBg)
  .borderRadius(5)
  .borderWidth(1)
  .borderColor(colors.menuBorder)
}

@Builder
export function EditMenuBuilder(
  colors: ColorScheme,
  hoveredItem: string,
  onHoverChange: (value: string) => void,
  onUndo: () => void,
  onRedo: () => void,
  onCut: () => void,
  onCopy: () => void,
  onPaste: () => void,
  onSelectAll: () => void
) {
  Column() {
    MenuItemBuilder('Undo', 'Ctrl+Z', 'edit_undo', hoveredItem, colors, onHoverChange, onUndo)
    MenuItemBuilder('Redo', 'Ctrl+Y', 'edit_redo', hoveredItem, colors, onHoverChange, onRedo)

    Divider().color(colors.divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

    MenuItemBuilder('Cut', 'Ctrl+X', 'edit_cut', hoveredItem, colors, onHoverChange, onCut)
    MenuItemBuilder('Copy', 'Ctrl+C', 'edit_copy', hoveredItem, colors, onHoverChange, onCopy)
    MenuItemBuilder('Paste', 'Ctrl+V', 'edit_paste', hoveredItem, colors, onHoverChange, onPaste)

    Divider().color(colors.divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

    MenuItemBuilder('Select All', 'Ctrl+A', 'edit_selall', hoveredItem, colors, onHoverChange, onSelectAll)
  }
  .width(240)
  .padding({ top: 4, bottom: 4 })
  .backgroundColor(colors.menuBg)
  .borderRadius(5)
  .borderWidth(1)
  .borderColor(colors.menuBorder)
}

@Builder
export function ViewMenuBuilder(
  colors: ColorScheme,
  hoveredItem: string,
  onHoverChange: (value: string) => void,
  onToggleExplorer: () => void,
  onTogglePreview: () => void,
  onToggleTheme: () => void
) {
  Column() {
    MenuItemBuilder('Toggle Explorer', 'Ctrl+B', 'view_explorer', hoveredItem, colors, onHoverChange, onToggleExplorer)
    MenuItemBuilder('Toggle Preview', 'Ctrl+Shift+V', 'view_preview', hoveredItem, colors, onHoverChange, onTogglePreview)

    Divider().color(colors.divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

    MenuTextItemBuilder('Toggle Theme', 'view_theme', hoveredItem, colors, onHoverChange, onToggleTheme)
  }
  .width(240)
  .padding({ top: 4, bottom: 4 })
  .backgroundColor(colors.menuBg)
  .borderRadius(5)
  .borderWidth(1)
  .borderColor(colors.menuBorder)
}

@Builder
export function HelpMenuBuilder(
  colors: ColorScheme,
  hoveredItem: string,
  onHoverChange: (value: string) => void,
  onAbout: () => void
) {
  Column() {
    MenuTextItemBuilder('About MDKit', 'help_about', hoveredItem, colors, onHoverChange, onAbout)
  }
  .width(240)
  .padding({ top: 4, bottom: 4 })
  .backgroundColor(colors.menuBg)
  .borderRadius(5)
  .borderWidth(1)
  .borderColor(colors.menuBorder)
}
