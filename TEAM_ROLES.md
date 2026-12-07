# School Fight — Team Roles & Responsibilities

> **Project:** School Fight (Godot 4 — 2D Side-Scrolling Pixel Brawler / Action-RPG)  
> **Reference Docs:** `GDD.md` | `assets/README.md`  
> **Current Milestone:** Tier 1 Vertical Slice (School Entrance -> Classroom -> 2nd Sister Boss -> Spare/Kill Choice -> 1st Memory Flash)

---

## 1. Game Dev (Lead / Godot Programming & Design) — *You*
- **Owns:** `GDD.md`, `scenes/`, `scripts/`, `project.godot`, core combat & story integration.
- **Core Responsibilities:**
  - Implement and tune player movement, combos, dodge/dash, block/parry, and hitstop (`scripts/player/player.gd`).
  - Build opponent state machines and boss encounters (`scripts/enemies/opponent_base.gd`, `scenes/enemies/`).
  - Manage `GameState` Spare/Kill choice tracking, tier progression, and HUD (`scripts/autoload/game_state.gd`, `scripts/ui/combat_hud.gd`).
  - Integrate pixel art, audio assets, and backend API hooks into Godot.
- **Tier 1 Focus:**
  - Complete playable Tier 1 classroom loop (`scenes/levels/tier1_classroom.tscn` + `scenes/enemies/second_sister.tscn`).
  - Wire the post-fight **SPARE / KILL** prompt and 1st memory flash trigger.

---

## 2. Backend, API & AI/ML Engineer — *Friend*
- **Owns:** Backend services, REST/WebSocket APIs, telemetry pipeline, and AI/ML tooling.
- **Core Responsibilities:**
  - **Backend & APIs:**
    - Build a lightweight API (e.g., FastAPI) for **cloud saves** (syncing `GameState` Spare/Kill flags & tier unlocks), **playtest telemetry** (boss win/loss rates, fight duration, parry/dash usage), and optional **#1 Academy Ranking / Leaderboards**.
  - **AI/ML & Combat Intelligence:**
    - Design adaptive opponent decision logic / difficulty tuning (helping higher-tier bosses like Class Monitor, Teachers, and Big Sister read player habits).
    - Build automated playtest/sparring scripts or bots to help balance frame data and boss difficulty.
- **Tier 1 Focus:**
  - Define the JSON schema for `GameState` + combat telemetry events (`POST` from Godot -> Backend).
  - Stand up the local/dev API endpoint for testing save/telemetry sync.
- **Sync with Game Dev:** Agree on API endpoints, JSON payloads, and keep offline single-player functional if the API is unreachable.

---

## 3. Pixel Artist & Animator
- **Owns:** `assets/sprites/` (characters, enemies, tilesets, UI icons).
- **Technical Specs (`assets/README.md`):**
  - Base game resolution: `480 x 270` (16:9), `Nearest` texture filtering (pixel-crisp, no blur).
  - Fighter sprite sheets: `32 x 48` or `48 x 48` px per frame, horizontal strip per animation, anchored at bottom-center feet.
  - Required fighter animations: `idle`, `run`, `jump`, `attack_light`, `attack_heavy`, `hurt`, `downed`, `ko`.
  - Tilesets & props: `16 x 16` px grid.
- **Tier 1 Focus:**
  - MC sprite sheet & **2nd Sister** sprite sheet (core combat animations first).
  - Tier 1 School Entrance / Classroom tileset + basic HUD icons (HP/Stamina, Spare/Kill prompt).
- **Sync with Game Dev:** Export clean PNG sheets with consistent frame sizes and tell Game Dev the exact `px` dimensions per sheet.

---

## 4. Audio & Sound Designer
- **Owns:** `assets/audio/` (SFX + BGM).
- **Core Responsibilities:**
  - Design punchy combat SFX that reinforce hitstop, parries, and movement.
  - Compose/produce background music matching the academy's shifting tone (tense school life -> death-battle atmosphere).
- **Tier 1 Focus:**
  - **Combat SFX:** Light hit, heavy hit, block/parry clang, dash whoosh, hurt/downed impact.
  - **UI & Story SFX:** Menu clicks, **SPARE / KILL** decision sting, memory flash cue.
  - **Music:** Tier 1 classroom / 2nd Sister boss loop (`.ogg` or `.wav` cleanly loopable).
- **Sync with Game Dev:** Deliver normalized audio files (`.ogg` for BGM, `.wav` for short SFX) with clear filenames in `assets/audio/`.

---

## 5. QA & Playtester
- **Owns:** Playtesting, bug reports, combat feel feedback, and choice-flag verification.
- **Core Responsibilities:**
  - Test builds regularly for crashes, soft-locks, hitbox/hurtbox issues, and input responsiveness.
  - Verify that **SPARE** vs. **KILL** choices, HP/Stamina values, and Tier unlocks save and trigger properly.
  - Provide structured feedback on difficulty, boss readability (telegraphs), and pacing.
- **Tier 1 Focus:**
  - Stress-test MC controls (movement, dash, parry timing, combos).
  - Test **2nd Sister** fight end-to-end on both **SPARE** and **KILL** paths.
  - Log reproducible bugs with steps, expected vs. actual behavior, and screenshots/clips.

---

## Quick Handoff Rules
1. **Vertical Slice First:** Everyone prioritizes **Tier 1** before building Tiers 2–10 content.
2. **File Conventions:** Put sprites in `assets/sprites/` and audio in `assets/audio/` using lowercase `snake_case` filenames (e.g., `mc_idle.png`, `sfx_parry.wav`).
3. **Never Block Offline Play:** Backend/API features should fail gracefully so local Godot builds always run.
