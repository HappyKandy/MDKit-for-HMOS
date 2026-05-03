import { NewFileTemplateOption } from '../models/new-file-models';
import { ColorScheme } from '../models/ui-models';
import { t } from '../services/localization-service';

@Component
export struct NewFilePanel {
  colors: ColorScheme = new ColorScheme();
  @Prop appLanguage: string = 'en';
  @Prop title: string = 'New File';
  @Prop options: NewFileTemplateOption[] = [];
  onSelect: (option: NewFileTemplateOption) => void = () => {};
  onClose: () => void = () => {};

  build() {
    Column() {
      Row() {
        Text(this.title || t(this.appLanguage, 'new_file_title'))
          .fontSize(18)
          .fontColor(this.colors.foreground)
          .fontWeight(FontWeight.Medium)
        Blank()
        Text('X')
          .fontSize(14)
          .fontColor(this.colors.foreground)
          .width(32)
          .height(32)
          .textAlign(TextAlign.Center)
          .borderRadius(4)
          .backgroundColor(this.colors.hover)
          .onClick(this.onClose)
      }
      .width('100%')
      .height(40)
      .alignItems(VerticalAlign.Center)

      Divider().color(this.colors.divider).margin({ top: 8, bottom: 12 })

      Scroll() {
        Column() {
          ForEach(this.options, (option: NewFileTemplateOption) => {
            Row() {
              Column() {
                Text(option.label)
                  .fontSize(14)
                  .fontColor(this.colors.foreground)
                  .width('100%')
                Text(`${option.fileName}  ${option.description}`)
                  .fontSize(12)
                  .fontColor(this.colors.secondary)
                  .width('100%')
                  .margin({ top: 2 })
              }
              .alignItems(HorizontalAlign.Start)
              Blank()
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 10, bottom: 10 })
            .borderRadius(6)
            .backgroundColor(this.colors.hover)
            .margin({ bottom: 8 })
            .onClick(() => { this.onSelect(option); })
          }, (option: NewFileTemplateOption) => option.id)
        }
      }
      .width('100%')
      .height(420)
      .scrollBar(BarState.Auto)
    }
    .width(420)
    .padding(18)
    .backgroundColor(this.colors.menuBg)
    .borderRadius(6)
    .borderWidth(1)
    .borderColor(this.colors.menuBorder)
  }
}
