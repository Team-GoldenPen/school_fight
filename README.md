# School Fight

A real-time 2D side-scrolling pixel-art brawler / action-RPG built with **Godot 4**.

You enter a corporate-backed combat academy with almost no childhood memories. To ever leave, you must defeat everyone and claim **#1**—deciding after every fight whether to **SPARE** or **KILL** your opponents, shaping who returns, who trains or romances you, and which ending you reach.

## Features (Prologue & Act 1 Prototype)
- **Prologue ("Stags Paradise"):** Opening flashback, Evan's classroom wake-up with branching dialogue choice, Homeroom Teacher sparring tutorial, Samuel's **Floor is Lava** mini-game, Evan's home scene (Hailey & Rachel), and Aby's dream sequence leading into **Arc 1 — Samuel**.
- **Real-time 2D Brawler Combat:** Light/heavy/launcher attacks, hitstop, camera shake, knockback, dash i-frames, stamina management, and perfect parries.
- **Spare vs. Kill Morality System:** Every defeated opponent triggers a permanent choice tracked in `GameState`.
- **Playable Tiers 1–5:**
  - **Tier 1:** First fight vs. **Classmate NPC** + Memory Fragment #1.
  - **Tiers 2–3:** Execution event & courtyard death battle.
  - **Tier 4:** **Class Monitor** semi-boss & Division Reps (badge collection + reacts to your Tier 1 choice) + Memory Fragment #2.
  - **Tier 5:** **Tuitions** (Teacher 1 Peace / Teacher 2 Poison paths + Tuition Instructor bout).

## Controls
| Action | Key |
| :--- | :--- |
| Move Left / Right | `A` / `D` (or Arrow Keys) |
| Jump | `W` / `Space` |
| Dash | `Shift` |
| Light Attack | `J` |
| Heavy Attack | `K` |
| Launcher / Air Slam | `U` |
| Block / Perfect Parry | `L` |
| Interact | `E` |
| Offer Mercy | `M` |

## Running the Project
1. Open **Godot 4.7+** and import `project.godot`.
2. Press **F5** to launch `scenes/main.tscn`.

See [GDD.md](GDD.md) for the full 10-Tier game design document and [assets/README.md](assets/README.md) for pixel-art specs.

## License
- **Code** (`*.gd`, `*.tscn`, `project.godot`): [MIT License](LICENSE)
- **Assets & Story** (`assets/`, `GDD.md`): [All Rights Reserved](LICENSE-ASSETS)
