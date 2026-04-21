# Auto Pairing Plan

This document defines the current auto-pairing subsystem plan and the behavior baseline already accepted into MDKit.

## Goal

Keep Markdown editing behavior close to a lightweight editor while staying stable, predictable, and modular.

Target result:

- Markdown body behavior is conservative
- fenced code block behavior is more editor-like
- Soft keyboard and Bluetooth keyboard follow the same logic path
- Auto-pairing stays isolated from unrelated workspace features

## Core Principle

Auto-pairing is a dedicated subsystem.

This means:

- do not grow `workspace-editor.js` with detailed pairing logic
- keep context detection, rules, and event wiring in separate files
- avoid coupling auto-pairing with preview, layout, tabs, explorer, or theme logic

## Current Module Structure

The current implementation is split into:

- `entry/src/main/resources/rawfile/workspace/workspace-editor.js`
- `entry/src/main/resources/rawfile/workspace/workspace-autopair-context.js`
- `entry/src/main/resources/rawfile/workspace/workspace-autopair-rules.js`
- `entry/src/main/resources/rawfile/workspace/workspace-autopair.js`

Responsibilities:

- `workspace-editor.js`: create CodeMirror and install the subsystem
- `workspace-autopair-context.js`: detect markdown body, fenced code body, fence lines, and disabled states
- `workspace-autopair-rules.js`: define pairing, deletion, and enter-expansion rules
- `workspace-autopair.js`: bind `beforeChange`, `keydown`, and selection sync to CodeMirror

## Context Model

The editor is split into these logical contexts:

1. `markdown`
2. `fenced_code`
3. `fence_line`
4. `disabled`

Only `markdown` and `fenced_code` have active auto-pair behavior.

## Current Accepted Rules

### Markdown

Auto-pair:

- `(`
- `[`
- `{`

Do not auto-pair:

- `"`
- `'`
- `` ` ``

Allowed behaviors:

- insert matching closing bracket
- wrap selected text with `(` `[` `{`
- pair delete for `()` `[]` `{}`

Not enabled:

- quote auto-pair
- backtick auto-pair
- closing-char skip
- enter expansion

### fenced_code

Auto-pair:

- `(`
- `[`
- `{`
- `"`
- `'`

Do not auto-pair:

- `` ` ``

Allowed behaviors:

- insert matching closing character
- wrap selected text
- pair delete for `()` `[]` `{}`
- pair delete for `""` `''`
- enter expansion inside `{}`
- enter expansion inside `[]`
- enter expansion inside `()`
- normal Enter keeps current line indentation

Not enabled:

- closing-char skip
- backtick auto-pair
- Tab / Shift+Tab smart indent

### fence_line

No auto-pair behavior is allowed on fence lines such as:

- ```` ```cpp ````
- `~~~js`
- closing fence lines

### disabled

The subsystem should fall back to plain editor behavior when:

- there is no active file
- the editor is effectively read-only
- there are multiple selections
- the change is not a single-character input

## Delete Behavior Baseline

Delete handling must be centralized in `beforeChange`.

Rules:

- pair deletion is handled by expanding the delete range in `beforeChange`
- ordinary line deletion must not be hijacked by `keydown`
- empty lines and whitespace-only lines should delete predictably in both Markdown and code blocks
- soft keyboard and Bluetooth keyboard must both pass through the same delete path

Implementation note:

- `keydown` may record structural intent such as `Backspace` vs `Delete`
- actual document mutation for deletion should remain in `beforeChange`

## Keyboard Compatibility Rule

The subsystem must work for:

- soft keyboard
- Bluetooth keyboard

Therefore:

- character insertion logic relies on `beforeChange`
- deletion logic is finalized in `beforeChange`
- `keydown` is limited to structural hints and Enter handling

## Event Layer Design

### Layer 1: `beforeChange`

Use for:

- single-character bracket insertion
- single-character quote insertion
- wrap selected text
- pair deletion
- empty-line and whitespace-line delete normalization

Do not use for:

- feature logic unrelated to editing behavior

### Layer 2: `keydown`

Use for:

- Enter expansion inside paired brackets in fenced code blocks
- normal Enter indentation inheritance in fenced code blocks
- recording delete direction when needed

Do not use for:

- basic character auto-pair insertion
- generic line deletion override

## Context Detection Rules

The subsystem uses a dedicated context resolver:

- `getAutoPairContext(editor, position, options)`

Recommended zone values:

- `markdown`
- `fenced_code`
- `fence_line`
- `disabled`

Detection rules:

- `markdown`: not inside a fenced code block and not on a fence line
- `fenced_code`: strictly between a matching opening fence and closing fence
- `fence_line`: current line itself is a Markdown fence line

## Pairing Matrix

### Markdown

| Typed char | Auto close | Pair delete |
|-----------|------------|-------------|
| `(` | Yes | Yes |
| `[` | Yes | Yes |
| `{` | Yes | Yes |
| `"` | No | No |
| `'` | No | No |
| `` ` `` | No | No |

### fenced_code

| Typed char | Auto close | Pair delete |
|-----------|------------|-------------|
| `(` | Yes | Yes |
| `[` | Yes | Yes |
| `{` | Yes | Yes |
| `"` | Yes | Yes |
| `'` | Yes | Yes |
| `` ` `` | No | No |

## Enter Rules

In `fenced_code`:

- `Enter` between `{|}` expands to a multi-line block
- `Enter` between `[|]` expands to a multi-line block
- `Enter` between `(|)` expands to a multi-line block
- ordinary `Enter` inherits the current line indentation

In `markdown`:

- no bracket-pair enter expansion

## Non-Goals For This Round

Do not include these in the current implementation round:

- closing-char skip restoration
- Tab / Shift+Tab smart indent
- language-specific IDE features
- VS Code snippet behavior
- auto-pairing for backticks
- auto-closing HTML tags
- inline code span smart editing

## Acceptance Baseline

The current subsystem baseline is acceptable only if:

- Markdown auto-pairs only `(` `[` `{`
- Markdown does not auto-pair quotes or backticks
- fenced code blocks auto-pair brackets and quotes
- pair delete works for the supported pairs
- empty-line deletion is stable in Markdown and code blocks
- ordinary Enter indentation works in fenced code blocks
- paired-bracket Enter expansion works in fenced code blocks
- no logic has leaked back into `workspace-editor.js`
