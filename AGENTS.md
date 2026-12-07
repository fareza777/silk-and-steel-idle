# Silk & Steel — agent notes

- Verify: `flutter analyze` and `flutter test` (about 3 min; ~196 tests). Debug APK: `flutter build apk --debug`.
- adb is not on PATH: use `$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe`; set `MSYS_NO_PATHCONV=1` for `adb shell` paths in Git Bash.
- 9-slice scales must give whole-number slice insets in logical px (e.g. panel_note 40 px / 2.5). With 2.4 (16.67) the panel did not draw at all on the 1080x2400 Impeller GLES emulator (`dewhaven_portrait_qa`).
- Blender 4.5 is at `/c/Program Files/Blender Foundation/Blender 4.5/blender.exe`; realm and wonder bakes take ~1 min and ~6 min on the GTX 1070.
- flutter_local_notifications is pinned to 22.x: 23.x needs compileSdk 37 (AGP here supports 36).
- Bash heredocs longer than ~200 lines get cut off in this environment; write large patches to a file first.
- Content rules: no faces, no music, no shirk, no chance-based rewards, no interest (see README Principles).
- Release signing: upload key `D:/Keystores/silkandsteel-upload.jks`; copy `D:/Keystores/silkandsteel-keystore.properties` to `android/key.properties` (git-ignored) before `flutter build appbundle --release`. Never commit either file.
- Privacy policy is hosted in the `fareza777/fareza777.github.io` repo under `silk-and-steel/`; keep it in step with `docs/privacy-policy.md`.
