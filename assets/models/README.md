# Models — placeholder geometry

Everything in this project renders from **procedural placeholder meshes** built in
`scripts/world/mesh_factory.gd` (Capsule/Box/Sphere/Cylinder primitives). They are
explicitly *not* final art: they exist so the game is fully playable and the code
contracts are real.

What is already real and must be preserved when you drop in final art:

* `MeshFactory.build_soldier()` builds a `Skeleton3D` with Hips/Spine/Chest/Head/
  RightArm/**RightHand**/LeftArm/LeftHand/RightLeg/LeftLeg bones and a
  `BoneAttachment3D` named `RightHandAttachment` bound to the `RightHand` bone.
* `WeaponManager` reparents the active `Weapon` into `RightHandAttachment`, so the
  rifle follows the hand bone through every animation.
* `player.tscn` resolves the attachment at
  `Rig/Soldier/Skeleton3D/RightHandAttachment`.

To use real assets: export your rigged character as `assets/models/soldier.glb`
(keep the bone names above), instance it under `Rig` in `player.tscn`, and delete
the procedural build call in `player.gd`. Do the same for weapons
(`assets/models/weapons/m24.glb` …) inside `weapon.gd` (`_ensure_nodes`).
