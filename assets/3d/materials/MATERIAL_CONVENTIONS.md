# NEON NEXUS — Semantic 3D Material Conventions

All Blender `.glb` assets in `assets/3d/` use standardized semantic material names rather than per-asset bitmap textures. At runtime in Godot, `AssetRegistry` maps these semantic material slots directly onto `BuildingMeshBuilder`'s O(1) shared `StandardMaterial3D` cache so that:
- Draw calls and VRAM stay minimal (zero texture duplication).
- Day / Dusk / Night emissive intensity scaling applies automatically across procedural and Blender assets alike.
- Every `BusinessDefinition` retains its curated palette (`primary_color`, `accent_color`, `neon_color`) and placement ghost tinting.

## Building Semantic Slots
| Blender Material | Godot Mapping | Day/Night Dynamic |
| :--- | :--- | :---: |
| `Mat_Base` | `def.primary_color` (`metallic 0.18`, `roughness 0.48`) | No |
| `Mat_Accent` | `def.accent_color` (`metallic 0.28`, `roughness 0.38`) | No |
| `Mat_Dark` | `def.primary_color.darkened(0.42)` (`roughness 0.62`) | No |
| `Mat_Trim` | Slate steel trim (`#3d4d66`, `metallic 0.35`, `roughness 0.42`) | No |
| `Mat_Glass` | Reflective tinted curtain-wall glass (`window` tag) | Yes |
| `Mat_WarmWindow` | Warm backlit interior window (`window` tag) | Yes |
| `Mat_Neon` | `def.neon_color` emissive accent (`neon` tag) | Yes |
| `Mat_Plinth` | Architectural dark concrete base plinth | No |
| `Mat_Foliage` | Stylized urban emerald greenery | No |

## Vehicle, Character & Prop Slots
- **Vehicles**: `Mat_VehBody`, `Mat_VehCabin`, `Mat_VehDark`, `Mat_VehHeadlight` (night-scaled), `Mat_VehTaillight` (night-scaled)
- **Pedestrians**: `Mat_PedOutfit` (`vertex_color_use_as_albedo = true`), `Mat_PedSkin` (`vertex_color_use_as_albedo = true`), `Mat_PedLegs`
- **Environment & District Props**: `Mat_PropBase`, `Mat_PropAccent`, `Mat_PropDark`, `Mat_PropGlass`, `Mat_PropNeon` (supports district tint + night lamp scaling), `Mat_PropFoliage`, `Mat_PropTrunk`
