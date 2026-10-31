# M0 setup checklist

Goal: open the project in Godot, play the test room on PC, and install it on your
Android phone. Once this works, M1 (the vertical slice) can start.

## Already on this PC (checked 2026-10-31)
- Android SDK: `C:\Users\Leand\AppData\Local\Android\Sdk` (build-tools 35, platform 35)
- JDK 17: `C:\Program Files\Android\Android Studio\jbr` (comes with Android Studio)
- Debug keystore: `C:\Users\Leand\.android\debug.keystore`

## 1. Install Godot 4.7.2 (standard, not Mono/.NET)
```
winget install GodotEngine.GodotEngine
```
or download it from godotengine.org.

## 2. Open the project
Godot -> Import -> select `puchamon_godot/project.godot` -> Import & Edit.
The first open imports all assets (this creates the `.godot/` cache folder).
Press **F5**: you should see a green checkered room with Crispo.
- Arrows/WASD move, Shift runs.
- **Z/Enter (A)** switches character. **X/Esc (B)** switches Spanish/English.
- Close and reopen: you're where you left off (autosave works).

## 3. Export templates
Editor -> Manage Export Templates. Tick only **Desktop -> Windows -> Windows x86_64**
and **Mobile -> Android**, then install the selection (or "Install All Templates",
~1 GB). Check that "Installed Templates" lists both.

## 4. Point Godot at Android (once)
Editor -> Editor Settings -> Export -> Android:
- **Java SDK Path:** `C:\Program Files\Android\Android Studio\jbr`
- **Android SDK Path:** `C:\Users\Leand\AppData\Local\Android\Sdk`
- **Debug Keystore:** `C:\Users\Leand\.android\debug.keystore`, user `androiddebugkey`,
  and the standard Android debug keystore password (see the Android docs or your
  Android Studio setup; it isn't written here on purpose).

## 5. Build for the phone
- Already done in `project.godot`: ETC2/ASTC texture compression is on (Android
  requires it). Without it, the Android preset is invalid and the Android icon
  never shows up.
- Phone: enable Developer options + USB debugging, plug it in.
- Samsung phones: if installs fail with "abb_exec ... closed", turn off
  **Auto Blocker** (Settings -> Security and privacy -> Auto Blocker) while
  developing; it blocks installs over USB.
- Godot: the **Android icon** at the top right runs it directly on the phone, or
  Project -> Export -> Android -> Export Project -> `builds/puchamon.apk`.
- You should see the room with the on-screen D-pad and A/B buttons.

## 6. Windows build
Project -> Export -> Windows -> Export Project -> `builds/windows/Puchamon.exe`.
It's a single exe with everything embedded, so you can send it to the friends.

## OneDrive note
The project is inside OneDrive. The `.godot/` cache and `builds/` folders change a
lot and don't need syncing. If OneDrive gets slow or shows conflicts, move the
project outside OneDrive (e.g. `C:\dev\puchamon_godot`) and rely on git instead.

## What's in the skeleton
| Path | What |
|---|---|
| `project.godot` | 480x270 pixel-perfect viewport, integer scaling, landscape, GL Compatibility renderer (best for cheap phones), autoloads |
| `autoload/` | Settings, Controls (input map in code), Data, GameState, SaveManager (3 slots + auto, JSON), SceneRouter (fades), Audio (crossfade, ducking, record scratch), Relics (hook stub) |
| `scenes/main.tscn` | M0 test room |
| `scenes/world/player.*` | Grid movement, uses the friends' current direction sprites shrunk to 32 px |
| `scenes/ui/touch_controls.gd` | On-screen D-pad + A/B, only shown on touch devices |
| `data/translations.csv` | `key,es,en`; Godot turns it into translation files on import |
| `export_presets.cfg` | Android (arm64 APK) + Windows presets |
