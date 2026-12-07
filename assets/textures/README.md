# Textures

Terrain, camo and prop materials are generated at runtime with
`StandardMaterial3D` colours from `MeshFactory._palette` and
`EnvironmentBuilder.BIOMES`, which keeps the APK small and avoids shipping
unlicensed art.

Drop licensed PBR sets here (albedo / normal / roughness, ideally 1024² ASTC/ETC2
compressed) and reference them from the materials in `mesh_factory.gd` and
`environment_builder.gd`. Keep textures power-of-two and enable VRAM compression
(project settings already force ETC2/ASTC for mobile).
