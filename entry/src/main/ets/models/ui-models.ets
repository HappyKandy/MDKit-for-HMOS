export class MenuPosition {
  x: number = 0;
  y: number = 0;
}

export class MenuShadow {
  radius: number = 0;
  color: string = '';
  offsetX: number = 0;
  offsetY: number = 0;
}

export class ColorScheme {
  titleBar: string = '';
  activityBar: string = '';
  sidebar: string = '';
  editor: string = '';
  tabActive: string = '';
  tabInactive: string = '';
  statusBar: string = '';
  divider: string = '';
  accent: string = '';
  foreground: string = '';
  secondary: string = '';
  hover: string = '';
  selected: string = '';
  text: string = '';
  titleText: string = '';
  menuHover: string = '';
  menuBg: string = '';
  menuBorder: string = '';
}

export class MenuOverlayState {
  openMenu: string = '';
  hoveredItem: string = '';
  menuOffsetX: number = 0;
}

export class TreeContextOverlayState {
  visible: boolean = false;
  x: number = 60;
  y: number = 80;
  index: number = -1;
  hoveredItem: string = '';
}
