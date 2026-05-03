import { ColorScheme } from '../models/ui-models';
import { SearchPanel } from './search-panel.builder';

@Builder
export function WorkspaceSearchOverlayBuilder(
  colors: ColorScheme,
  appLanguage: string,
  query: string,
  replaceText: string,
  matchCount: number,
  matchIndex: number,
  onQueryChange: (value: string) => void,
  onReplaceTextChange: (value: string) => void,
  onPrevious: () => void,
  onNext: () => void,
  onReplace: () => void,
  onReplaceAll: () => void,
  onClose: () => void
) {
  Column() {
    SearchPanel({
      colors: colors,
      appLanguage: appLanguage,
      query: query,
      replaceText: replaceText,
      matchCount: matchCount,
      matchIndex: matchIndex,
      onQueryChange: onQueryChange,
      onReplaceTextChange: onReplaceTextChange,
      onPrevious: onPrevious,
      onNext: onNext,
      onReplace: onReplace,
      onReplaceAll: onReplaceAll,
      onClose: onClose
    })
  }
  .width('100%')
  .height('100%')
  .justifyContent(FlexAlign.Start)
  .alignItems(HorizontalAlign.End)
  .padding({ top: 42, right: 18 })
  .hitTestBehavior(HitTestMode.Transparent)
}
