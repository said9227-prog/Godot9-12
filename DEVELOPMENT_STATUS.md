# DEVELOPMENT STATUS — ALAWNI SNIPER / العوني قناص

Last updated: package build 1.0.0. This file is a truthful engineering log. Nothing
here is claimed as finished unless it is implemented in the files listed.

## Current black-screen repair candidate

- Android renderer switched to GL Compatibility / OpenGL ES 3.0 instead of Vulkan Mobile. Godot documents Compatibility as the broadest renderer for older/low-end mobile devices; mobile Vulkan + MSAA has also caused black 3D viewports on older Android drivers.
- 3D MSAA and screen-space AA disabled; occlusion culling disabled for a conservative device profile.
- Player camera is raised to eye level and now follows the player at eye height instead of converging to the feet.
- World background changed to a simple color + constant ambient light; fog and procedural sky shader disabled for the compatibility path.
- Emergency camera is created if the player camera node is missing.
- CI downloads six pinned, small CC0 GLBs (sniper, pistol, tree, rocks, city building, truck) plus the rigged Quaternius soldier; only these selected models are packaged.
- Added `tests/mobile_render_smoke.tscn` to boot the forest map and assert a current camera, player, terrain and world environment exist.

The earlier CI success did not test the handset's GPU. This candidate must pass the new smoke test and Android export; even then, only a physical-device test can confirm the black screen is gone on the user's exact device.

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


Build validation trigger: Android CI must execute `tests/mobile_render_smoke.tscn` before APK export; the latest black-screen repair is not approved for release until that workflow is green.


## 2026-12-07 — Animated sniper soldier / hand socket / camera control repair

- Replaced the previous generic Quaternius soldier asset in the Android CI pipeline with a reproducibly generated Ara 3D Gen soldier export (pinned generator commit `3d78dcad462feeeb64db7fe667a7c34105a10a45`).
- Export configuration: low-detail mobile mesh, 65-bone game humanoid rig, T-pose, CC0 MakeHuman character data, tactical fatigue clothing, helmet, vest and belt; includes the generator's full shooter/locomotion animation library.
- CI validates GLB v2 structure, skinned mesh, 30+ animation clips and the `WeaponR` hand socket before Godot imports it.
- Added runtime animation state selection for idle, walk, run, crouch, rifle aim, aiming walk, fire and reload for player/enemy soldiers.
- Weapon attachment now waits until the player rig is created, finds the hand socket recursively, and parents the active weapon to the imported skeleton socket instead of leaving it under the player root.
- Removed full-skeleton scaling during crouch/prone to avoid distorting the rig and socket.
- Fixed duplicate mobile touch-look processing (ScreenDrag was being applied both by the camera and PlayerCombat), reduced look gain, and eased camera follow speed.
- Extended the mobile smoke test to require the imported humanoid skeleton, WeaponR bone, animation library and hand-parented weapon.
- Verification status: awaiting the new GitHub Actions run and APK export. Headless validation cannot prove final on-device visual quality; phone verification remains necessary.
