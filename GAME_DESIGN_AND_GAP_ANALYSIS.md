# TCG Factory — Incremental Game Design, Walkthrough & Prototype Gap Analysis

## 1. Research Synthesis: What Makes Modern Incrementals Work

Based on both active-incremental hits (*Nodebuster*, *Digseum*, *The Gnorp Apologue*) and **physical/absurdist 3D tactile incrementals** (*Find The Needle* / *Hay! One Billion!*, *CRACK* giant egg, *50 Trillion Grains Of Sand*, potato-peeling sims), plus open-source Godot incremental architectures ([Godot-Incremental-Game-Guide](https://github.com/Sasani-Likes-Penguins/Godot-Incremental-Game-Guide), [amurito/godot-idle-game](https://github.com/amurito/godot-idle-game), [TinyTakinTeller/GodotProjectZero](https://github.com/TinyTakinTeller/GodotProjectZero)):

### Core Design Pillars
1. **Finite, High-Density Arc (2–4 Hours):** Modern Steam incrementals avoid endless 500-hour spreadsheet bloat. They play like a compressed roguelike with a clear start, mid-game escalation, climax, and finale.
2. **Tactile Physical Friction -> Explosive Automation Relief:** Like peeling a potato or digging through sand with a spoon, minute 0 must feel *physical* and slightly demanding (drawing every card, cutting every strip, trimming every 3D corner). When the first machine takes that labor over, the contrast creates the signature dopamine hit.
3. **Needle-in-a-Haystack Tension (*Find The Needle* / *Hay! One Billion!*):** Unpredictable rare jackpots (*Ghost Rare*, *Gold-Print*, *1-of-1 Error*) hidden inside normal batches give every sheet and pack lottery-style excitement.
4. **Visible 3D World Accumulation (*50 Trillion Grains Of Sand*):** Work should physically transform the 3D space — framed cards mounting on the garage wall and growing pallets of booster boxes stacking up beside shipping.
5. **Reactive 3D Centerpiece (*CRACK*):** Instead of burying Prestige in a menu button, a physical **1-of-1 Master-Press / Vault Slab** in the room visibly charges up with every printed card until you pull the press for the Edition climax.
6. **Rule-Breaking Upgrades (Mutations > Flat +10%):** The best upgrades change *how* the game works—not just numbers:
   - Hand scissors -> **Basteltisch** (100% quality) -> **Drucktisch / Schneidetisch / Stanze** -> **Auto-Machines + Conveyors**
   - `Miscut-Sammler` (turns errors into 10x value)
   - `Druckbogen 3x3` (doubles/triples output per cycle)
   - `Set-Rotation` + `Booster-Tisch` (5 unique cards = `2.2x` set bonus)
4. **Economy & Pacing Curve:**
   - **Early Game (5–30s rule):** New purchase or unlock every 15–45 seconds.
   - **Exponential Cost Scaling:** $\text{Cost} = \text{Base} \times r^{\text{Level}}$ ($r \in [1.07, 1.38]$ depending on tier) paired with **multiplicative** value/speed scaling.
   - **Multi-Currency / Layering:** Cash (`€`) + Market Hype (`1.0x–8.0x`) + Orders/Quotas + Edition Stars (`★` Prestige).
5. **UI/UX & Persistence as Core Gameplay:**
   - Live telemetry (`€/min`, `Karten/min`, active order, next milestone).
   - Persistent `SaveManager` (`user://` JSON -> IndexedDB on Web) + **offline/background catch-up** when automated.
   - Crisp audio-visual feedback on every sub-step, cut accuracy, jam, and sale.

---

## 2. Ideal Game Walkthrough (Minute 0 -> Finale)

### Phase 1: Garagen-Bastler (0–4 Min) — *Pure 3D Handcraft*
- **Start:** Empty garage with Paper Rack, Shipping Crate, Bestell-Terminal, and Karten-Archiv.
- **Loop:** Grab `Rohbogen` -> Draw all 4 cards by hand in 3D -> Cut sheet into 2 strips -> Trim 4 outer margins & cut 4 real 3D corners per card (accuracy `0.58x`–`1.18x`) -> Sell for `~2.50–4.00 €` per sheet.
- **Goal:** Earn `12 €` for the **Basteltisch** (place & rotate anywhere in 3D).

### Phase 2: Handdruck-Studio (4–12 Min) — *Specialized Stations*
- **Unlock:** `Drucktisch` (`45 €`) -> `Schneidetisch` (`75 €`) -> `Stanz-Station` (`110 €`).
- **Loop:** Walk the U-shaped line. Roll ink, pull press plate, slice sheets, center strips on the die-cutter. Print accuracy & centering directly determine Mint vs. Miscut value.
- **Early Orders:** *Lokal-Turnier* (`+25 €`), *Erster Druck-Run* (`+40 €`), *Karten-Designer* (`+55 €`).

### Phase 3: Erste Automatisierung & Fließbänder (12–25 Min)
- **Unlock:** `Auto-Drucker` (`180 €`), `Auto-Schneider` (`240 €`), `Auto-Stanze` (`320 €`), plus **Fließbänder** (`65 €+`) linking `Regal -> Druck -> Schnitt -> Stanze -> Kiste`.
- **Friction Shift:** Machines run autonomously, but can **jam** or produce **misprints**. Player shifts from manual labor to clearing jams, buying calibration, and designing new cards in the **Karten-Archiv**.

### Phase 4: Qualität, Sets & Booster-Produktion (25–45 Min)
- **Unlock:** `Sortier-/QC-Tisch` (`420 €`), `Rare-Lizenz` (`350 €`), `Booster-Tisch` (`750 €`).
- **Loop:** Draw 5+ distinct card designs and toggle **Set-Rotation**. Route `Stanze -> QC -> Booster -> Kiste` so 5 unique cards seal into high-value Booster Packs (`2.2x` Set-Bonus).

### Phase 5: Holo-Manufaktur & Hype-Eskalation (45–75 Min)
- **Unlock:** `Druckbogen 3x3` (`650 €`), `Legendary` (`900 €`), `Holo-Veredler` (`1200 €`), `Booster-Foil` (`1600 €`), `Mythic` (`2400 €`).
- **Loop:** Market Hype (`up to 8.0x`) + Trend-Card bonuses + Marketing multiply full-line Booster & Holo output. Use **Bau-Modus `[B]`** to rearrange/replace/sell tables into an optimal factory floor.

### Phase 6: Edition / Prestige & 1-of-1 Finale (75+ Min)
- **Climax:** Launch **Edition #2+** (`120` cards sold or `1500 €`), keeping your entire **Karten-Archiv**, gaining `+25%` base Hype per edition, and spending **Edition-Sterne (`★`)** on permanent perks (*Startkapital*, *Kartenwert*, *Maschinen-Tempo*).

---

## 3. Prototype Audit & Gap Analysis (`tcg-factory`)

| System | Current State in `tcg-factory` | Gap / What Is Missing | Priority |
|---|---|---|---|
| **3D Handcraft & Corner Cutting** | Implemented in `craft_3d_rig.gd` (3D pencil, 3D scissors, 3D margins, 3D corner tips + notches). | Solid; could add subtle visual polish on late stations. | Done |
| **Core Production Chain** | 7 stations + conveyors + `[B]` Bau-Modus (move, replace, sell). | Solid physical loop. | Done |
| **Save / Load & Persistence** | Implemented (`user://tcg_factory_save.json` -> IndexedDB on Web) saving state, custom 16x16 art, table transforms, and conveyor links + Reset. | Done |
| **Offline / Background Progress** | Implemented (up to 4h catch-up when auto-line is active + return banner). | Done |
| **Production Telemetry (`€/min`)** | Implemented (rolling 30s `€/min` & `K/min` counter in HUD). | Done |
| **Market Trend / Multi-Card Hook** | Implemented (rotating `+35%` Trend-Karte every 90s when 2+ designs exist). | Done |
| **Milestone / Endgame Arc** | Implemented (7-stage Fabrik-Rang in HUD). | Done |
| **Rare Jackpot Prints (*Needle in Hay*)** | **Added:** Natural `1.5%`/card (`7.5%`/booster) roll for *Gold-Print*, *Ghost-Rare*, or *1-of-1 Fehldruck-Schatz* with fanfare & bonus cash. | Done |
| **Visible 3D Accumulation (*Sand/Pyramid*)** | **Added:** Framed cards on North wall (`WallGallery`) + growing shipping pallets & booster cartons (`ShippingPallets`) on the floor. | Done |
| **3D Master-Press Centerpiece (*CRACK*)** | **Added:** Physical `1-of-1 Master-Presse` slab in the garage that charges 0%->100% and triggers Edition Prestige when pressed. | Done |
| **Visual Skill-Tree Graph** | Flat list in Upgrades panel. | Group upgrades cleanly by tier/branch with clear unlock badges & next-milestone preview. | **Low/Med** |
