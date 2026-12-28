# Forest Return: UI and HUD element catalog

What exists and where. The look itself is described in [DESIGN.md](forest-return/DESIGN.md). To try the screens with sample
content, run `scenes/ui/ui_showcase.tscn` and press 1 to 4.

## Parts (`scenes/ui/components`, scripts of the same name in `scripts/ui/components`)
| Part | What it is |
| :-- | :-- |
| `GlassGauge` | Tube of moving sap (`resources/ui/sap_gauge.gdshader`). `set_values(now, max)`; lost health trails behind; `phase_ticks` marks boss phases. |
| `AbilitySlot` | A move: icon, key, recharge shade, charges. |
| `BoonSocket` | A power as a leaf, with one bud per level. |
| `CurrencyCounter` | Scrap or seeds, with a preview of what a trade leaves. |
| `PromptPill`, `KeyCap` | Keys and what they do. `key_text` splits at " / "; "MOVE" is an arrow. |
| `CeremonyBanner` | Big words. `announce(title, line, color, hold)` comes and goes; `appear()` stays. |
| `BoonChoiceCard` | One power to choose. |
| `TradeOfferingCard` | One offer of a rat, with its price. |
| `FormSelectButton` | The chosen hero; a press switches. |
| `PowerRow` | Icon, name and text of a power or charm, for lists. |

## Screens (`scenes/ui/screens`)
| Screen | Opened by | Notes |
| :-- | :-- | :-- |
| `HudScreen` | `GameUIController` | Health, moves, powers, charms, money, room, boss, player 2, prompt, banner. |
| `BoonLiberationScreen` | `RunRewardFlow` | Three cards. Left and right, or 1, 2, 3. |
| `RatTradeScreen` | `RatServiceFlow` | Portrait, speech, purse, offers. On touch a tap selects and the button confirms. |
| `ReabsorbedSummaryScreen` | `GameUIController` | Killer, real numbers from `RunStats`, powers grown. |
| `StoryScreen` | `StoryDirector` | A conversation, one speech at a time. See [StoryGuide.md](StoryGuide.md). |
| `PauseMenu` | Esc, P, Start or the button | Powers and charms explained, settings, leaving. |
| `SettingsPanel` | Pause menu, title screen | Music, sounds, shake, fullscreen, touch size. Kept in `user://settings.cfg` by `GameSettings`. |
| `CoopLobbyScreen` | Title screen | Devices and heroes for two. |
| `LoadingScreen` | see `PerformanceDirector` | Place, progress, tip. |

`scenes/temp_playtest/playtest_main_menu.tscn` is the title screen; its Playtest drawer jumps anywhere.
`scenes/ui/coop_disconnect_overlay.tscn` appears when a controller is lost. The touch controls are in
`scenes/ui/mobile_controls_overlay.tscn`.

## Pictures (`assets/ui`)
- `icon_power_<id>.svg`, `icon_charm_<id>.svg`, `icon_move_*.svg`, `icon_ui_*.svg`: 64x64.
- `portraits/<id>.png`: the game's own models. The id of an enemy is the name of its scene folder;
  `UITokens.portrait(id)`. `tests/test_ui_screens.gd` fails when a new enemy has none.
- `title_back.png` and `title_heroes.png`: the title picture, in two layers.

## Making more (`ClaudeModels/Source/ui_kit`)
`portraits.gd` then `portraits_finish.py` for portraits, `title_art.gd`, `icons.py`, `fonts.py`, `build_theme.gd`, and
`build_scenes.py`, which wrote the scenes. The scenes are ordinary: once one is edited in Godot, do not generate it again.

## A new screen
1. A `CanvasLayer` with a full-size `Root` that has the theme.
2. Use the theme variations and the parts above.
3. Give the first control the focus, and close on `ui_cancel`.
4. If it stops the game, pause the tree, undo that in `_exit_tree`, and hide the touch controls with `set_suppressed`.
5. Look at it at 1600x900 and at 1600x720 with touch controls, and add it to a test.
