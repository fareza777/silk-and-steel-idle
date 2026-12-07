# Silk & Steel — agent notes

- Verify: `flutter analyze` and `flutter test` (about 3 min; ~196 tests). Debug APK: `flutter build apk --debug`.
- adb is not on PATH: use `$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe`; set `MSYS_NO_PATHCONV=1` for `adb shell` paths in Git Bash.
- AVD `dewhaven_portrait_qa` (1080x2400, Impeller GLES) does not draw `SkinNote` (panel_note 9-slice) — also on older commits. Check those notes on a real phone.
- flutter_local_notifications is pinned to 22.x: 23.x needs compileSdk 37 (AGP here supports 36).
- Bash heredocs longer than ~200 lines get cut off in this environment; write large patches to a file first.
- Content rules: no faces, no music, no shirk, no chance-based rewards, no interest (see README Principles).
