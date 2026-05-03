import { ColorScheme } from '../models/ui-models';
import { t } from '../services/localization-service';

@Component
export struct FileModeNoticePanel {
  colors: ColorScheme = new ColorScheme();
  @Prop appLanguage: string = 'en';
  @Prop title: string = '';
  @Prop message: string = '';
  @Prop skipChecked: boolean = false;
  @Prop primaryLabel: string = 'Continue';
  @Prop secondaryLabel: string = '';
  onToggleSkip: () => void = () => {};
  onContinue: () => void = () => {};
  onCancel: () => void = () => {};

  build() {
    Column() {
      Text(this.title)
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.colors.foreground)
        .width('100%')
        .margin({ bottom: 12 })

      Text(this.message)
        .fontSize(13)
        .lineHeight(20)
        .fontColor(this.colors.foreground)
        .width('100%')

      Divider().color(this.colors.divider).margin({ top: 16, bottom: 12 })

      Row() {
        Row() {
          Text(this.skipChecked ? '[x]' : '[ ]')
            .fontSize(13)
            .fontColor(this.colors.foreground)
          Text(t(this.appLanguage, 'notice_dont_show_again'))
            .fontSize(13)
            .fontColor(this.colors.foreground)
            .margin({ left: 8 })
        }
        .padding({ left: 10, right: 10, top: 8, bottom: 8 })
        .borderRadius(4)
        .backgroundColor(this.colors.hover)
        .onClick(this.onToggleSkip)

        Blank()

        if (this.secondaryLabel !== '') {
          Text(this.secondaryLabel)
            .fontSize(13)
            .fontColor(this.colors.foreground)
            .padding({ left: 16, right: 16, top: 8, bottom: 8 })
            .borderRadius(4)
            .backgroundColor(this.colors.hover)
            .margin({ right: 8 })
            .onClick(this.onCancel)
        }

        Text(this.primaryLabel)
          .fontSize(13)
          .fontColor(Color.White)
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .borderRadius(4)
          .backgroundColor(this.colors.accent)
          .onClick(this.onContinue)
      }
      .width('100%')
      .margin({ top: 4 })
      .alignItems(VerticalAlign.Center)
    }
    .width(460)
    .padding(18)
    .backgroundColor(this.colors.menuBg)
    .borderRadius(6)
    .borderWidth(1)
    .borderColor(this.colors.menuBorder)
  }
}
