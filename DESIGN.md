# Forest Return: UI and HUD design system

The words to design by: **plants speak in letters that grew, machines speak in stencils.** Everything the player reads
sits on dark bark, cut like a leaf. Colour is kept for what matters: green is alive, amber is chosen, red is danger.

## 1. Shape
Every panel, card, button, slot and key cap is an `InkPlate` (`resources/ui/ink_plate.gd`, a StyleBox): the top right and
bottom left corners are round, the other two are nicked. An ink edge, a soft shade from top to bottom, a thin lichen rim.
`glow` lights the rim of what is chosen. `veins` draws faint leaf veins on large panels.
In code: `UITokens.make_panel_style(fill, rim, width, radius, pad_x, pad_y)`.

## 2. Colour (`resources/ui/ui_tokens.gd`)
| Use | Colour |
| :-- | :-- |
| Plate, top to bottom | `#2E2F24` to `#17180F` |
| Ink edge | `#0E0F0A` |
| Rim at rest | `#5C5A40` |
| Text, muted text | `#F4EEDC`, `#BDB9A0` |
| Main button, health, progress | living green `#C6E868` to `#7DAE33` |
| Focus and selection only | lantern `#FFC45E` |
| Danger, low health | `#FF2A5F` |
| Boss sap | `#F0883A` |
| Player 2 | `#4AC8D9` |
| Power strength | sprout, bloom, canopy, symbiosis: `UITokens.get_rarity_color` |

Never put an amber outline on something that is not selected.

## 3. Type (`assets/ui/fonts`, open licences beside them)
| Theme variation | Font | Size | For |
| :-- | :-- | :-- | :-- |
| `TitleLabel` | Grenze Gotisch | 96 | screen titles, banners |
| `HeadingLabel` | Grenze Gotisch | 46 | panel titles |
| `NameLabel` | Grenze Gotisch | 32 | names of people, places, powers |
| `BodyLabel`, `MutedLabel` | Barlow Semi Condensed | 22, 20 | sentences |
| `BoldLabel`, `NumberLabel` | Barlow Semi Condensed Bold | 22, 28 | item names, numbers |
| `MicroLabel` | Barlow Condensed | 18 | stencilled captions, in capitals |

Names are written Like This, never in capitals (`UITokens.as_name`). Nothing goes below 16.
The fonts cover Latin letters; symbols come from `ui_symbols.ttf`. `tests/test_ui_symbols.gd` finds missing ones.

## 4. Theme (`resources/ui/forest_return_theme.tres`)
Buttons: `Button`, `PrimaryButton` (one per screen), `DangerButton`, `CardButton`, `MenuButton2` (title screen).
Panels: `PanelContainer`, `InsetPanel`, `HudPlate`, `Parchment` (speech), `KeyCap`, `PortraitFrame`, `ClearPanel`.
Set `theme_type_variation` instead of overriding colours. The theme is written by
`ClaudeModels/Source/ui_kit/build_theme.gd`: change it there.

## 5. Layout
- The base canvas is 1920x1080 and may grow in either direction: anchor to edges, never to pixels.
- The middle of the screen belongs to the fight. Banners stay above the player and leave by themselves.
- With touch controls the thumbs own the bottom corners: `HudScreen.set_mobile_layout` moves health and money up.

## 6. Rules
- Colour never carries a meaning alone: levels also have buds, charges have pips, prices have icons.
- Every screen works with keyboard, controller, mouse and touch. The first control takes the focus.
- Presses are ignored for the first moments of a choice, so a swing being mashed picks nothing.
- Whatever ends a run asks twice.
- Buttons for a thumb are at least 64 px high.
- UI pictures are imported lossless or lossy, never VRAM-compressed.
