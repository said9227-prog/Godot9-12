# ALAWNI SNIPER — العوني قناص

Offline 3D military sniper shooter for **Android**, built with **Godot 4.x** and **GDScript only**.

| | |
|---|---|
| Engine | Godot 4.x (Forward+/Mobile renderer) |
| Language | GDScript |
| Platform | Android 12+, landscape (sensor landscape) |
| Mode | Offline single player |
| Reference hardware | MediaTek MT6765 / 6 GB RAM / 720 × 1504 |
| Performance target | 30 FPS baseline |

## Run it

1. Open this folder (`assets/Godot/`) with Godot 4.x — `project.godot` is at this root.
2. Main scene: `res://scenes/main_menu.tscn`, press F5.

## Build the APK (no local Android toolchain)

Push the **contents of this folder** to a GitHub repository (keep the hidden `.github/` directory),
then run the **Android Build** workflow from the *Actions* tab. It installs Godot 4, the matching
export templates, JDK 17 and the Android SDK on an Ubuntu runner, validates and imports the project,
exports the APK from `export_presets.cfg` and uploads `alawni-sniper-apk` as an artifact.

## Project layout

```
autoload/   Game, SaveManager, SettingsManager, Localization, AudioManager (singletons)
scripts/
  player/   player.gd, player_camera.gd, sniper_scope.gd, mobile_input.gd
  weapons/  weapon_data.gd, weapon.gd, weapon_manager.gd, recoil.gd
  ai/       enemy.gd, enemy_state_machine.gd, perception.gd
  missions/ mission_manager.gd, mission.gd, objectives.gd
  ui/       hud.gd, main_menu.gd, mission_select.gd, results_screen.gd, settings_menu.gd
  world/    map_loader.gd, environment_builder.gd, mesh_factory.gd, day_night.gd
scenes/     main_menu.tscn, mission_select.tscn, hud.tscn, player.tscn, enemy.tscn,
            weapon.tscn, pause_menu.tscn, maps/{forest,desert,city,base,snow,port}.tscn
data/       weapons.json, missions.json, locales.json, enemies.json
tests/      run_tests.gd, test_save_manager.gd, test_weapon_data.gd, test_missions.gd
```

## Weapons

M24 · AWM · M40 · SVD · Barrett M82 · Tactical pistol — one modular `weapon.gd` driven by
`data/weapons.json` (`WeaponData` resource). No per-weapon script duplication.

## Missions

Three complete playable missions (Recon, Rescue, Extraction) with objectives, progress tracking,
completion/failure conditions, rewards and a results screen. Mission definitions live in
`data/missions.json`.

## Tests

```
godot --headless --path . -s res://tests/run_tests.gd
```

## Known limitations

See `DEVELOPMENT_STATUS.md`. In short: character/weapon meshes and audio are procedural
placeholder assets (clearly marked), and no APK has been produced by this package — the workflow
is provided for the user to run.
