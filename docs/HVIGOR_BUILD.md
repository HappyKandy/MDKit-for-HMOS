# Hvigor Build Guide

This document records how to run Hvigor builds for MDKit in the current Windows + DevEco Studio environment.

## What Hvigor Is

Hvigor is the HarmonyOS build tool used by DevEco Studio. In this project it reads files such as:

- `hvigorfile.ts`
- `build-profile.json5`
- `oh-package.json5`
- `entry/src/main/module.json5`

For MDKit, the most useful build task is `assembleHap`, which compiles ArkTS, packages resources, signs the debug HAP, and verifies that the app can be built.

## Why `hvigor` Was Not Found Before

This repository does not currently include a root-level wrapper script such as:

- `hvigorw`
- `hvigorw.bat`

The current shell environment also does not expose a global `hvigor` command on `PATH`.

So these commands are not reliable in this workspace:

```powershell
hvigor assembleHap
.\hvigorw.bat assembleHap
```

The working method on this machine is to call the Hvigor wrapper bundled with DevEco Studio.

## Working Command On This Machine

Run this from the repository root:

```powershell
& "D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" assembleHap --no-daemon
```

Current repository root:

```text
D:\Users\ASUS\MDKit
```

The `&` is PowerShell's call operator. It is required because the executable path contains spaces.

## Expected Successful Result

A successful debug build ends with output similar to:

```text
> hvigor BUILD SUCCESSFUL
```

The build may still print ArkTS warnings. Warnings do not necessarily mean the HAP failed to build. In the current project, common existing warnings include:

- functions that may throw exceptions and need explicit handling
- deprecated `show` API usage in dialog code
- deprecated `getContext` usage

Treat these as cleanup work unless the build exits with a non-zero status or prints an actual error.

## Common Commands

Debug HAP build:

```powershell
& "D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" assembleHap --no-daemon
```

Release HAP build:

```powershell
& "D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" assembleHap --mode release --no-daemon
```

Entry unit tests, if configured:

```powershell
& "D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" test@entry --no-daemon
```

Device tests, if a device and test environment are configured:

```powershell
& "D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" ohosTest@entry --no-daemon
```

Lint, if configured:

```powershell
& "D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" lint --no-daemon
```

## When To Run A Build

Run `assembleHap` after changes to:

- ArkTS files under `entry/src/main/ets/`
- app configuration files such as `module.json5`
- Web resources under `entry/src/main/resources/rawfile/`
- permissions, package metadata, or resource declarations

For JavaScript-only workspace changes, also run a quick syntax check first:

```powershell
node --check entry\src\main\resources\rawfile\workspace\workspace-editor.js
```

Then run `assembleHap` to confirm the full app still packages.

## Troubleshooting

If the command says the path does not exist, confirm the DevEco Studio install path. The current known path is:

```text
D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat
```

If Hvigor cannot write under the user home directory, it may be trying to use caches under:

```text
C:\Users\ASUS\.hvigor
```

In that case, the build needs normal filesystem permission outside the repository sandbox.

If dependencies are missing, run DevEco Studio sync first or use the project's package manager flow, then retry the Hvigor build.
