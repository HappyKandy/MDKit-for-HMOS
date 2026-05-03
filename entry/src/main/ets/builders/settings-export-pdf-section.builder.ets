import {
  getPdfExportPresetByIndex,
  getPdfExportPresets,
  isPdfExportPreset,
  PdfExportPreset
} from '../models/pdf-export-models';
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
struct PresetButton {
  colors: ColorScheme = new ColorScheme();
  label: string = '';
  @Prop selected: boolean = false;
  leftMargin: number = 0;
  onPress: () => void = () => {};

  build() {
    Text(this.label)
      .fontSize(12)
      .fontColor(this.selected ? Color.White : this.colors.foreground)
      .width(64)
      .height(28)
      .margin({ left: this.leftMargin })
      .textAlign(TextAlign.Center)
      .borderRadius(4)
      .backgroundColor(this.selected ? this.colors.accent : this.colors.hover)
      .onClick(this.onPress)
  }
}

@Component
export struct SettingsExportPdfSection {
  colors: ColorScheme = new ColorScheme();
  @Prop appLanguage: string = 'en';
  @Prop pdfMarginVertical: number = 26;
  @Prop pdfMarginHorizontal: number = 30;
  @Prop pdfFontSize: number = 14;
  @Prop pdfLineHeight: number = 162;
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

  private presetLabel(presetId: string, fallback: string): string {
    if (this.appLanguage === 'zh') {
      switch (presetId) {
        case 'default': return '默认';
        case 'compact': return '紧凑';
        case 'reading': return '阅读';
        case 'paper': return '论文';
      }
    }
    return fallback;
  }

  private isSelectedPreset(preset: PdfExportPreset): boolean {
    return isPdfExportPreset(
      preset,
      this.pdfMarginVertical,
      this.pdfMarginHorizontal,
      this.pdfFontSize,
      this.pdfLineHeight
    );
  }

  build() {
    Column() {
      Text(t(this.appLanguage, 'settings_export_pdf'))
        .fontSize(12)
        .fontColor(this.colors.secondary)
        .width('100%')
        .margin({ bottom: 8 })

      Row() {
        Text(t(this.appLanguage, 'settings_preset'))
          .fontSize(13)
          .fontColor(this.colors.foreground)
        Blank()
        PresetButton({
          colors: this.colors,
          label: this.presetLabel(getPdfExportPresetByIndex(0).id, getPdfExportPresetByIndex(0).label),
          selected: this.isSelectedPreset(getPdfExportPresetByIndex(0)),
          leftMargin: 0,
          onPress: () => { this.onUsePdfPreset(getPdfExportPresetByIndex(0)); }
        })
        PresetButton({
          colors: this.colors,
          label: this.presetLabel(getPdfExportPresetByIndex(1).id, getPdfExportPresetByIndex(1).label),
          selected: this.isSelectedPreset(getPdfExportPresetByIndex(1)),
          leftMargin: 6,
          onPress: () => { this.onUsePdfPreset(getPdfExportPresetByIndex(1)); }
        })
        PresetButton({
          colors: this.colors,
          label: this.presetLabel(getPdfExportPresetByIndex(2).id, getPdfExportPresetByIndex(2).label),
          selected: this.isSelectedPreset(getPdfExportPresetByIndex(2)),
          leftMargin: 6,
          onPress: () => { this.onUsePdfPreset(getPdfExportPresetByIndex(2)); }
        })
        PresetButton({
          colors: this.colors,
          label: this.presetLabel(getPdfExportPresetByIndex(3).id, getPdfExportPresetByIndex(3).label),
          selected: this.isSelectedPreset(getPdfExportPresetByIndex(3)),
          leftMargin: 6,
          onPress: () => { this.onUsePdfPreset(getPdfExportPresetByIndex(3)); }
        })
      }
      .width('100%')
      .height(40)
      .alignItems(VerticalAlign.Center)

      Row() {
        Text(t(this.appLanguage, 'settings_page_margin_vertical'))
          .fontSize(13)
          .fontColor(this.colors.foreground)
        Blank()
        StepButtonBuilder(this.colors, '-', this.onPdfMarginVerticalDown)
        Text(`${this.pdfMarginVertical}mm`)
          .fontSize(13)
          .fontColor(this.colors.foreground)
          .width(72)
          .textAlign(TextAlign.Center)
        StepButtonBuilder(this.colors, '+', this.onPdfMarginVerticalUp)
      }
      .width('100%')
      .height(40)
      .alignItems(VerticalAlign.Center)

      Row() {
        Text(t(this.appLanguage, 'settings_page_margin_horizontal'))
          .fontSize(13)
          .fontColor(this.colors.foreground)
        Blank()
        StepButtonBuilder(this.colors, '-', this.onPdfMarginHorizontalDown)
        Text(`${this.pdfMarginHorizontal}mm`)
          .fontSize(13)
          .fontColor(this.colors.foreground)
          .width(72)
          .textAlign(TextAlign.Center)
        StepButtonBuilder(this.colors, '+', this.onPdfMarginHorizontalUp)
      }
      .width('100%')
      .height(40)
      .alignItems(VerticalAlign.Center)

      Row() {
        Text(t(this.appLanguage, 'settings_font_size'))
          .fontSize(13)
          .fontColor(this.colors.foreground)
        Blank()
        StepButtonBuilder(this.colors, '-', this.onPdfFontSizeDown)
        Text(`${this.pdfFontSize}px`)
          .fontSize(13)
          .fontColor(this.colors.foreground)
          .width(72)
          .textAlign(TextAlign.Center)
        StepButtonBuilder(this.colors, '+', this.onPdfFontSizeUp)
      }
      .width('100%')
      .height(40)
      .alignItems(VerticalAlign.Center)

      Row() {
        Text(t(this.appLanguage, 'settings_line_height'))
          .fontSize(13)
          .fontColor(this.colors.foreground)
        Blank()
        StepButtonBuilder(this.colors, '-', this.onPdfLineHeightDown)
        Text(`${(this.pdfLineHeight / 100).toFixed(2)}`)
          .fontSize(13)
          .fontColor(this.colors.foreground)
          .width(72)
          .textAlign(TextAlign.Center)
        StepButtonBuilder(this.colors, '+', this.onPdfLineHeightUp)
      }
      .width('100%')
      .height(40)
      .alignItems(VerticalAlign.Center)

      Row() {
        Blank()
        Text(t(this.appLanguage, 'settings_reset_pdf_export'))
          .fontSize(13)
          .fontColor(this.colors.foreground)
          .height(30)
          .padding({ left: 12, right: 12 })
          .textAlign(TextAlign.Center)
          .borderRadius(4)
          .backgroundColor(this.colors.hover)
          .onClick(this.onResetPdfExport)
      }
      .width('100%')
      .height(40)
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
  }
}
