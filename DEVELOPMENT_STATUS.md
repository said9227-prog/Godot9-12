# DEVELOPMENT STATUS — ALAWNI SNIPER / العوني قناص

Last updated: package build 1.0.0. This file is a truthful engineering log. Nothing
here is claimed as finished unless it is implemented in the files listed.

## Latest verified CI build

- GitHub Actions run: https://github.com/said9227-prog/Godot9-12/actions/runs/47823074430
- Commit: `ef2028a194108f28b9b5744f0f2aa926d2d23071`
- Godot project scan + resource import: **passed**
- Headless test suite: **90 passed, 0 failed**
- Android APK export + file verification + artifact upload: **passed**
- Downloaded pinned rigged Quaternius CC0 GLB; size/header checked and SHA-256 recorded in `model-asset.log`
- APK artifact: `alawni-sniper-apk` (about 25 MB); build logs: `alawni-sniper-build-logs`

**The game has not been physically tested on the user's Android handset.** A successful CI export proves the APK was produced and static/headless checks passed; it does not prove visual rendering or touch behavior on every device.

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

## Asset status (transparent)

* **Player and enemy character:** the APK now packages a real, rigged Quaternius Universal Base Characters GLB under CC0 1.0. GitHub Actions fetches the source at a pinned revision, validates its GLB header/size, records SHA-256, and imports it before export. The same cached imported resource is instanced for the player and enemy units. A visible procedural fallback remains for offline editor builds.
* **Rifles and environment props:** still generated from optimized meshes in `scripts/world/mesh_factory.gd`; these are not represented as downloaded final art. Vegetation and rocks are batched with MultiMesh for mobile draw-call reduction.
* **Audio** — synthesized effects, not recorded samples.
* **Textures** — currently mostly material colors; final high-resolution environment texture pack remains future art work.
* **Fonts** — no bundled Arabic font; a dedicated Arabic font can be added for consistent glyph shaping on all devices. See `assets/fonts/README.md`.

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
