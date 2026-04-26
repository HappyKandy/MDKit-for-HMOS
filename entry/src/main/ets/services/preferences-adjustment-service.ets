import {
  PDF_EXPORT_DEFAULT_FONT_SIZE,
  PDF_EXPORT_DEFAULT_LINE_HEIGHT,
  PDF_EXPORT_DEFAULT_MARGIN_HORIZONTAL,
  PDF_EXPORT_DEFAULT_MARGIN_VERTICAL,
  PdfExportPreset
} from '../models/pdf-export-models';

export class EditorTypographySettings {
  fontSize: number = 14;
  lineHeight: number = 22;
}

export class PdfExportSettings {
  marginVertical: number = PDF_EXPORT_DEFAULT_MARGIN_VERTICAL;
  marginHorizontal: number = PDF_EXPORT_DEFAULT_MARGIN_HORIZONTAL;
  fontSize: number = PDF_EXPORT_DEFAULT_FONT_SIZE;
  lineHeight: number = PDF_EXPORT_DEFAULT_LINE_HEIGHT;
}

function clampRounded(value: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, Math.round(value)));
}

export function adjustWorkspaceZoom(currentZoom: number, delta: number): number {
  return clampRounded(currentZoom + delta, 80, 125);
}

export function getDefaultWorkspaceZoom(): number {
  return 84;
}

export function createEditorTypographySettings(fontSize: number, lineHeight: number): EditorTypographySettings {
  const next = new EditorTypographySettings();
  next.fontSize = fontSize;
  next.lineHeight = lineHeight;
  return next;
}

export function adjustEditorFontSize(currentFontSize: number, currentLineHeight: number, delta: number): EditorTypographySettings {
  const nextFontSize = clampRounded(currentFontSize + delta, 11, 24);
  return createEditorTypographySettings(nextFontSize, Math.max(currentLineHeight, nextFontSize + 4));
}

export function adjustEditorLineHeight(currentFontSize: number, currentLineHeight: number, delta: number): EditorTypographySettings {
  const minLineHeight = Math.max(16, currentFontSize + 4);
  return createEditorTypographySettings(currentFontSize, clampRounded(currentLineHeight + delta, minLineHeight, 36));
}

export function getDefaultEditorTypography(): EditorTypographySettings {
  return createEditorTypographySettings(14, 22);
}

export function createPdfExportSettings(
  marginVertical: number,
  marginHorizontal: number,
  fontSize: number,
  lineHeight: number
): PdfExportSettings {
  const next = new PdfExportSettings();
  next.marginVertical = marginVertical;
  next.marginHorizontal = marginHorizontal;
  next.fontSize = fontSize;
  next.lineHeight = lineHeight;
  return next;
}

export function adjustPdfMarginVertical(current: PdfExportSettings, delta: number): PdfExportSettings {
  const next = copyPdfExportSettings(current);
  next.marginVertical = clampRounded(current.marginVertical + delta, 0, 60);
  return next;
}

export function adjustPdfMarginHorizontal(current: PdfExportSettings, delta: number): PdfExportSettings {
  const next = copyPdfExportSettings(current);
  next.marginHorizontal = clampRounded(current.marginHorizontal + delta, 0, 60);
  return next;
}

export function adjustPdfFontSize(current: PdfExportSettings, delta: number): PdfExportSettings {
  const next = copyPdfExportSettings(current);
  next.fontSize = clampRounded(current.fontSize + delta, 10, 24);
  return next;
}

export function adjustPdfLineHeight(current: PdfExportSettings, delta: number): PdfExportSettings {
  const next = copyPdfExportSettings(current);
  next.lineHeight = clampRounded(current.lineHeight + delta, 120, 220);
  return next;
}

export function getDefaultPdfExportSettings(): PdfExportSettings {
  return createPdfExportSettings(
    PDF_EXPORT_DEFAULT_MARGIN_VERTICAL,
    PDF_EXPORT_DEFAULT_MARGIN_HORIZONTAL,
    PDF_EXPORT_DEFAULT_FONT_SIZE,
    PDF_EXPORT_DEFAULT_LINE_HEIGHT
  );
}

export function getPdfExportSettingsFromPreset(preset: PdfExportPreset): PdfExportSettings {
  return createPdfExportSettings(preset.marginVertical, preset.marginHorizontal, preset.fontSize, preset.lineHeight);
}

export function areEditorTypographySettingsEqual(
  settings: EditorTypographySettings,
  fontSize: number,
  lineHeight: number
): boolean {
  return settings.fontSize === fontSize && settings.lineHeight === lineHeight;
}

export function arePdfExportSettingsEqual(
  settings: PdfExportSettings,
  marginVertical: number,
  marginHorizontal: number,
  fontSize: number,
  lineHeight: number
): boolean {
  return settings.marginVertical === marginVertical &&
    settings.marginHorizontal === marginHorizontal &&
    settings.fontSize === fontSize &&
    settings.lineHeight === lineHeight;
}

function copyPdfExportSettings(current: PdfExportSettings): PdfExportSettings {
  return createPdfExportSettings(current.marginVertical, current.marginHorizontal, current.fontSize, current.lineHeight);
}
