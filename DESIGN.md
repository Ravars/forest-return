# Forest Return — UI & HUD Design System (`DESIGN.md`)

> **Aesthetic:** *Dystopic Solarpunk — "Overgrown Inked Industrial"*  
> **Source of Truth:** `EnemyArtAndCombatBible.md` · `PlayerTankBible.md` · `ideia.md`  
> **UX Benchmarks:** *Hades* (perimeter clarity, boon stack, dialogue, ceremony banners) · *Curse of the Dead Gods* (world-space stamina pips, live cost preview, branching map, Nemesis card)  
> **Target Engine:** Godot 4 (`CanvasLayer`, `Control`, `Theme`, `StyleBoxFlat`, `NinePatchRect`, `CanvasItem` shaders)

---

## 1. Visual Philosophy & Material Grammar

Every UI surface tells the same story as the 3D world: **living nature growing through decaying, stenciled industrial machinery.**

1. **Bold Dark Ink Outlines:** Every panel, frame, gauge, button, and icon uses crisp dark-ink outlines (`#141210`–`#1B1E1A`, `2px–3px` outer border, `1px` inner seam) matching *Hell Clock* and our 3D character shading.
2. **Dead Metal vs. Living Glass:**
   - **Static Chrome (Panels, Frames, Tabs):** Weathered dark iron, chipped olive/ochre enamel, riveted brass corner brackets, subtle diagonal hazard stripes, and stenciled micro-codes (`FL-01`, `UNIT-04`, `BIO-LOCK`, `ROOT`).
   - **Dynamic Data (Bars, Meters, Slots):** Pressed **glass tubes & flasks** filled with glowing translucent bio-fluid (emerald sap, spirit cyan, amber fuel, or danger crimson) with subtle meniscus/specular highlights.
   - **Organic Overgrowth (Active / Positive / Hub):** Small sprouting leaf sprigs, creeping moss corners, and glowing spores frame unlocked skills, freed-plant boons, and Rat Society warm-lantern menus.
3. **Rule of Non-Interference (HUD vs. Combat VFX):** Never use enemy danger telegraph hues (`#FF2A5F` unblockable, `#FF4D00` furnace, `#AEE81E` acid puddle) as passive UI decoration. Reserve them strictly for **active warnings, low-HP alerts, and boss/enemy danger bars**.

---

## 2. Design Tokens (Color System)

### 2.1 Core UI Surface & Ink Tokens
| Token | Hex | Usage |
| :--- | :--- | :--- |
| `--ink-outline` | `#141210` | Primary outer ink stroke on all panels, bars, icons, buttons |
| `--ink-seam` | `#1B1E1A` | Inner recessed dividers, slot bezels, secondary linework |
| `--surface-obsidian` | `#1A1D19` | Primary combat HUD track & dark modal backdrop (`88%–94%` alpha) |
| `--surface-iron` | `#2B2E29` | Elevated riveted panel fill, list row base, card surface |
| `--surface-enamel` | `#3A3D34` | Hover/inactive button fill, tab track, tooltip body |
| `--surface-parchment` | `#D8CEB6` | **Inverted reading surface** (Dialogue slabs, Codex/Journal pages, Area Map) |
| `--surface-parchment-ink` | `#1E1B16` | Body text on light parchment surfaces (WCAG > 11:1) |
| `--text-primary` | `#F0EAD6` | Warm off-white primary text on dark iron/obsidian |
| `--text-secondary` | `#B5B09B` | Muted bone-olive subtitles, flavor text, inactive tabs |
| `--text-disabled` | `#666458` | Unaffordable costs, locked slots, unavailable actions |

