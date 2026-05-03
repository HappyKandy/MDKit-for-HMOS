import { FileAccessHelpSection } from '../models/device-file-access-models';
import { ColorScheme } from '../models/ui-models';
import { t } from '../services/localization-service';

function getAccentColor(colors: ColorScheme, accent: string): string {
  if (accent === 'copy') {
    return '#4E8F67';
  }
  if (accent === 'linked') {
    return '#4B7FCB';
  }
  if (accent === 'status') {
    return '#C38B3A';
  }
  if (accent === 'flow') {
    return '#4A7A74';
  }
  return colors.menuBorder;
}

@Component
export struct FileSavingHelpPanel {
  colors: ColorScheme = new ColorScheme();
  @Prop appLanguage: string = 'en';
  @Prop title: string = 'How File Saving Works';
  @Prop sections: FileAccessHelpSection[] = [];
  @Prop showClose: boolean = true;
  @Prop showFooter: boolean = false;
  @Prop skipChecked: boolean = false;
  @Prop primaryLabel: string = 'Continue';
  onToggleSkip: () => void = () => {};
  onContinue: () => void = () => {};
  onClose: () => void = () => {};

  @Builder
  private bulletLine(text: string) {
    Text('· ' + text)
      .fontSize(12)
      .fontColor(this.colors.foreground)
      .width('100%')
      .margin({ bottom: 8 })
  }

  @Builder
  private statusLine(text: string, marker: string) {
    Row() {
      Text() {
        Span('· ' + this.getStatusLinePrefix(text))
        Span(this.getStatusLineToken(text))
        Span(' ● ')
          .fontColor(marker === 'orange' ? '#E29A3B' : '#F5F5F5')
        Span(this.getStatusLineSuffix(text))
      }
      .fontSize(12)
      .fontColor(this.colors.foreground)
      .width('100%')
    }
    .width('100%')
    .margin({ bottom: 8 })
  }

  private orangeToken(): string {
    return this.appLanguage === 'zh' ? '橙色圆点' : 'orange dot';
  }

  private whiteToken(): string {
    return this.appLanguage === 'zh' ? '白色圆点' : 'white dot';
  }

  private getStatusLinePrefix(text: string): string {
    const orangeIndex = text.indexOf(this.orangeToken());
    if (orangeIndex >= 0) {
      return text.substring(0, orangeIndex);
    }
    const whiteIndex = text.indexOf(this.whiteToken());
    if (whiteIndex >= 0) {
      return text.substring(0, whiteIndex);
    }
    return text;
  }

  private getStatusLineToken(text: string): string {
    if (text.indexOf(this.orangeToken()) >= 0) {
      return this.orangeToken();
    }
    if (text.indexOf(this.whiteToken()) >= 0) {
      return this.whiteToken();
    }
    return '';
  }

  private getStatusLineSuffix(text: string): string {
    const token = this.getStatusLineToken(text);
    if (!token) {
      return '';
    }
    const start = text.indexOf(token);
    return text.substring(start + token.length);
  }

  build() {
    Column() {
      Row() {
        Text(this.title)
          .fontSize(18)
          .fontColor(this.colors.foreground)
          .fontWeight(FontWeight.Medium)
        Blank()
        if (this.showClose) {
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
      }
      .width('100%')
      .height(40)
      .alignItems(VerticalAlign.Center)

      Text(t(this.appLanguage, 'help_panel_subtitle'))
        .fontSize(12)
        .fontColor(this.colors.secondary)
        .width('100%')
        .margin({ top: 4, bottom: 12 })

      Scroll() {
        Column() {
          ForEach(this.sections, (section: FileAccessHelpSection) => {
            Column() {
              Row() {
                Text(section.title)
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.colors.foreground)
                Blank()
              }
              .width('100%')
              .padding({ left: 12, right: 12, top: 10, bottom: 8 })
              .borderRadius(8)
              .backgroundColor(getAccentColor(this.colors, section.accent))

              Column() {
                ForEach(section.lines, (line: string) => {
                  if (section.accent === 'status' && line.includes(this.orangeToken())) {
                    this.statusLine(line, 'orange')
                  } else if (section.accent === 'status' && line.includes(this.whiteToken())) {
                    this.statusLine(line, 'white')
                  } else {
                    this.bulletLine(line)
                  }
                })
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
              .padding(12)
            }
            .width('100%')
            .backgroundColor(this.colors.hover)
            .borderRadius(10)
            .margin({ bottom: 12 })
          }, (section: FileAccessHelpSection) => section.title)
        }
      }
      .width('100%')
      .height(this.showFooter ? 408 : 460)
      .scrollBar(BarState.Auto)

      if (this.showFooter) {
        Divider().color(this.colors.divider).margin({ top: 14, bottom: 12 })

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

          Text(this.primaryLabel)
            .fontSize(13)
            .fontColor(Color.White)
            .padding({ left: 16, right: 16, top: 8, bottom: 8 })
            .borderRadius(4)
            .backgroundColor(this.colors.accent)
            .onClick(this.onContinue)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
    }
    .width(480)
    .padding(18)
    .backgroundColor(this.colors.menuBg)
    .borderRadius(8)
    .borderWidth(1)
    .borderColor(this.colors.menuBorder)
  }
}
