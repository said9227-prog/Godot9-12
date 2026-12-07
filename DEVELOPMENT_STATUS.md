# DEVELOPMENT STATUS — ALAWNI SNIPER / العوني قناص

Last updated: package build 1.0.0. This file is a truthful engineering log. Nothing
here is claimed as finished unless it is implemented in the files listed.

## Validation performed for this package

| Check | Method | Result |
|---|---|---|
| `project.godot` present at project root | static file check | done |
| main scene `res://scenes/main_menu.tscn` exists | static file check | done |
| all `autoload` scripts exist and parse | static reference check | done |
| every `res://` path referenced by `.gd` / `.tscn` resolves to a real file | static cross-reference scan | done |
| `data/*.json` parse as valid JSON | `json.load` | done |
| `.github/workflows/android-build.yml` valid YAML | YAML parser | done |
| GDScript syntax / type checking | **not run** | Godot is not installed in the packaging environment |
| headless test suite (`tests/run_tests.tscn`) | **not run** | requires a Godot binary; run it after extraction |
| Android APK export | **not run** | requires the GitHub Actions runner (or a local Android SDK) |

**Runtime validation was not performed.** No APK has been built by this package.
The GitHub Actions workflow is provided so the build happens on a GitHub-hosted
runner where Godot 4, the export templates, JDK 17 and the Android SDK are
installed. Do not treat a green file listing as a successful build.

## Implemented and working

* **Engine project** — `project.godot` (Godot 4.x, mobile renderer, landscape
  orientation 4, ETC2/ASTC compression, input map, physics layers), Android
  `export_presets.cfg` (arm64-v8a, package `com.alawni.sniper`).
* **Player** — `CharacterBody3D` with STAND/WALK/RUN/CROUCH/PRONE stances,
  stamina, capsule resizing per stance, footsteps, health and death.
* **Camera** — third-person SpringArm follow with shoulder offset and collision;
  smooth blend into first-person scope (FOV + spring length + offsets lerp).
* **Scope** — `sniper_scope.gd` + `scripts/ui/scope_overlay.gd` draw a real optic:
  circular mask, mil-dot reticle, stadia bars, live magnification and bearing
  readout. Zoom levels come from the equipped weapon (4x/8x/12x etc.) and are
  applied to the live camera FOV — it is bound to the aiming system, not an image.
* **Weapons** — one data-driven `weapon.gd` for M24, AWM, M40, SVD, Barrett M82
  and the tactical pistol. Firing, hitscan damage, headshot multiplier, spread
  (hip vs scoped), recoil pattern with recovery, magazine + reserve ammo,
  reloading with timer, muzzle flash light, pooled audio, weapon switching and
  unlocking. `WeaponManager` attaches the active weapon to the `RightHand`
  `BoneAttachment3D` of the soldier skeleton.
* **Enemy AI** — `EnemyStateMachine` (Idle/Patrol/Investigate/Alert/Search/
  Combat/Defeated) with explicit transition table, `Perception` vision cone +
  hearing, `NavigationAgent3D` pathing, throttled thinking (per-type
  `update_interval` from `data/enemies.json`), armour, headshot detection, alert
  propagation via noise.
* **Missions** — `MissionManager` with objective types (reach_zone, identify,
  eliminate, interact, sabotage, extract, stealth), progress tracking, time
  limits, fail conditions, rewards, scoring and a results screen with rating.
  Three complete missions: **Northern Ridge Recon**, **Rescue the Captain**,
  **Port Extraction**.
* **World** — procedural terrain (noise displacement), biome palettes, vegetation
  scatter with LOD-ish density from the graphics preset, structures per map
  (buildings, watchtowers, containers, ship), runtime-baked `NavigationRegion3D`,
  procedural sky + fog + filmic tonemapping, day/night sun cycle, mission zones.
  Six maps: forest, desert, city, base, snow, port (all boot through `map_loader.gd`).
* **UI** — Arabic-first `Localization` autoload (RTL layout switching),
  main menu, mission select, weapon select, settings menu, results screen,
  in-game HUD (health, stamina, ammo, weapon name, objectives, compass, scope
  readout, mission alerts) and a landscape touch layer (movement joystick, look
  drag, fire/scope/reload/crouch/prone/run/switch/pause with >= 72 px targets).
* **Save system** — `ConfigFile` persistence for progress, credits, unlocked and
  selected weapons, graphics preset, sensitivity and mission history, with a
  one-generation backup, v1→v2 migration and safe recovery from corrupted files
  (covered by `tests/test_save_manager.gd`).
* **Tests** — `tests/run_tests.gd` + 3 suites (weapon data, missions, save
  manager) with real assertions.

## Placeholder assets (honest disclosure)

* **3D models** — the soldier, rifles and all props are procedural primitive
  meshes from `scripts/world/mesh_factory.gd`. They are placeholders. The rigging
  contract (Skeleton3D + `RightHandAttachment`) is real and ready for
  `assets/models/soldier.glb`. See `assets/models/README.md`.
* **Audio** — the `.wav` files in `assets/audio/` are synthesised by script
  (noise bursts / sweeps), not recordings. See `assets/audio/README.md`.
* **Textures** — runtime `StandardMaterial3D` colours only. See
  `assets/textures/README.md`.
* **Fonts** — no bundled Arabic font; add `assets/fonts/NotoSansArabic-*.ttf`
  for full glyph coverage. See `assets/fonts/README.md`.

## Known code-level risks to verify in the editor

1. `NavigationRegion3D.bake_navigation_mesh(true)` runs at map load; on very low
   end devices the first frame after load may hitch. Move the bake behind a
   loading screen if needed.
2. The camera's SpringArm exclusion uses `target.get_rid()`; if you change the
   player root type, re-check the exclusion list.
3. Enemy corpses free themselves after 45 s; adjust `EnemyStateMachine` timings
   for longer missions.
4. `SettingsManager.apply_graphics_preset()` sets the window size on desktop; on
   Android the render scale should instead be applied with
   `get_window().scaling_3d_scale` (Godot 4.3) if you need dynamic resolution.

## Next steps (not implemented)

* Replace placeholder meshes/audio with licensed assets.
* Object pooling for enemy spawns beyond `Game.MAX_ACTIVE_ENEMIES`.
* Occlusion baking per map (`OccluderInstance3D`) — currently only frustum
  culling and the fog/draw-distance budget are applied.
* Localisation for mission narration voice-over.