### 2.2 Semantic & Currency Accents
| Token | Hex | Glow / Highlight | Meaning |
| :--- | :--- | :--- | :--- |
| `--accent-lantern` | `#E89B3C` | `#FFD27D` | **Hub Warmth, Selection Focus, Active Cursor, Rat Society** |
| `--accent-scrap` | `#C88A2E` | `#E8A848` | **Scrap** currency (Blacksmith Rat / mechanical salvage) |
| `--accent-seed` | `#4DFFBE` | `#A6FFE0` | **Seeds** currency (Shaman Rat / Freed Plant meta-resource) |
| `--accent-vital-hp` | `#4DFF33` | `#B8FF9E` | **Player Health** (living sap-emerald tube; flips crimson `< 30%`) |
| `--accent-spirit-cyan` | `#66FFF0` | `#FFFFFF` | **Special / Charged Heavy / Dash Stamina Pips** |
| `--accent-mask-eye` | `#D9FF26` | `#FFFFA6` | **Active Mask / Form Indicator / Player Focus Signifier** |
| `--accent-danger-hp` | `#D91E41` | `#FF6B8B` | **Low-HP Danger State, Enemy & Boss Health Bars, Damage Ghost** |
| `--accent-armor-break` | `#FFE14D` | `#40C4FF` | **Enemy Shield / Stagger / Glass-Break Cracks** |
| `--accent-brass` | `#B8924A` | `#E5B526` | **Framing Borders, Corner Rivets, Keystones, Elite Badges** |
| `--accent-rust` | `#8C3B2B` | `#C46529` | **Destructive Actions (`Quit`, `Abandon`, `Salvage`), Floor 1 trim** |

### 2.3 Vertical Floor Theme Overrides (Subtle UI Frame Tinting)
Like *Hades* and *Curse of the Dead Gods*, keep 90% of the UI neutral obsidian/ink so readability never drops — tint only corner brackets, header stenciling, and ambient rim glows per floor:
- **Hub (Rat Society):** Warm Lantern Amber (`#E89B3C`) + Wood Brown (`#5C4028`)
- **Floor 1 (The Trashbin):** Rusted Iron (`#8C3B2B`) + Weathered Ochre (`#C88A2E`) + Dirty Olive (`#35332A`)
- **Floor 2 (Hydroponics Labs):** Lab Slate-Blue (`#3E5C76`) + Worn Brass (`#B8924A`) + Hydro Cyan (`#29D9E8`)
- **Floor 3 (Sovereign Conservatory):** Ceramic White (`#E8E6DF`) + Sunflower Gold (`#E5B526`) + Bio-Mint (`#4DFFBE`)

### 2.4 Upgrade / Boon Rarity Tiers (Plant Liberation & Masks)
| Rarity | Label | Primary Hex | Border / Glow |
| :--- | :--- | :--- | :--- |
| Common | `SPROUT` | `#C9D1BC` | `#7A856D` |
| Rare | `BLOOM` | `#3FD4E8` | `#1C8AA8` |
| Epic | `CANOPY` | `#B26BFF` | `#6E35B8` |
| Synergy / Duo | `SYMBIOSIS` | `#4DFFBE` | `#E5B526` |
| Corrupted / Risk | `BLIGHT` | `#FF2A5F` | `#8F1414` |

---

## 3. Typography System

- **Display / Headers / Banners / Boss Names:** Bold condensed industrial-stencil or chiseled serif-slab (e.g., *Oswald Bold*, *Rajdhani Bold*, or *Chakra Petch Bold* for solarpunk-industrial punch; uppercase with `+0.08em` to `+0.16em` tracking on banners).
- **Body / Tooltips / Dialogue:** Crisp humanist sans-serif (*Inter*, *Source Sans 3*, or *Nunito Sans*) for instant combat/modal legibility.
- **Numeric Readouts (HP, Damage, Scrap, Seeds, Timers):** Tabular lining numerals (`tnum`) in a tight condensed sans/mono (*JetBrains Mono* or *Chakra Petch SemiBold*) so numbers never jitter when ticking.

