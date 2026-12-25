# School Fight — Game Design Document (GDD)

> **Working Title:** School Fight  
> **Genre:** Real-Time 2D Side-Scrolling Pixel Brawler / Action-RPG  
> **Engine:** Godot 4 (2D, Pixel-Art Pipeline)  
> **Influences:** Manhwa / Manga / Anime battle-academy stories + *Undertale* moral consequence system  

---

## 1. High Concept

A student with amenisia enters the school , he is taught and trinedin te ways of solder
 
Every defeated opponent presents a permanent choice: **SPARE** or **KILL**. Your decisions ripple across all **10 Tiers**, reshaping who survives, who trains or romances you, which organizations want you, and how the story ends.

its a one day death battle

---

## 2. World & Premise

- **The Academy:** Not an ordinary school—backed by corporate/organizational sponsors that treat students as future assets and enforcers.
- **Death battle** till tier 4 you spare , its surivival of the fittest from tier 4
- **Tiers (Levels 1–10):** Progression is structured into **10 Ranked Tiers** rather than literal school years. Climbing tiers unlocks new zones, systems, and higher-ranked fighters.
- **The Amnesia Mystery:** The MC forgot most of his childhood. Mc recovers its memroies after tier 4 , now is going to stop his sister (cuz that his family)
- 

---

## 3. Core Characters

| Character | Role | Relationship / Notes |
| :--- | :--- | :--- |
| **MC (Protagonist)** | Playable fighter | Lost childhood memories; neutral/distant from both sisters; recovers memories through fights & growth. |
| **2nd Sister** | Tier 7 Opponent | Neutral, less powerful than Big Sister. Distant from MC. Major fight in Tier 7.Can be use to buy and selling information  |
| **First Opponent (NPC)** | Tier 1 Opponent | Academy classmate who challenges the MC in his first classroom fight. |
| **Big Sister** | Top Prodigy | Possesses vast fighting knowledge and top-tier skill. Distant/neutral toward MC; endgame benchmark. |
| **Primary Friends** | Act 1 Allies | Small friend group in Tiers 1–4. One friend is **executed** for going against the school. |
| **Class Monitor/representatives** | Act 1 Semi-Boss | Enforcer of Tier 1–4 order; major mid-Act 1 skill check.Alo you need to figth other representatives of thier class(3 div) to get their badge |
| **Teachers** | Tier 5+ Mentors | Canon fighters unlocked in Tier 5 via **Tuitions** (practice rounds). |
| **Teacher 1** | Path 1 | tells you can choose path of peace and let your oppent survive.Going against the norms |
| **Teacher 2** | Path 2 | tells you to become one they want you to  be , it takes a posion to cut down the posion |
| **friend 1** | childhood friend | mc doesn't time with him and little later he got executed |
| **friend 2** | 2nd childhood friend | mcs rival and over all interactive npc , will fight you here n there like blue in pokemon firered |
| **tution teacher** | practice place | teacher that helps you in overall , a strong and cool teacher with charisma of respect |


### 4.2 The Spare vs. Kill System
- **SPARE (Live):**
  - Opponent survives and may reappear in later Tiers (as an ally, tuition partner, tournament rival, or romance/story thread).
  - Unlocks mercy-aligned dialogue, relationships, and specific organizational offers.
- **KILL:**
  - Opponent is permanently removed from the run.
  - Shifts the school's atmosphere, alters teacher/romance reactions, locks out dead characters' arcs, and opens ruthless/dark organizational paths.
- **Mixed Runs:** The game tracks individual choices + overall lethality to drive branching endings.

---

## 5. Progression Roadmap (10 Tiers / 3 Acts)

### Act 1: Primary (Tiers 1–4)
- **Tier 1:** MC arrives at the school, learns the #1 rule, reaches his class, and classroom teacher shows you basic combat **spare** **kill**(wins, then chooses Spare or Kill).
- **Tiers 2–3:** MC forms a small circle of friends. One friend rebels against the school and is **executed**, triggering a **death-battle** atmosphere across the school.
- **Tier 4:** **Class Monitor** semi-boss fight.

### Act 2: Highschool (Tiers 5–8)
- **Tier 5:** **Death battle began** - you start to fight your opponents 1 by 1 or in hournds 
- **Tier 5:** **Tuitions unlock** — practice rounds with canon **Teachers** to learn new techniques/upgrades.
- **Tier 6:** **Tournament Arc** — strong opponents gather; MC can challenge them to sow case his strengths.
- **Tier 6:** **battle continues** — strong opponents gather; MC can challenge them to sow case his strengths.
- **Tier 7:** **Romance begins** and the **2nd Sister** fight takes place (shaped by prior Spare/Kill history and surviving cast).
- **Tier 8:** **Romance ends**. Remaining students are selected for the endgame. Player faces a major branch: **do nothing and get out** (early opt-out route/ending) or push onward.

### Act 3: Coming of Age (Tiers 9–10)
- **Tier 9:** **Principal** unlocks for interaction. MC chooses what **job / organization** path he wants to pursue.Also explains why  and how this school  to begin
- **Tier 10:** **Final Round — Top Rankings** showdown (climax of the climb, Big Sister / #1 contention, and final ending based on cumulative Spare/Kill choices).

---

## 6. Art & Technical Spec (Godot 4)

- **Base Resolution:** `480 × 270` (scales cleanly `4×` to `1920 × 1080` and `2.67×` / integer-friendly in Godot).
- **Texture Filter:** `Nearest` (crisp pixel art, no blurry filtering).
- **Pixel Snap:** Enabled (`rendering/2d/snap/snap_2d_transforms_to_pixel = true`).
- **Recommended Sprite Guidelines:**
  - Fighter sprites: ~`32×48` or `48×48` px frame size (consistent anchor at feet).
  - Tilemap / Props: `16×16` px grid.
  - Export format: PNG sprite sheets (horizontal strips per animation: `idle`, `run`, `jump`, `attack_light`, `attack_heavy`, `hurt`, `downed`, `ko`).

---

## 7. Immediate Milestone: Tier 1 Vertical Slice

Before building Tiers 2–10, validate the core loop with one playable slice:
1. **Stage:** School Entrance → Classroom Arena (1 side-scrolling corridor).
2. **Player:** Move, jump, dash, light/heavy attack, block/parry, HP/Stamina HUD.
3. **First Opponent:** **Classmate NPC** with basic AI (approach, telegraph attack, recover, downed state).
4. **Morality Hook:** **SPARE / KILL** prompt on defeat + saved run flag (`GameState.record_choice(...)`).
5. **Memory Flash:** 1 short post-fight memory trigger.
