# Pixel Art Asset Guidelines

- **Base Game Resolution:** `480 x 270` (16:9)
- **Texture Filtering:** Nearest-neighbor (already configured in `project.godot`)
- **Fighter Frame Size:** `48 x 48` px horizontal sprite strips (anchor at bottom-center feet)
- **Tile Grid:** `16 x 16` px

## Folder Layout
- `assets/sprites/player/` — Implemented (`idle.png`, `run.png`, `jump.png`, `attack_light.png`, `attack_heavy.png`, `block.png`, `hurt_downed.png`)
- `assets/sprites/enemies/<opponent_id>/` — Upcoming enemy sheets using the same `48 x 48` horizontal-strip format (`idle.png`, `run.png`, `attack_light.png`, `attack_heavy.png`, `block.png`, `hurt_downed.png`):
  - `tier1_classmate/`
  - `rogue_student/`
  - `class_monitor/`
  - `second_sister/` (Tier 7)
- `assets/audio/` — Custom SFX / BGM if replacing procedural `SfxManager`