### Type Scale (Base `1920x1080` Canvas)
| Role | Size | Weight | Tracking | Example |
| :--- | :--- | :--- | :--- | :--- |
| Ceremony Banner | `54px` | Bold | `+0.14em` | `CHAMBER CLEARED` · `REABSORBED` |
| Modal Title | `34px` | Bold | `+0.10em` | `SHAMAN RAT` · `PLANT LIBERATED` |
| Card Title / Boss Name | `24px` | Bold | `+0.06em` | `THE HARVESTER` · `ROOT-SLAM` |
| HUD Primary Readout | `22px` | SemiBold | `0.02em` | `85 / 120` · `1,420` |
| Body / Description | `18px` | Regular | `0` | *Shatters enemy glass domes on release.* |
| Micro Label / Stencil | `13px` | Bold | `+0.12em` | `FL-01 · LV.2 · SPACE` |

---

## 4. Spacing, Shape & Framing Tokens

- **Base Grid Unit:** `8px` (`4px` micro, `8px` tight, `12px` inner, `16px` standard, `24px` section, `32px` screen safe margin).
- **Screen Safe Margins (1080p):** `40px` horizontal, `32px` vertical.
- **Corner Geometry (Industrial Chamfer):** Prefer **45° chamfered corners** (`6px–10px` cut) over bubbly pill rounds — achieved cleanly in Godot via `NinePatchRect` frames or custom `StyleBox` / clipped polygon textures.
- **Border Weights:**
  - Outer ink stroke: `2px` (`3px` on modals & boss bar) in `#141210`.
  - Inner brass/highlight rim: `1px` inset in `#B8924A` (or `--accent-lantern` on focused items).
- **Glass Tube Highlight:** Subtle top `2px` white specular strip (`#FFFFFF` at `18%` alpha) inside filled gauges.

---

## 5. Core Component Recipes (Godot 4 Mapping)

| UI Component | Visual Style | Godot 4 Node Strategy |
| :--- | :--- | :--- |
| **Modal Slate** | Dark iron (`#2B2E29`), `3px` ink edge, riveted brass corner brackets, optional vine corner decal | `NinePatchRect` + `MarginContainer` + `VBoxContainer` |
| **Primary Glass Gauge** | Pressed glass tube with fluid fill, white damage-ghost trail, top specular sheen, numeric overlay | `TextureProgressBar` (or dual `ProgressBar` for ghost trail) + `CanvasItem` meniscus/pulse shader |
| **Diamond Boon Socket** | 45° rotated chamfered frame, colored rarity rim, icon centered, `Lv.X` badge tucked bottom-right | Reusable `scenes/ui/components/boon_socket.tscn` |
| **World-Space Stamina Pips** | Tight 3–4 pip arc directly beneath the player character (`#66FFF0` ready, dark `#7A1C1C` outline depleted) | Projected `Control` in HUD `CanvasLayer` using `camera.unproject_position()` |
| **Dialogue Slab** | Inverted warm parchment (`#D8CEB6`) slightly tilted `-1.5°`, dark ink body, angled dark nameplate top-left | `PanelContainer` (`rotation_degrees = -1.5`) + overlapping `TextureRect` portrait bottom-left |
| **Focus / Selected State** | Crisp `#E89B3C` lantern glow border + slight `1.03×` scale bounce + subtle directional chevron (`>`) | Godot `Theme` `focus` stylebox + `Tween` scale pulse (`0.12s` ease-out) |
| **Live Cost Preview** | Hovered upgrade/trade highlights projected HP/Scrap/Seed delta directly inside the persistent HUD bar | Signal `offering_hovered(cost_dict)` -> `hud.preview_delta(cost_dict)` |

---

## 6. Accessibility & Readability Rules

1. **Contrast Minimum:** `≥ 4.5:1` for all readable UI text; `≥ 3:1` for icons and active gauge fills against tracks.
2. **Color + Shape Redundancy:** Every resource, room reward, and status uses a **unique silhouette** (Gear = Scrap, Sprout-Pod = Seed, Broken Shield = Armor-Break, Crack = Glass-Break).
3. **Reduced Motion / Flash Toggle:** Offer an option in Settings to disable screen-edge low-HP pulse and hit-flash vignettes.
4. **Full Controller + Mouse Parity:** Every modal configures `focus_neighbor` links, shows clear contextual glyph badges (`[A]/[E]`, `[X]/[RMB]`, `[B]/[Esc]`), and remembers last focused item.
