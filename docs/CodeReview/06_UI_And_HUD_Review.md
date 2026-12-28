# 06 — UI, HUD, Theme & Mobile Controls Architectural Review

**Phase:** Phase 2A — UI, HUD, Theme & Mobile Controls  
**Status:** Reviewed  
**Project:** `forest-return/` (Godot `4.7.2`, `GL Compatibility`, `Jolt Physics`)  
**Scope:** `forest-return/DESIGN.md`, `forest-return/resources/ui/*`, `forest-return/scripts/ui/*`, and `forest-return/scenes/ui/*` (excluding Phase 1-reviewed `GameUIController` wiring and QA debug overlays `DevToolsOverlay`, `PowerTestPanel`, `AudioAuditPanel`, `StoryPanel`, except at their UI/theme boundaries).

---

## 1. Scope & Reviewed Inventory

| Domain | Verified Path | Inventory Summary |
| :--- | :--- | :--- |
| **Design System & Theme** | `forest-return/DESIGN.md`, `forest-return/resources/ui/` | `DESIGN.md`, `ui_tokens.gd` (`UITokens`), `ink_plate.gd` (`InkPlate`), `sap_gauge.gdshader`, `forest_return_theme.tres`, and 4 font resources (`fonts/{bold,label,text,title}.tres`) |
| **UI Screens** | `forest-return/scripts/ui/screens/` (10 `.gd`), `forest-return/scenes/ui/screens/` (9 `.tscn`) + `scenes/ui/ui_showcase.tscn` | `HudScreen`, `BoonLiberationScreen`, `RatTradeScreen`, `PauseMenu`, `ReabsorbedSummaryScreen`, `SettingsPanel`, `CoopLobbyScreen`, `LoadingScreen`, `StoryScreen`, `UIShowcase` |
| **UI Components** | `forest-return/scripts/ui/components/` (9 `.gd`), `forest-return/scenes/ui/components/` (11 `.tscn`) | `AbilitySlot`, `BoonChoiceCard`, `BoonSocket`, `CeremonyBanner`, `CurrencyCounter`, `FormSelectButton`, `GlassGauge`, `PromptPill`, `TradeOfferingCard` (+ scene-only `key_cap.tscn`, `power_row.tscn`) |
| **Mobile Touch Controls** | `forest-return/scripts/ui/mobile/` (3 `.gd`), `forest-return/scenes/ui/mobile_controls_overlay.tscn` | `MobileControlsOverlay`, `TouchActionButton`, `MobileVirtualJoystick` |
| **Root UI Hosts (Boundary)** | `forest-return/scripts/ui/` (6 root `.gd`), `forest-return/scenes/ui/` (5 root `.tscn`) | `GameUIController`, `CoopDisconnectOverlay`, `DevToolsOverlay`, `PowerTestPanel`, `AudioAuditPanel`, `StoryPanel` (boundaries reviewed in Phase 1 `03_` & `04_`) |

---

## 2. Architectural Structure & Scene/Script Boundaries

### 2.1 Theme & Visual Token Layer (`DESIGN.md`, `UITokens`, `InkPlate`)
The UI presentation system is cleanly anchored on a 1920×1080 edge-anchored canvas and a three-part design system:
1. **Procedural Leaf-Cut `StyleBox` (`InkPlate` in `resources/ui/ink_plate.gd`):** A `@tool` `StyleBox` subclass using `RenderingServer.canvas_item_add_polygon` / `add_polyline` to render nicked-and-rounded leaf frames with vertical gradients, ink edges, optional selection halos (`glow`), and leaf veins (`veins`).
2. **Design Tokens (`UITokens` in `resources/ui/ui_tokens.gd`):** Static palette constants, rarity lookup tables (`RARITY_DATA`), spacing grid constants (`SPACE_*`), font preloads, `portrait(id)` loader, `as_name()`, and factory helpers (`make_panel_style`, `make_bar_style`).
3. **Generated Theme (`resources/ui/forest_return_theme.tres`):** Built externally by `ClaudeModels/Source/ui_kit/build_theme.gd` (referenced in `DESIGN.md`), defining semantic `theme_type_variation` styles (`TitleLabel`, `HeadingLabel`, `NameLabel`, `BodyLabel`, `BoldLabel`, `NumberLabel`, `MicroLabel`, `PrimaryButton`, `DangerButton`, `CardButton`, `MenuButton2`, `HudPlate`, `Parchment`, `KeyCap`, `PortraitFrame`).

