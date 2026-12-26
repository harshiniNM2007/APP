# Changelog

All notable commit-by-commit progressions for this project are documented in this file (most recent first).

---

## [8a68026] - 2026-12-26 11:48:45 IST

- **Progression**: `0bc95d4` --> `8a68026`
- **Old Commit Hash**: `0bc95d4`
- **New Commit Hash**: `8a68026`
- **Timestamp (IST)**: `2026-12-26 11:48:45 IST`
- **Commit Message**: `feat(medcabinet): build complete MedCabinet Flutter app and APK workflow`

### Progression Summary
Built the complete MedCabinet Flutter app in `Source-Code/` (42 files, 8,486 insertions) with Material 3 light/dark themes, accessible UI, and 5-tab navigation (Home, Medicines, First Aid, Alerts, Settings).
Implemented medicine CRUD with validation, strict barcode/QR/GS1 scanning with fallback review, DST-safe expiry countdowns, deduplicated expiry and low-stock alert rules, first-aid inventory checklist, location-neutral disposal reminders, and JSON backup/export.
Added unit and widget tests (`test/models_test.dart`, `test/widget_test.dart`) plus `.github/workflows/build-apk.yml` to build and upload `medcabinet-release-apk` via GitHub Actions.
Verified 37 Dart files with 0 broken imports and 0 unsafe disposal-copy matches (local `flutter` SDK was not installed on this PC).

### Keylogger Report
`setup/keylogger/Windows/logs/2026-12-26__11-00-49.log` (2,232 bytes, active/locked by the running keylogger) and `2026-12-26__10-09-49.log` (6,698 bytes) span this development session.
The earlier log covers the full 10-prompt build sequence from initial setup and dashboard creation through alert rules, first-aid checklist, disposal reminders, and settings.
The latest active log could not be read directly because the running keylogger process holds an exclusive file lock.
All staged changes match the MedCabinet build prompts and the user's request to push the project and generate an Android APK via GitHub Actions.

---

## [a2b4a70] - 2026-12-10 23:51:22 IST

- **Progression**: `a46535e` --> `57bde24` --> `a2b4a70`
- **Old Commit Hash**: `a46535e`
- **New Commit Hash**: `a2b4a70`
- **Timestamp (IST)**: `2026-12-10 23:51:22 IST`
- **Commit Message**: `chore(template): single-copy agent layout and 5-step build prompt`

### Progression Summary
Removed the duplicate root .agents/, keylogger/ and .opencode/commands copies so setup/ is the single home for the agent.
Added a root opencode.json that registers the nested skill, loads setup/AGENTS.md and defines /commit from setup/COMMIT_COMMAND.md.
Renamed the app folder SRC/ to Source-Code/ and rewrote PROMPT.md as a five-step build plan with commit checkpoints, screenshots, APK and AAB output.
Deleted the 53.63 MB apk/app-release.apk artifact and repointed setup docs, SKILL.md and update_changelog.py to setup/ paths.

### Keylogger Report
setup/keylogger/Windows/logs/2026-12-10__22-20-26.log (6.8 KB) covers this session in VS Code on application-02.
It records the OpenCode chat asking which files matter, the request to stop duplicating the agent, and the SRC to Source-Code rename.
It also shows edits to PROMPT.md, README.md and COMMIT_COMMAND.md, plus typing /commit.
A newer log, 2026-12-10__23-00-00.log, is empty, and no root keylogger/ logs exist because that folder was removed.

---

## [a46535e] - 2026-12-10 22:34:40 IST

- **Progression**: `None (Initial Commit)` --> `a46535e`
- **Old Commit Hash**: `None (Initial Commit)`
- **New Commit Hash**: `a46535e`
- **Timestamp (IST)**: `2026-12-10 22:34:40 IST`
- **Commit Message**: `first commit on the opencode`

### Progression Summary
Added the commit-progression-changelog-builder skill and the /commit slash command.
Documented the mandatory two-commit changelog workflow in AGENTS.md and PROMPT.md.
Promoted the keylogger to keylogger/ with logs/.gitkeep tracked and binaries/logs ignored.
Captured the initial project template (docs, assets, APK) in the repository's first commit.

### Keylogger Report
keylogger/Windows/logs/ contains only .gitkeep; no promoted-keylogger .log exists for this session.
The active keylogger is klog_main.exe (pid 11636) running from setup/keylogger/Windows/, writing to setup logs.
Its newest log, 2026-12-10__22-20-26.log, records the VS Code edits and git add/commit typing behind this commit.
No root-path keylog matched this commit; start the promoted keylogger/Windows copy to populate that folder.

---
