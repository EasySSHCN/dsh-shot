# Changelog

All notable changes to `dsh-shot` are documented here.

## 0.1.3 — 2026-11-19

### Fixed

- **Global hotkey survives DSH restarts:** the hotkey daemon (`shotd.ps1`) previously never restarted after an unexpected exit — by design. On a DSH upgrade/restart, an orphaned predecessor daemon could still hold the hotkey, the new daemon's `RegisterHotKey` failed (exit code 2), and once the predecessor died the hotkey stayed permanently dead until a manual plugin reload (observed on DSH `0.2.2-rc.5`).
- The daemon now auto-restarts with exponential backoff (3s → 48s, max 5 attempts). A `ready` event resets the retry budget; exit code 2 (hotkey taken) follows the same schedule, so a slow-to-die predecessor can no longer leave the hotkey dead. `dispose` clears the pending restart timer, preserving clean unload semantics.

## 0.1.2 — 2026-11-12

### Verified

- **Compatibility with DSH `0.2.2-rc.2`:** audited every shipped rc.2 package this plugin touches; no code changes are required. Evidence from the published `0.2.2-rc.2` tarballs:
  - `dsh-app-boot` evaluates `engines.dsh` with `semver.satisfies(runtime, range, { includePrerelease: true })`, so the existing `">=0.2.1"` range matches `0.2.2-rc.2` without an exemption.
  - `dsh-client-modules` still keys factories by package name (`stripClientSuffix(registration.id)`); the `dsh-shot` registration id remains correct, and the `dsh.client` manifest declaration (`platform`/`inject`/`immediately`) parses unchanged.
  - `dsh-client-ui-conversation` still renders the `conversation.input.left` slot and exposes `createDrafts(sessionId, files)`, `inputActions.addAttachments(ids)`, `inputActions.setDraft(text)` (`createDrafts` gained an optional third parameter; backward compatible).
  - `dsh-tools` (`output.render` blocks), `dsh-commands` (`rawInput`/`signal` invocation), `dsh-attachment-local` (`saveImage`), and `dsh-host-webserver` (`{kind:'prefix'}` routes) keep the same contracts.
- Regression tests (`test/*.test.mjs`) pass on Node 24.

## 0.1.1 — 2026-11-04

### Fixed

- **Compatibility with DSH `0.2.2-rc.1`:** the client bundle now registers under its **package name** (`dsh-shot`) to match the `client-modules` web loader's row-id contract. Previously the registration id differed from the package name, which made the loader's factory-registration check fail and **broke the entire web boot** of DSH on that version.
- The client `inject` list now also includes the `conversation` service, needed for draft attachment delivery.

## 0.1.0

Initial release.

- `screenshot` agent tool (region overlay by default, full-screen mode)
- `/shot` slash command, with optional `x,y,w,h` region
- Global hotkey (default `Ctrl+Alt+A`) via a PowerShell hotkey daemon
- Camera button in the conversation composer (client-side registration)
- Full-screen overlay: drag-select, hover window pre-select, annotation toolbar (rectangle/arrow/pen/mosaic/undo), copy-to-clipboard, translate/OCR preset captions
- Captures always land in the input draft; never auto-submits
- win32 only: PowerShell + .NET WinForms overlay compiled in-process via `Add-Type` (no shipped binaries)