### 2.2 Screen Layering & Pause Ownership (`CanvasLayer` Stack)
Gameplay UI screens are hosted inside `scenes/ui/game_ui.tscn` (`GameUIController`) or instantiated on demand by flow coordinators (`RunRewardFlow`, `RatServiceFlow`, `StoryDirector`, `PerformanceDirector`, `CoopSessionManager`):
- **HUD (`HudScreen`):** Always-visible edge-anchored `CanvasLayer` with `GlassGauge` (P1/P2/Boss), `AbilitySlot`s, `BoonSocket` grid, `CurrencyCounter`s, `PromptPill`, `CeremonyBanner`, and custom `_draw()` diamond pips (`_dash_pips`, `_room_buds`).
- **Touch Overlay (`MobileControlsOverlay`, `layer = 35`):** Android-only (or forced-preview) virtual joystick + 4 combat buttons + DevTools button. Calls `HudScreen.set_mobile_layout(true)` via `GameUIController` to shift health/money to the top corners when thumbs occupy the bottom corners.
- **Modal Choice / Pause Screens:** `RatTradeScreen` (`layer = 45`, owned by `RatServiceFlow`), `BoonLiberationScreen` (owned by `RunRewardFlow`), `StoryScreen` (owned by `StoryDirector`), `PauseMenu` (`PROCESS_MODE_ALWAYS`, hosting `SettingsPanel`), `ReabsorbedSummaryScreen`, `CoopDisconnectOverlay`, and `LoadingScreen` (hosted on `PerformanceDirector`).
- **Standalone Utility / Lobby Screens:** `CoopLobbyScreen` (`Control`, navigated from `PlaytestMainMenu`) and `UIShowcase` (`scenes/ui/ui_showcase.tscn`, 1–4 key switcher for visual iteration).

### 2.3 Component Composition Model
Reusable widgets under `scripts/ui/components/` are self-contained `Control`/`Button` scenes driven by `@export` properties with setter-triggered `_refresh()` and `configure(data: Dictionary)` methods:
- **`GlassGauge`:** Duplicates its `ShaderMaterial` (`resources/ui/sap_gauge.gdshader`) in `_ready()` for per-instance lagging damage ghost, flash, danger boil, and boss `phase_ticks` notches.
- **`AbilitySlot`:** Combines an `InkPlate`, icon, radial cooldown wedge (`_draw_shade()`), charge buds (`_draw_buds()`), and ready-celebration tween.
- **`BoonChoiceCard` & `TradeOfferingCard`:** `Button` subclasses emitting `*_hovered` and `*_selected` signals for unified mouse, keyboard, joypad, and touch flows.

---

## 3. Key Components

| Component (`class_name`) | Path | Base Class | Responsibility |
| :--- | :--- | :--- | :--- |
| `UITokens` | `resources/ui/ui_tokens.gd` | `RefCounted` | Palette, rarity metadata, spacing constants, fonts, portrait loader, and `InkPlate`/`StyleBoxFlat` builders. |
| `InkPlate` | `resources/ui/ink_plate.gd` | `StyleBox` | Procedural leaf-cut panel/button/card renderer with ink border, gradient fill, glow halo, and veins. |
| `HudScreen` | `scripts/ui/screens/hud_screen.gd` | `CanvasLayer` | Live combat HUD (P1/P2 HP, boss HP + guard counters, abilities, dash pips, powers, charms, currency, room progress, mobile layout). |
| `BoonLiberationScreen` | `scripts/ui/screens/boon_liberation_screen.gd` | `CanvasLayer` | 3-card boon picker with `INPUT_GUARD = 0.45s`, `1`/`2`/`3` hotkeys, owned-power socket strip, and focus wrapping. |
| `RatTradeScreen` | `scripts/ui/screens/rat_trade_screen.gd` | `CanvasLayer` | Hideout shop/rest/trade UI with touch two-step confirm (`_touch`), detail pane, currency cost preview, and rest fade tween. |
| `PauseMenu` | `scripts/ui/screens/pause_menu.gd` | `CanvasLayer` | `PROCESS_MODE_ALWAYS` pause menu showing active build (`RunPowers` + `RunCharms` + `RunStats`), `SettingsPanel`, and double-confirm quit/leave. |
| `ReabsorbedSummaryScreen` | `scripts/ui/screens/reabsorbed_summary_screen.gd` | `CanvasLayer` | Run-end summary showing nemesis portrait/damage, `RunStats` ledger, and collected powers. |
| `SettingsPanel` | `scripts/ui/screens/settings_panel.gd` | `PanelContainer` | Shared audio/shake/fullscreen/touch-scale settings panel embedded in both `PauseMenu` and `PlaytestMainMenu`. |
| `CoopLobbyScreen` | `scripts/ui/screens/coop_lobby_screen.gd` | `Control` | 1P/2P device assignment, Press-to-Join, live input diagnostics, disconnect simulator, and floor launch buttons. |
| `LoadingScreen` | `scripts/ui/screens/loading_screen.gd` | `CanvasLayer` | Scene-transition progress bar (`GlassGauge`), destination title (`PLACES`), and random gameplay tips. |
| `StoryScreen` | `scripts/ui/screens/story_screen.gd` | `CanvasLayer` | Typewriter dialogue overlay with `INPUT_GUARD`, `StoryCast` portrait/name resolution, and advance/skip controls. |
| `MobileControlsOverlay` | `scripts/ui/mobile/mobile_controls_overlay.gd` | `CanvasLayer` | Multi-touch virtual joystick + 4 combat buttons, runtime scaling (`0.70`–`1.50`), pause input-reset, and talk-prompt swap. |
| `TouchActionButton` / `MobileVirtualJoystick` | `scripts/ui/mobile/{touch_action_button,virtual_joystick}.gd` | `Control` | Multi-touch finger-ID-tracked button (with radial cooldown shade) and analog virtual stick with mouse-testing fallback. |

