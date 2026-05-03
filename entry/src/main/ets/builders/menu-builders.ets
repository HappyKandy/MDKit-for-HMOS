import { ColorScheme } from '../models/ui-models';
import { t } from '../services/localization-service';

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
  appLanguage: string,
  hoveredItem: string,
  onHoverChange: (value: string) => void,
  openFileLabel: string,
  saveLabel: string,
  secondarySaveLabel: string,
  secondarySaveShortcut: string,
  saveAsLabel: string,
  onNewFile: () => void,
  onOpenFile: () => void,
  onSave: () => void,
  onSecondarySave: () => void,
  onSaveAs: () => void,
  onExportPdf: () => void
) {
  Column() {
    MenuItemBuilder(t(appLanguage, 'file_new'), 'Ctrl+N', 'file_new', hoveredItem, colors, onHoverChange, onNewFile)
    MenuItemBuilder(openFileLabel, 'Ctrl+O', 'file_open', hoveredItem, colors, onHoverChange, onOpenFile)

    Divider().color(colors.divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

    MenuItemBuilder(saveLabel, 'Ctrl+S', 'file_save', hoveredItem, colors, onHoverChange, onSave)
    if (secondarySaveLabel !== '') {
      MenuItemBuilder(
        secondarySaveLabel,
        secondarySaveShortcut,
        'file_save_secondary',
        hoveredItem,
        colors,
        onHoverChange,
        onSecondarySave
      )
    }
    MenuItemBuilder(saveAsLabel, 'Ctrl+Shift+S', 'file_saveas', hoveredItem, colors, onHoverChange, onSaveAs)

    Divider().color(colors.divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

    MenuTextItemBuilder(t(appLanguage, 'file_export_pdf'), 'file_export_pdf', hoveredItem, colors, onHoverChange, onExportPdf)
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
  appLanguage: string,
  hoveredItem: string,
  onHoverChange: (value: string) => void,
  onUndo: () => void,
  onRedo: () => void,
  onCut: () => void,
  onCopy: () => void,
  onPaste: () => void,
  onSelectAll: () => void,
  onFindReplace: () => void
) {
  Column() {
    MenuItemBuilder(t(appLanguage, 'edit_undo'), 'Ctrl+Z', 'edit_undo', hoveredItem, colors, onHoverChange, onUndo)
    MenuItemBuilder(t(appLanguage, 'edit_redo'), 'Ctrl+Y', 'edit_redo', hoveredItem, colors, onHoverChange, onRedo)

    Divider().color(colors.divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

    MenuItemBuilder(t(appLanguage, 'edit_cut'), 'Ctrl+X', 'edit_cut', hoveredItem, colors, onHoverChange, onCut)
    MenuItemBuilder(t(appLanguage, 'edit_copy'), 'Ctrl+C', 'edit_copy', hoveredItem, colors, onHoverChange, onCopy)
    MenuItemBuilder(t(appLanguage, 'edit_paste'), 'Ctrl+V', 'edit_paste', hoveredItem, colors, onHoverChange, onPaste)

    Divider().color(colors.divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

    MenuItemBuilder(t(appLanguage, 'edit_select_all'), 'Ctrl+A', 'edit_selall', hoveredItem, colors, onHoverChange, onSelectAll)

    Divider().color(colors.divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

    MenuItemBuilder(t(appLanguage, 'edit_find_replace'), 'Ctrl+F', 'edit_find', hoveredItem, colors, onHoverChange, onFindReplace)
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
  appLanguage: string,
  hoveredItem: string,
  onHoverChange: (value: string) => void,
  onToggleExplorer: () => void,
  onTogglePreview: () => void,
  onToggleTheme: () => void
) {
  Column() {
    MenuItemBuilder(t(appLanguage, 'view_toggle_explorer'), 'Ctrl+B', 'view_explorer', hoveredItem, colors, onHoverChange, onToggleExplorer)
    MenuItemBuilder(t(appLanguage, 'view_toggle_preview'), 'Ctrl+Shift+V', 'view_preview', hoveredItem, colors, onHoverChange, onTogglePreview)

    Divider().color(colors.divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

    MenuTextItemBuilder(t(appLanguage, 'view_toggle_theme'), 'view_theme', hoveredItem, colors, onHoverChange, onToggleTheme)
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
  appLanguage: string,
  hoveredItem: string,
  onHoverChange: (value: string) => void,
  onHowFileSavingWorks: () => void,
  onAbout: () => void
) {
  Column() {
    MenuTextItemBuilder(t(appLanguage, 'help_file_saving'), 'help_file_modes', hoveredItem, colors, onHoverChange, onHowFileSavingWorks)

    Divider().color(colors.divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })

    MenuTextItemBuilder(t(appLanguage, 'help_about'), 'help_about', hoveredItem, colors, onHoverChange, onAbout)
  }
  .width(240)
  .padding({ top: 4, bottom: 4 })
  .backgroundColor(colors.menuBg)
  .borderRadius(5)
  .borderWidth(1)
  .borderColor(colors.menuBorder)
}
