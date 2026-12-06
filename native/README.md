# Mathisse native (Android)

The Android app, rewritten as a native Godot 4 game (Vulkan "Mobile" renderer, native audio).
The web app in the repository root stays as it is; both read and write the same save format.

- Engine: Godot 4.7.2. Everything (3D models, shaders, UI) is built in code; no imported models.
- `scripts/core/`: game logic, a direct port of `src/` (FSRS scheduler, daily limits, coins,
  bricks, play log). Data is stored with the same keys as the web app's localStorage
  (`mathisse:v1`, `mathisse:log:*`), as files in `user://kv/`.
- `scripts/gfx/`: 3D (worlds, bubbles, avatar, items, house, effects, sky).
- `scripts/screens/`: one script per screen. `scripts/ui/`: buttons, cards, theme.
- `assets/audio/`: made by `tools/make_audio.py` (numpy/scipy). `assets/fonts/icons.ttf`: made
  by `tools/make_icon_font.py` (subset of Material Symbols Rounded).
- `android_plugin/`: small Android plugin (AAR) that reads the old app's WebView localStorage on
  first launch (the old app was the web app in a WebView, same package and key, so its data is
  still on the device) and opens the Android share sheet.

## Old data
On first launch the app imports the old app's data automatically. Otherwise, in the old app or
the website: Espace parents > Changer d'appareil > copy the code, then paste it in the same
place in the new app.

## Build
`.github/workflows/android.yml` builds the plugin, exports the APK with Godot and signs it with
the key in the `ANDROID_KEYSTORE_BASE64` secret (never change that key: an APK signed with
another key will not install over the old one).

Local dev: `godot --path native` (Godot 4.7.2). Command-line options for quick checks:
`-- --screen=home --profile=0 --theme=sea --args='{"ops":["mul"]}' --shot=out.png --wait=3`.

Screenshot tours (see `scripts/dev/dev.gd`): `-- --seed=kid --tour='home@3;shop@4;.@2!tab=pet;path@4!stop=2' --shotdir=/tmp/shots`.
`--seed` replaces the data with a sample player (`kid`, `adult`, `limit`, `resume`, `long`, `many`,
`poor`). Each step is `screen[:json args][@seconds][!action]`, and `.` stays on the current
screen. `!drag=400` simulates a finger drag in the screen's list. `--timing` prints how long
each screen takes to build.