---

## 4. Cross-Module Dependencies & Data/Signal Flow

```text
GameUIController (scene host)
  ├── HudScreen ◄── PlayerTank (health_changed, _special_cooldown_remaining, get_dash_pips)
  │     ├── polls RunPowers (revision, scrap, seeds, charms) & HubGarden (scrap, seeds)
  │     ├── reads FormSelectButton.PORTRAITS & RunCharms.INFO
  │     └── concrete boss helpers: bind_centipede / bind_sovereign / bind_oasis
  ├── MobileControlsOverlay ──► PlayerTank.input_controller (virtual move/actions, interact_ready)
  │     ├── reads PlayerTank._special_cooldown_remaining & HudScreen.ICON_HAMMER/ICON_SLAM
  │     └── persists scale to user://temp_config.cfg (separate from GameSettings)
  ├── PauseMenu ──► SettingsPanel ──► GameSettings (user://settings.cfg) + MobileControlsOverlay
  │     └── reads CoopPlayerSpawner, RunPowers, RunCharms, RunStats
  ├── ReabsorbedSummaryScreen ──► CoopPlayerSpawner, RunPowers, RunStats, UITokens.portrait()
  └── Flow-owned screens:
        ├── RunRewardFlow ──► BoonLiberationScreen ──► PowerData / RunRewards.INFO
        ├── RatServiceFlow ──► RatTradeScreen ──► RatDeal / RunPowers / PlayerTank
        └── StoryDirector ──► StoryScreen ──► StoryCast / PlayerInputController.shows_joypad_hints()
```

---

## 5. High-Level Issues, Coupling Smells & Architectural Risks

### 5.1 UI Reading Private `PlayerTank` Fields & Frame-Polling Static Stores
- **Evidence:** Both `HudScreen._process()` (`scripts/ui/screens/hud_screen.gd:101`) and `MobileControlsOverlay._process()` (`scripts/ui/mobile/mobile_controls_overlay.gd:74`) read `_bound_player._special_cooldown_remaining` / `_player._special_cooldown_remaining` directly. In addition, `HudScreen._process()` polls `RunPowers.revision`, `RunPowers.scrap`, `RunPowers.seeds`, `HubGarden.scrap`, and `HubGarden.seeds` every frame.
- **Risk:** Encapsulation leak on `PlayerTank`'s cooldown internals; any refactor of player cooldown representation breaks both HUD and mobile controls.

### 5.2 Concrete Boss & Form-Portrait Coupling in `HudScreen`
- **Evidence:** Even after Phase 1 introduced `BossArenaController`, `HudScreen` (`scripts/ui/screens/hud_screen.gd:206-226`) still defines `bind_centipede(boss: ConduitCentipedeBoss)`, `bind_sovereign(boss: SovereignGlasshouseBoss)`, and `bind_oasis(boss: OasisEngineBoss)` directly importing concrete boss classes. Likewise, `HudScreen.bind_player()` and `bind_second_player()` read `FormSelectButton.PORTRAITS` (`scripts/ui/components/form_select_button.gd:7`) rather than a canonical portrait field on `PlayerForms` or `PlayerStats`.
- **Risk:** `HudScreen` couples upward into 3 specific enemy boss scripts and sideways into a title-screen button component.

