# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

MDKit is a HarmonyOS ArkTS Markdown editor & renderer for phone, tablet, and 2in1 devices. Bundle name: `com.example.mdkit`.

## Long-term Goals

1. Markdown editing with live preview
2. Custom CSS themes (user-editable)
3. PDF export

## Development Principle: MVP First

Incremental delivery. Do not implement features beyond the current milestone.

### Milestone 1 — MVP (current)
- Split-pane layout: TextArea (editor) + Web component (preview)
- Markdown→HTML via `markdown-it` in Web component
- Real-time preview on text change
- Built-in light/dark CSS themes
- Open/save `.md` files from app sandbox

### Milestone 2 — Theming & Export
- User-editable custom CSS
- CSS theme switcher UI
- PDF export via `@kit.PrintKit` or Web component print

### Milestone 3 — Extended Features
- Code syntax highlighting (highlight.js)
- Mermaid diagrams / KaTeX math (optional)
- TOC generation
- Multi-tab editing

**Rule:** Never implement Milestone 2+ features until the current milestone is functionally complete.

## Build & Development Commands

Build and dependency management is done through **DevEco Studio** or the command line:

- **Install dependencies:** `ohpm install`
- **Build:** `hvigorw assembleHap` (debug) / `hvigorw assembleHap --mode release` (release)
- **Run tests:** `hvigorw test@entry` (local unit tests) / `hvigorw ohosTest@entry` (on-device instrumentation tests)
- **Lint:** `hvigorw lint` (uses `code-linter.json5` rules)

Tests use `@ohos/hypium` (describe/it/expect pattern) with `@ohos/hamock` for mocking.

## Architecture

**Stage Model** application with a single `entry` HAP module.

### Startup Flow
1. `AppScope/app.json5` — app identity (bundleName, version, icon/label)
2. `entry/src/main/module.json5` — declares `EntryAbility` as the launcher ability (matches `entity.system.home` + `ohos.want.action.home`)
3. `EntryAbility.ets` → `onWindowStageCreate()` → `windowStage.loadContent('pages/Index')`
4. `pages/Index.ets` — main UI page

### Key Directory Roles
- **`AppScope/`** — app-wide resources and identity config (shared across all modules)
- **`entry/src/main/ets/`** — business code: abilities under `entryability/`, pages under `pages/`, extensions under `entrybackupability/`
- **`entry/src/main/resources/`** — module resources with `base/` and `dark/` variants; `rawfile/` for assets loaded by Web component at runtime
- **`entry/src/main/resources/base/profile/main_pages.json`** — page route registry (all routable pages must be listed here)

### Rendering Strategy
Markdown rendering uses the **Web component** approach:
- `markdown-it.js` and HTML templates go in `entry/src/main/resources/rawfile/`
- Web component loads the template, then `runJavaScript()` injects Markdown content for rendering
- Custom CSS themes are applied within the Web component's HTML context

## SDK & Compatibility

- **Target SDK:** HarmonyOS 6.0.2(22)
- **Min compatible SDK:** 6.0.2(22)
- **API type:** stageMode
- **Device types:** phone, tablet, 2in1
- **Build tool:** Hvigor (modelVersion 6.0.2)

## Code Conventions

- Language: ArkTS (`.ets` files for UI, `.ts` for non-UI logic)
- Linting: `@performance/recommended` + `@typescript-eslint/recommended` + security rules (see `code-linter.json5`)
- Obfuscation: property/toplevel/filename/export obfuscation configured but currently **disabled** in build profile
- Resources: use `$r('app.type.name')` for module resources, `$rawfile('filename')` for rawfile assets
- Logging: use `hilog` from `@kit.PerformanceAnalysisKit` with a domain constant