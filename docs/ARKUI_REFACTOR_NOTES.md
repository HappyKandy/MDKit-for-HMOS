# ArkUI Refactor Notes

## Theme Reactivity Caution

During the workspace decoupling pass, extracting the main ArkUI shell into external
`@Builder` functions caused theme reactivity regressions.

Observed failures:

- Title bar, activity bar, and status bar stopped following `currentTheme`.
- WebView theme still changed correctly, but outer ArkUI chrome stayed on the old
  light/dark colors.
- Wrapping `SettingsPanel` in another external `@Builder` also caused its numeric
  values and selected states to stop refreshing, even though click handlers still
  changed the underlying state.

Working rule:

- Do not extract theme-sensitive ArkUI chrome into plain external `@Builder`
  functions.
- Do not wrap settings panels with live `@Prop` values in plain external
  `@Builder` shells.
- Keep highly reactive theme UI directly in `Index.ets`, or move it only into
  dedicated `@Component` types after real-device verification.

Safe refactor areas:

- Pure data models.
- Pure calculation services.
- WebView message parsing.
- File/session/tree action services.
- Static or mostly stateless UI builders.

## Theme Default

MDKit's intended initial app theme is dark.

The source-level default remains:

```ts
currentTheme: string = 'dark'
```

Because the theme is persisted in preferences, a development build that previously
saved `light` can continue launching in light mode. A one-time migration key
`themeDefaultMigration20260422` resets existing local preferences back to dark
once. After that migration, user-selected light mode is still persisted normally.