### 5.3 Mobile Controls Icon-Assignment Bug & Split Config Persistence
- **Evidence:**
  - In `MobileControlsOverlay.bind_player()` (`scripts/ui/mobile/mobile_controls_overlay.gd:215`), `btn_attack.set_icon(player.stats.heavy_icon if player.stats.heavy_icon != null else HudScreen.ICON_HAMMER)` assigns `heavy_icon` to `btn_attack` (light attack) while leaving `btn_heavy`'s icon untouched.
  - `MobileControlsOverlay` (`mobile_controls_overlay.gd:13,167-177`) saves `mobile_controls/button_scale` to `user://temp_config.cfg`, separate from `GameSettings` (`user://settings.cfg`), splitting player preferences across two files.
- **Risk:** Incorrect form icon on touch controls (e.g., Rose/Stalker heavy icon shown on light attack) and fragmented settings persistence.

### 5.4 Edge-Case Bugs in `RatTradeScreen`, `StoryScreen`, and `CoopLobbyScreen`
- **Evidence:**
  - `RatTradeScreen.show_deals()` (`scripts/ui/screens/rat_trade_screen.gd:75-78`) runs `keep = clampi(keep, 0, deals.size() - 1)` and indexes `_cards[keep]` unconditionally; if `deals` is empty (`deals.size() == 0`), `keep` becomes `-1`, indexing the wrong card or crashing when `_cards` is empty.
  - `StoryScreen._unhandled_input()` (`scripts/ui/screens/story_screen.gd:85`) calls `get_viewport().set_input_as_handled()` unconditionally on *every* unhandled event while visible (including unrelated keys/mouse events), blocking debug overlays or other listeners during dialogue.
  - `CoopLobbyScreen` (`scripts/ui/screens/coop_lobby_screen.gd:10-15,52`) omits Floor 4 (`floor4_run.tscn`), resolves `BtnLaunchF3` inline instead of `@onready`, and uses `_input()` (rather than `_unhandled_input()`) for `KEY_SPACE`/`KEY_ENTER` Press-to-Join.
  - `TradeOfferingCard._refresh()` (`scripts/ui/components/trade_offering_card.gd:67-72`) calls `remove_theme_stylebox_override(&"normal")` inside `_resting()` only to immediately re-apply the fetched stylebox via `add_theme_stylebox_override(&"normal", ...)`.

### 5.5 `DESIGN.md` vs. Implementation Drift
- **Evidence:**
  - `UITokens.FloorTheme` (`resources/ui/ui_tokens.gd:40-45`) stops at `FLOOR_3_CONSERVATORY` (missing `FLOOR_4_FALSE_DESERT`), while `HudScreen.FLOOR_NAMES` and `LoadingScreen.PLACES` already include Floor 4 (`The False Desert` / `The Oasis Engine`).
  - `DESIGN.md` specifies *"Set `theme_type_variation` instead of overriding colours"*, yet `AbilitySlot`, `BoonChoiceCard`, `TradeOfferingCard`, `HudScreen`, and `DevToolsOverlay` allocate runtime `InkPlate` overrides and call `add_theme_color_override` / `add_theme_font_size_override` inline.
  - `PauseMenu._add_row()` and `ReabsorbedSummaryScreen._fill()` call `preload(...)` inline inside functions/loops and `queue_free()` + recreate rows on every open instead of hoisting `const` preloads.

---

## 6. Follow-Up Recommendations (Architectural Only)

1. **Expose Public Cooldown API on `PlayerTank` & Generic Guard Counter on `HudScreen`:** Add `get_special_cooldown_remaining() -> float` on `PlayerTank` for `HudScreen` and `MobileControlsOverlay`, and replace `HudScreen.bind_centipede`/`bind_sovereign`/`bind_oasis` with a generic `HudScreen.bind_boss_guard(boss, signal, format_str, count_callable, total)` called by each `BossArenaController.bind_hud()`.
2. **Consolidate Portraits & Settings Persistence:** Move `FormSelectButton.PORTRAITS` onto `PlayerForms` (or `PlayerStats.portrait_id`) and move `mobile_controls/button_scale` into `GameSettings` (`user://settings.cfg`), retiring `user://temp_config.cfg`.
3. **Fix Concrete UI Bugs:** Fix `MobileControlsOverlay.bind_player()` icon assignment (`btn_heavy` vs `btn_attack`), guard `RatTradeScreen.show_deals()` against empty `deals`, scope `StoryScreen._unhandled_input()`'s `set_input_as_handled()` to handled input actions, and add `FLOOR_4_FALSE_DESERT` to `UITokens.FloorTheme` + Floor 4 launch to `CoopLobbyScreen`.
