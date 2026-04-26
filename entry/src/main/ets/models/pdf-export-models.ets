export class PdfExportPreset {
  id: string = '';
  label: string = '';
  marginVertical: number = 26;
  marginHorizontal: number = 30;
  fontSize: number = 14;
  lineHeight: number = 162;
}

export const PDF_EXPORT_DEFAULT_MARGIN_VERTICAL: number = 26;
export const PDF_EXPORT_DEFAULT_MARGIN_HORIZONTAL: number = 30;
export const PDF_EXPORT_DEFAULT_FONT_SIZE: number = 14;
export const PDF_EXPORT_DEFAULT_LINE_HEIGHT: number = 162;

export function createPdfExportPreset(
  id: string,
  label: string,
  marginVertical: number,
  marginHorizontal: number,
  fontSize: number,
  lineHeight: number
): PdfExportPreset {
  const preset = new PdfExportPreset();
  preset.id = id;
  preset.label = label;
  preset.marginVertical = marginVertical;
  preset.marginHorizontal = marginHorizontal;
  preset.fontSize = fontSize;
  preset.lineHeight = lineHeight;
  return preset;
}

export function getPdfExportPresets(): PdfExportPreset[] {
  return [
    createPdfExportPreset(
      'default',
      'Default',
      PDF_EXPORT_DEFAULT_MARGIN_VERTICAL,
      PDF_EXPORT_DEFAULT_MARGIN_HORIZONTAL,
      PDF_EXPORT_DEFAULT_FONT_SIZE,
      PDF_EXPORT_DEFAULT_LINE_HEIGHT
    ),
    createPdfExportPreset('compact', 'Compact', 18, 22, 13, 145),
    createPdfExportPreset('reading', 'Reading', 28, 32, 15, 170),
    createPdfExportPreset('paper', 'Paper', 32, 34, 14, 180)
  ];
}

export function getPdfExportPresetByIndex(index: number): PdfExportPreset {
  const presets = getPdfExportPresets();
  if (index < 0 || index >= presets.length) {
    return presets[0];
  }
  return presets[index];
}

export function isPdfExportPreset(
  preset: PdfExportPreset,
  marginVertical: number,
  marginHorizontal: number,
  fontSize: number,
  lineHeight: number
): boolean {
  return preset.marginVertical === marginVertical &&
    preset.marginHorizontal === marginHorizontal &&
    preset.fontSize === fontSize &&
    preset.lineHeight === lineHeight;
}
