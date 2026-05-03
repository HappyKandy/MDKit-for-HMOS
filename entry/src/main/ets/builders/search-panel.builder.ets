import { ColorScheme } from '../models/ui-models';
import { t } from '../services/localization-service';

@Component
export struct SearchPanel {
  colors: ColorScheme = new ColorScheme();
  @Prop appLanguage: string = 'en';
  @Prop query: string = '';
  @Prop replaceText: string = '';
  @Prop matchCount: number = 0;
  @Prop matchIndex: number = -1;
  onQueryChange: (value: string) => void = () => {};
  onReplaceTextChange: (value: string) => void = () => {};
  onPrevious: () => void = () => {};
  onNext: () => void = () => {};
  onReplace: () => void = () => {};
  onReplaceAll: () => void = () => {};
  onClose: () => void = () => {};

  private resultText(): string {
    if (!this.query) {
      return '';
    }
    if (this.matchCount <= 0 || this.matchIndex < 0) {
      return t(this.appLanguage, 'search_no_results');
    }
    return `${this.matchIndex + 1}/${this.matchCount}`;
  }

  build() {
    Column() {
      Row() {
        Text(t(this.appLanguage, 'search_title'))
          .fontSize(13)
          .fontColor(this.colors.foreground)
          .fontWeight(FontWeight.Medium)
        Blank()
        Text(this.resultText())
          .fontSize(12)
          .fontColor(this.colors.secondary)
          .height(24)
          .padding({ left: 8, right: 8 })
          .textAlign(TextAlign.Center)
        Text('X')
          .fontSize(13)
          .fontColor(this.colors.foreground)
          .width(28)
          .height(28)
          .textAlign(TextAlign.Center)
          .borderRadius(4)
          .backgroundColor(this.colors.hover)
          .margin({ left: 6 })
          .onClick(this.onClose)
      }
      .width('100%')
      .height(30)
      .alignItems(VerticalAlign.Center)

      Row() {
        TextInput({ text: this.query, placeholder: t(this.appLanguage, 'search_find') })
          .fontSize(13)
          .fontColor(this.colors.foreground)
          .placeholderColor(this.colors.secondary)
          .height(40)
          .layoutWeight(1)
          .backgroundColor(this.colors.editor)
          .borderRadius(4)
          .borderWidth(1)
          .borderColor(this.colors.divider)
          .onChange(this.onQueryChange)

        Text('<')
          .fontSize(14)
          .fontColor(this.colors.foreground)
          .width(34)
          .height(34)
          .textAlign(TextAlign.Center)
          .borderRadius(4)
          .backgroundColor(this.colors.hover)
          .margin({ left: 8 })
          .onClick(this.onPrevious)

        Text('>')
          .fontSize(14)
          .fontColor(this.colors.foreground)
          .width(34)
          .height(34)
          .textAlign(TextAlign.Center)
          .borderRadius(4)
          .backgroundColor(this.colors.hover)
          .margin({ left: 6 })
          .onClick(this.onNext)
      }
      .width('100%')
      .height(42)
      .alignItems(VerticalAlign.Center)
      .margin({ top: 6 })

      Row() {
        TextInput({ text: this.replaceText, placeholder: t(this.appLanguage, 'search_replace') })
          .fontSize(13)
          .fontColor(this.colors.foreground)
          .placeholderColor(this.colors.secondary)
          .height(40)
          .layoutWeight(1)
          .backgroundColor(this.colors.editor)
          .borderRadius(4)
          .borderWidth(1)
          .borderColor(this.colors.divider)
          .onChange(this.onReplaceTextChange)

        Text(t(this.appLanguage, 'search_replace_button'))
          .fontSize(12)
          .fontColor(this.colors.foreground)
          .height(34)
          .padding({ left: 10, right: 10 })
          .textAlign(TextAlign.Center)
          .borderRadius(4)
          .backgroundColor(this.colors.hover)
          .margin({ left: 8 })
          .onClick(this.onReplace)

        Text(t(this.appLanguage, 'search_all'))
          .fontSize(12)
          .fontColor(this.colors.foreground)
          .height(34)
          .padding({ left: 10, right: 10 })
          .textAlign(TextAlign.Center)
          .borderRadius(4)
          .backgroundColor(this.colors.hover)
          .margin({ left: 6 })
          .onClick(this.onReplaceAll)
      }
      .width('100%')
      .height(42)
      .alignItems(VerticalAlign.Center)
      .margin({ top: 6 })
    }
    .width(360)
    .padding(12)
    .backgroundColor(this.colors.menuBg)
    .borderRadius(6)
    .borderWidth(1)
    .borderColor(this.colors.menuBorder)
  }
}
