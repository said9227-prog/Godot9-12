# Bundled 3D assets and licenses

The game downloads only the small, selected GLB files listed below during GitHub Actions.
It does **not** download or load the full online catalog at runtime.

## Quaternius
- `soldier.glb`: Universal Base Characters (rigged humanoid).
- License: CC0 1.0.
- Pinned source revision: `a488723e3a93d73d5c562d88f8a85353c37bc721`.
- Official pack: https://quaternius.com/packs/universalbasecharacters.html

## Kenney / Touhid-HZ shooter asset library
The following selected models are from Kenney packs, distributed in the public CC0 shooter-asset-library collection:
- `sniper.glb`: Kenney weapon sniper.
- `pistol.glb`: Kenney weapon pistol.
- `tree.glb`: Kenney mini-forest tree high.
- `rocks.glb`: Kenney mini-forest rocks low.
- `building.glb`: Kenney city commercial building A.
- `truck.glb`: Kenney car truck.
- License: CC0 1.0, with source license file downloaded into this folder by CI.
- Pinned source revision: `1009454e3be1490de7e25a14191a3f3248b06a6d`.
- Source catalog: https://github.com/Touhid-HZ/shooter-asset-library
- Original asset creator: Kenney (https://kenney.nl).

## Mobile memory policy
Only the six named environment/weapon GLBs and one rigged character are packaged.
Models are imported by Godot at build time and reused as shared resources; no remote
asset downloads occur while playing. Texture resolution and active instance counts
are deliberately limited for the target MT6765 / 6 GB RAM device.
