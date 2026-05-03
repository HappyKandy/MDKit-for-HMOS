import { SettingsExportPdfSection } from './settings-export-pdf-section.builder';
import { PdfExportPreset } from '../models/pdf-export-models';
import { ColorScheme } from '../models/ui-models';
import { t } from '../services/localization-service';

@Builder
function StepButtonBuilder(
  colors: ColorScheme,
  label: string,
  onClick: () => void
) {
  Text(label)
    .fontSize(16)
    .fontColor(colors.foreground)
    .width(32)
    .height(28)
    .textAlign(TextAlign.Center)
    .borderRadius(4)
    .backgroundColor(colors.hover)
    .onClick(onClick)
}

@Component
export struct SettingsPanel {
  colors: ColorScheme = new ColorScheme();
  @Prop currentTheme: string = 'dark';
  @Prop appLanguage: string = 'en';
  @Prop aiBaseUrl: string = '';
  @Prop aiModel: string = '';
  @Prop aiApiKey: string = '';
  @Prop aiMarkdownFontSize: number = 17;
  @Prop workspaceZoom: number = 84;
  @Prop editorFontSize: number = 14;
  @Prop editorLineHeight: number = 22;
  @Prop pdfMarginVertical: number = 26;
  @Prop pdfMarginHorizontal: number = 30;
  @Prop pdfFontSize: number = 14;
  @Prop pdfLineHeight: number = 162;
  onClose: () => void = () => {};
  onUseLightTheme: () => void = () => {};
  onUseDarkTheme: () => void = () => {};
  onLanguageChange: (lang: string) => void = () => {};
  onAiBaseUrlChange: (value: string) => void = () => {};
  onAiModelChange: (value: string) => void = () => {};
  onAiApiKeyChange: (value: string) => void = () => {};
  onAiMarkdownFontSizeDown: () => void = () => {};
  onAiMarkdownFontSizeUp: () => void = () => {};
  onZoomDown: () => void = () => {};
  onZoomUp: () => void = () => {};
  onFontSizeDown: () => void = () => {};
  onFontSizeUp: () => void = () => {};
  onLineHeightDown: () => void = () => {};
  onLineHeightUp: () => void = () => {};
  onResetTypography: () => void = () => {};
  onPdfMarginVerticalDown: () => void = () => {};
  onPdfMarginVerticalUp: () => void = () => {};
  onPdfMarginHorizontalDown: () => void = () => {};
  onPdfMarginHorizontalUp: () => void = () => {};
  onPdfFontSizeDown: () => void = () => {};
  onPdfFontSizeUp: () => void = () => {};
  onPdfLineHeightDown: () => void = () => {};
  onPdfLineHeightUp: () => void = () => {};
  onResetPdfExport: () => void = () => {};
  onUsePdfPreset: (preset: PdfExportPreset) => void = () => {};

  private isZh(): boolean {
    return this.appLanguage === 'zh';
  }

