import { MenuOverlayState, TreeContextOverlayState } from '../models/ui-models';

export function createClearedMenuState(menuOffsetX: number = 0): MenuOverlayState {
  const state = new MenuOverlayState();
  state.menuOffsetX = menuOffsetX;
  return state;
}

export function createHoveredMenuState(
  openMenu: string,
  menuOffsetX: number,
  hoveredItem: string
): MenuOverlayState {
  const state = new MenuOverlayState();
  state.openMenu = openMenu;
  state.menuOffsetX = menuOffsetX;
  state.hoveredItem = hoveredItem;
  return state;
}

export function toggleTopMenuState(currentOpenMenu: string, targetMenu: string, offsetX: number): MenuOverlayState {
  const state = new MenuOverlayState();
  state.menuOffsetX = offsetX;
  state.openMenu = currentOpenMenu === targetMenu ? '' : targetMenu;
  return state;
}

export function hoverSwitchTopMenuState(currentOpenMenu: string, targetMenu: string, offsetX: number): MenuOverlayState {
  const state = new MenuOverlayState();
  state.menuOffsetX = offsetX;
  state.openMenu = currentOpenMenu !== '' ? targetMenu : currentOpenMenu;
  return state;
}

export function showTreeContextState(index: number, x: number, y: number): TreeContextOverlayState {
  const state = new TreeContextOverlayState();
  state.visible = true;
  state.index = index;
  state.x = x;
  state.y = y;
  return state;
}

export function closeTreeContextState(): TreeContextOverlayState {
  return new TreeContextOverlayState();
}
