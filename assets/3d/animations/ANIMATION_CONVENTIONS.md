# NEON NEXUS — 3D Animation Conventions

1. **Building Operational Rotors (`ActivityRotor`, `HoloRotor`)**:
   - Exported as child nodes with their local pivot centered at the axis of rotation.
   - Rotated smoothly around Godot `+Y` in `BuildingInstance._process(delta)` with zero animation player overhead.
2. **MultiMesh Pedestrian Stride Animation (`char_pedestrian_kit.glb`)**:
   - `LivingCitySim` batches up to 84 pedestrians into 4 `MultiMeshInstance3D` nodes (`Ped_Torso`, `Ped_Head`, `Ped_LegL`, `Ped_LegR`).
   - Each leg mesh has its local pivot placed at the **hip joint** (`Z = 0` in Blender local mesh space, leg extending downward to `-0.38 m`) so `Basis(Vector3.RIGHT, ±swing)` produces natural hip-pivoted walking strides with zero skinning cost!
3. **Reference Rigged Walk Cycle (`char_pedestrian_citizen.glb`)**:
   - Keyframed 24-frame looping walk cycle (`WalkCycle`) exported in glTF format for standalone animation inspection and future hero/close-up character expansion.
