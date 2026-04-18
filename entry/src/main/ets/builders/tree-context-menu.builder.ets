import { ColorScheme, MenuShadow } from '../models/ui-models';

@Builder
function TreeMenuItemBuilder(
  label: string,
  itemKey: string,
  hoveredItem: string,
  colors: ColorScheme,
  accentColor: string,
  onHoverChange: (value: string) => void,
  onClick: () => void
) {
  Row() {
    Text(label)
      .fontSize(13)
      .fontColor(accentColor)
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
export function TreeContextMenuBuilder(
  colors: ColorScheme,
  shadow: MenuShadow,
  hoveredItem: string,
  onHoverChange: (value: string) => void,
  showCreateItems: boolean,
  showPasteItem: boolean,
  onNewFile: () => void,
  onNewFolder: () => void,
  onCopy: () => void,
  onPaste: () => void,
  onDelete: () => void
) {
  Column() {
    if (showCreateItems) {
      TreeMenuItemBuilder('New File', 'ctx_newfile', hoveredItem, colors, colors.foreground, onHoverChange, onNewFile)
      TreeMenuItemBuilder('New Folder', 'ctx_newfolder', hoveredItem, colors, colors.foreground, onHoverChange, onNewFolder)
      Divider().color(colors.divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })
    }

    TreeMenuItemBuilder('Copy', 'ctx_copy', hoveredItem, colors, colors.foreground, onHoverChange, onCopy)

    if (showPasteItem) {
      TreeMenuItemBuilder('Paste', 'ctx_paste', hoveredItem, colors, colors.foreground, onHoverChange, onPaste)
    }

    Divider().color(colors.divider).margin({ top: 4, bottom: 4, left: 8, right: 8 })
    TreeMenuItemBuilder('Delete', 'ctx_delete', hoveredItem, colors, '#F44747', onHoverChange, onDelete)
  }
  .width(200)
  .padding({ top: 4, bottom: 4 })
  .backgroundColor(colors.menuBg)
  .borderRadius(5)
  .borderWidth(1)
  .borderColor(colors.menuBorder)
  .shadow(shadow)
}
