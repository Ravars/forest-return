# Playable Form #2: The Briar Rose (Fast Form)

A small, quick rapier duelist grown from a wild rose. Plays the opposite way to [the Tank](PlayerTankBible.md): little health, high speed, and damage that is planted first and harvested later.

## Look
- About 1.85 m in game (the Tank is about 2.6 m). Crimson petal skirt and cape, a rose bloom for a head, thorned green limbs, ivory rapier with a gold briar guard.
- Effects use blush, ivory, pollen gold and leaf green. **Saturated crimson-pink (`#FF2A5F`) is reserved for enemy warnings**, never use it here. Floor roses wider than 3 m are translucent so warnings stay readable.

## Kit
| Input | Move | Numbers |
| :-- | :-- | :-- |
| Light ×4 | Thrust → Cut → Flurry → Pirouette | 10 / 11 / 3×6 / 2×13 + shockwave |
| Light during dash | Flèche | 15 |
| Heavy (hold) | **Rose Lance**: flies through enemies and makes their buds bloom. Untouchable in flight from 35% charge; perfect release hits harder | 22, up to ×1.8 charged |
| Special | **Petal Tempest**: steerable whirl with super armor, reflects projectiles, plants a bud per turn, then blooms them all | 4×6.3 + 18, 7 s cooldown |
| Dash | **Petal-Step**: 2 charges, passes through enemies; a perfect dodge returns a charge | 0.9 s per charge |

**Rosebuds:** every hit plants one, up to 5; they wither after 7 s without a new hit. Blooming deals 6 per bud. At five buds: ×1.4 (42), half damage to enemies within 2.6 m plus a new bud on each, and heals 3.

90 health (Tank 140), speed 7.0. Tune in `forest-return/resources/player/rose/` and the exports on `PlayerRose`.

## Choosing a form
Main menu FORM button, one button per player in the co-op lobby, or stand in a form ring in the hub. The choice lasts until the game closes. Levels keep a Tank as placeholder; `PlayerForms` swaps it on load. **To add a form:** register it in `scripts/player/player_forms.gd` and in `FormPedestal.MODELS`.

## Files
- Model and 21 clips: `ClaudeModels/P2_TheBriarRose_Claude.blend/.glb`, built by `ClaudeModels/Source/p2_briar_rose_build.py`
- Code: `scripts/player/rose/`, `scripts/vfx/rose/`; shaders in `assets/vfx/rose/shaders/`
- Test: `tests/test_player_rose.gd` (run without `--fixed-fps`: hit-stop uses real time)
- Sound: reuses the five existing files in `assets/audio/player/fast/`, plus shared player sounds