  build() {
    Column() {
      Row() {
        Text(t(this.appLanguage, 'settings_title'))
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
          Text(t(this.appLanguage, 'settings_appearance'))
            .fontSize(12)
            .fontColor(this.colors.secondary)
            .width('100%')
            .margin({ bottom: 8 })

          Row() {
            Text(t(this.appLanguage, 'settings_theme'))
              .fontSize(13)
              .fontColor(this.colors.foreground)
            Blank()
            Text(t(this.appLanguage, 'settings_light'))
              .fontSize(13)
              .fontColor(this.currentTheme === 'light' ? Color.White : this.colors.foreground)
              .width(72)
              .height(28)
              .textAlign(TextAlign.Center)
              .borderRadius(4)
              .backgroundColor(this.currentTheme === 'light' ? this.colors.accent : this.colors.hover)
              .onClick(this.onUseLightTheme)
            Text(t(this.appLanguage, 'settings_dark'))
              .fontSize(13)
              .fontColor(this.currentTheme === 'dark' ? Color.White : this.colors.foreground)
              .width(72)
              .height(28)
              .textAlign(TextAlign.Center)
              .borderRadius(4)
              .backgroundColor(this.currentTheme === 'dark' ? this.colors.accent : this.colors.hover)
              .margin({ left: 8 })
              .onClick(this.onUseDarkTheme)
          }
          .width('100%')
          .height(40)
          .alignItems(VerticalAlign.Center)

          Row() {
            Text(t(this.appLanguage, 'settings_language'))
              .fontSize(13)
              .fontColor(this.colors.foreground)
            Blank()
            Text('简体中文')
              .fontSize(13)
              .fontColor(this.appLanguage === 'zh' ? Color.White : this.colors.foreground)
              .width(72)
              .height(28)
              .textAlign(TextAlign.Center)
              .borderRadius(4)
              .backgroundColor(this.appLanguage === 'zh' ? this.colors.accent : this.colors.hover)
              .onClick(() => { this.onLanguageChange('zh'); })
            Text('English')
              .fontSize(13)
              .fontColor(this.appLanguage === 'en' ? Color.White : this.colors.foreground)
              .width(72)
              .height(28)
              .textAlign(TextAlign.Center)
              .borderRadius(4)
              .backgroundColor(this.appLanguage === 'en' ? this.colors.accent : this.colors.hover)
              .margin({ left: 8 })
              .onClick(() => { this.onLanguageChange('en'); })
          }
          .width('100%')
          .height(40)
          .alignItems(VerticalAlign.Center)

          Row() {
            Text(t(this.appLanguage, 'settings_workspace_zoom'))
              .fontSize(13)
              .fontColor(this.colors.foreground)
            Blank()
            StepButtonBuilder(this.colors, '-', this.onZoomDown)
            Text(`${this.workspaceZoom}%`)
              .fontSize(13)
              .fontColor(this.colors.foreground)
              .width(72)
              .textAlign(TextAlign.Center)
            StepButtonBuilder(this.colors, '+', this.onZoomUp)
          }
          .width('100%')
          .height(40)
          .alignItems(VerticalAlign.Center)

          Divider().color(this.colors.divider).margin({ top: 12, bottom: 12 })

          Text('AI')
            .fontSize(12)
            .fontColor(this.colors.secondary)
            .width('100%')
            .margin({ bottom: 8 })

          Text('Base URL')
            .fontSize(12)
            .fontColor(this.colors.foreground)
            .width('100%')
            .margin({ bottom: 6 })

          TextInput({ text: this.aiBaseUrl, placeholder: this.isZh() ? '例如 https://api.openai.com/v1' : 'e.g. https://api.openai.com/v1' })
            .fontSize(13)
            .fontColor(this.colors.foreground)
            .placeholderColor(this.colors.secondary)
            .height(40)
            .width('100%')
            .backgroundColor(this.colors.editor)
            .borderRadius(4)
            .borderWidth(1)
            .borderColor(this.colors.divider)
            .onChange(this.onAiBaseUrlChange)

          Text(this.isZh() ? '模型' : 'Model')
            .fontSize(12)
            .fontColor(this.colors.foreground)
            .width('100%')
            .margin({ top: 12, bottom: 6 })

          TextInput({ text: this.aiModel, placeholder: this.isZh() ? '例如 gpt-4.1-mini' : 'e.g. gpt-4.1-mini' })
            .fontSize(13)
            .fontColor(this.colors.foreground)
            .placeholderColor(this.colors.secondary)
            .height(40)
            .width('100%')
            .backgroundColor(this.colors.editor)
            .borderRadius(4)
            .borderWidth(1)
            .borderColor(this.colors.divider)
            .onChange(this.onAiModelChange)

          Text('API Key')
            .fontSize(12)
            .fontColor(this.colors.foreground)
            .width('100%')
            .margin({ top: 12, bottom: 6 })

          TextInput({ text: this.aiApiKey, placeholder: this.isZh() ? '在这里粘贴 API Key' : 'Paste your API key here' })
            .fontSize(13)
            .fontColor(this.colors.foreground)
            .placeholderColor(this.colors.secondary)
            .height(40)
            .width('100%')
            .backgroundColor(this.colors.editor)
            .borderRadius(4)
            .borderWidth(1)
            .borderColor(this.colors.divider)
            .onChange(this.onAiApiKeyChange)

          Row() {
            Text(this.isZh() ? 'AI 正文字号' : 'AI Markdown Size')
              .fontSize(13)
              .fontColor(this.colors.foreground)
            Blank()
            StepButtonBuilder(this.colors, '-', this.onAiMarkdownFontSizeDown)
            Text(`${this.aiMarkdownFontSize}px`)
              .fontSize(13)
              .fontColor(this.colors.foreground)
              .width(72)
              .textAlign(TextAlign.Center)
            StepButtonBuilder(this.colors, '+', this.onAiMarkdownFontSizeUp)
          }
          .width('100%')
          .height(40)
          .alignItems(VerticalAlign.Center)
          .margin({ top: 12 })

          Divider().color(this.colors.divider).margin({ top: 12, bottom: 12 })

          Text(t(this.appLanguage, 'settings_editor'))
            .fontSize(12)
            .fontColor(this.colors.secondary)
            .width('100%')
            .margin({ bottom: 8 })

          Row() {
            Text(t(this.appLanguage, 'settings_font_size'))
              .fontSize(13)
              .fontColor(this.colors.foreground)
            Blank()
            StepButtonBuilder(this.colors, '-', this.onFontSizeDown)
            Text(`${this.editorFontSize}px`)
              .fontSize(13)
              .fontColor(this.colors.foreground)
              .width(72)
              .textAlign(TextAlign.Center)
            StepButtonBuilder(this.colors, '+', this.onFontSizeUp)
          }
          .width('100%')
          .height(40)
          .alignItems(VerticalAlign.Center)

          Row() {
            Text(t(this.appLanguage, 'settings_line_height'))
              .fontSize(13)
              .fontColor(this.colors.foreground)
            Blank()
            StepButtonBuilder(this.colors, '-', this.onLineHeightDown)
            Text(`${this.editorLineHeight}px`)
              .fontSize(13)
              .fontColor(this.colors.foreground)
              .width(72)
              .textAlign(TextAlign.Center)
            StepButtonBuilder(this.colors, '+', this.onLineHeightUp)
          }
          .width('100%')
          .height(40)
          .alignItems(VerticalAlign.Center)

          Row() {
            Blank()
            Text(t(this.appLanguage, 'settings_reset_editor_typography'))
              .fontSize(13)
              .fontColor(this.colors.foreground)
              .height(30)
              .padding({ left: 12, right: 12 })
              .textAlign(TextAlign.Center)
              .borderRadius(4)
              .backgroundColor(this.colors.hover)
              .onClick(this.onResetTypography)
          }
          .width('100%')
          .height(40)
          .alignItems(VerticalAlign.Center)

          Divider().color(this.colors.divider).margin({ top: 12, bottom: 12 })

          SettingsExportPdfSection({
            colors: this.colors,
            appLanguage: this.appLanguage,
            pdfMarginVertical: this.pdfMarginVertical,
            pdfMarginHorizontal: this.pdfMarginHorizontal,
            pdfFontSize: this.pdfFontSize,
            pdfLineHeight: this.pdfLineHeight,
            onPdfMarginVerticalDown: this.onPdfMarginVerticalDown,
            onPdfMarginVerticalUp: this.onPdfMarginVerticalUp,
            onPdfMarginHorizontalDown: this.onPdfMarginHorizontalDown,
            onPdfMarginHorizontalUp: this.onPdfMarginHorizontalUp,
            onPdfFontSizeDown: this.onPdfFontSizeDown,
            onPdfFontSizeUp: this.onPdfFontSizeUp,
            onPdfLineHeightDown: this.onPdfLineHeightDown,
            onPdfLineHeightUp: this.onPdfLineHeightUp,
            onResetPdfExport: this.onResetPdfExport,
            onUsePdfPreset: this.onUsePdfPreset
          })
        }
        .width('100%')
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Auto)
    }
    .width(380)
    .height(560)
    .padding(18)
    .backgroundColor(this.colors.menuBg)
    .borderRadius(6)
    .borderWidth(1)
    .borderColor(this.colors.menuBorder)
  }
}
