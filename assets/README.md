# Pixel Art Asset Guidelines

- **Base Game Resolution:** `480 x 270` (16:9)
- **Texture Filtering:** Nearest-neighbor (already configured in `project.godot`)
- **Fighter Frame Size:** `48 x 48` px horizontal sprite strips (anchor at bottom-center feet)
- **Tile Grid:** `16 x 16` px

## Folder Layout
- `assets/sprites/player/` — Implemented (`idle.png`, `run.png`, `dash.png`, `air_dash.png`, `jump.png`, `attack_light.png`, `attack_heavy.png`, `block.png`, `hurt_downed.png`)
- `assets/sprites/enemies/_silhouette/` — Temporary single-color `48 x 48` pixel silhouette strips matching all MC combat animations (tinted per enemy via `OpponentBase.silhouette_color` with floating enemy name label)
- `assets/sprites/npcs/` — Prologue character 2-frame idle strips (`48 x 48` per frame, `96 x 48` horizontal): `homeroom_teacher.png`, `samuel.png`, `hailey.png`, `rachel.png`, `aby.png`
- `assets/sprites/environment/` — Scene backgrounds, parallax layers & props (`classroom/`, `prologue_lava/`, `prologue_home/`, `prologue_dream/`, `tier2_courtyard/`, `tier4_monitor_hall/`)
- `assets/sprites/enemies/<opponent_id>/` — Final character-specific enemy sheets using the same `48 x 48` horizontal-strip format (`idle.png`, `run.png`, `jump.png`, `attack_light.png`, `attack_heavy.png`, `block.png`, `hurt_downed.png`):
  - `tier1_classmate/`
  - `rogue_student/`
  - `class_monitor/`
  - `second_sister/` (Tier 7)
- `assets/audio/` — Combat BGM/SFX (`fight_bgm.mp3`, `kill_sound.mp3`, `opponent_bark.mp3`, `opponent_damage.mp3`) and Prologue calm music (`prologue_calm.wav`)
