import { SettingsExportPdfSection } from './settings-export-pdf-section.builder';
import { PdfExportPreset } from '../models/pdf-export-models';
import { ColorScheme } from '../models/ui-models';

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

  build() {
    Column() {
      Row() {
        Text('Settings')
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

      Text('Appearance')
        .fontSize(12)
        .fontColor(this.colors.secondary)
        .width('100%')
        .margin({ bottom: 8 })

      Row() {
        Text('Theme')
          .fontSize(13)
          .fontColor(this.colors.foreground)
        Blank()
        Text('Light')
          .fontSize(13)
          .fontColor(this.currentTheme === 'light' ? Color.White : this.colors.foreground)
          .width(72)
          .height(28)
          .textAlign(TextAlign.Center)
          .borderRadius(4)
          .backgroundColor(this.currentTheme === 'light' ? this.colors.accent : this.colors.hover)
          .onClick(this.onUseLightTheme)
        Text('Dark')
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
        Text('Workspace Zoom')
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

      Text('Editor')
        .fontSize(12)
        .fontColor(this.colors.secondary)
        .width('100%')
        .margin({ bottom: 8 })

      Row() {
        Text('Font Size')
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
        Text('Line Height')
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
        Text('Reset Editor Typography')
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
    .width(380)
    .padding(18)
    .backgroundColor(this.colors.menuBg)
    .borderRadius(6)
    .borderWidth(1)
    .borderColor(this.colors.menuBorder)
  }
}
