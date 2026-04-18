import { ColorScheme } from '../models/ui-models';

export function populateDarkScheme(colorScheme: ColorScheme): void {
  colorScheme.titleBar = '#323233';
  colorScheme.activityBar = '#333333';
  colorScheme.sidebar = '#252526';
  colorScheme.editor = '#1e1e1e';
  colorScheme.tabActive = '#1e1e1e';
  colorScheme.tabInactive = '#2D2D2D';
  colorScheme.statusBar = '#007acc';
  colorScheme.divider = '#3c3c3c';
  colorScheme.accent = '#007acc';
  colorScheme.foreground = '#CCCCCC';
  colorScheme.secondary = '#858585';
  colorScheme.hover = '#2A2D2E';
  colorScheme.selected = '#37373D';
  colorScheme.text = '#CCCCCC';
  colorScheme.titleText = '#CCCCCC';
  colorScheme.menuHover = '#505050';
  colorScheme.menuBg = '#252526';
  colorScheme.menuBorder = '#3c3c3c';
}

export function populateLightScheme(colorScheme: ColorScheme): void {
  colorScheme.titleBar = '#dddddd';
  colorScheme.activityBar = '#e0e0e0';
  colorScheme.sidebar = '#f3f3f3';
  colorScheme.editor = '#ffffff';
  colorScheme.tabActive = '#ffffff';
  colorScheme.tabInactive = '#ECECEC';
  colorScheme.statusBar = '#007acc';
  colorScheme.divider = '#d4d4d4';
  colorScheme.accent = '#007acc';
  colorScheme.foreground = '#333333';
  colorScheme.secondary = '#6e6e6e';
  colorScheme.hover = '#E8E8E8';
  colorScheme.selected = '#CCCCCC';
  colorScheme.text = '#333333';
  colorScheme.titleText = '#333333';
  colorScheme.menuHover = '#C4C4C4';
  colorScheme.menuBg = '#ffffff';
  colorScheme.menuBorder = '#d4d4d4';
}

export function getColorScheme(theme: string, darkScheme: ColorScheme, lightScheme: ColorScheme): ColorScheme {
  return theme === 'dark' ? darkScheme : lightScheme;
}
