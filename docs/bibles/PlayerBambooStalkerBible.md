# Playable Form #3: The Bamboo Stalker (Balanced Form)

A tall spear fighter grown from bamboo and agave. Sits between [the Tank](PlayerTankBible.md) and [the Briar Rose](PlayerBriarRoseBible.md): the reward is for **keeping the right distance**.

## Look
- Agave crest and collar in teal, cane limbs, a mended spear with a scrap-metal blade. Sap in the joints glows amber.
- Effects use sap gold, cane green and agave teal. `#FF2A5F` stays reserved for enemy warnings.

## Kit
| Input | Move | Numbers |
| :-- | :-- | :-- |
| Light ×4 | Thrust (long, narrow) → Sweep (wide) → Whirl (all around) → Sky Chop | 13 / 15 / 2×10 / 27 + shockwave |
| Light during dash | Low Reap, a wide sweep at the legs | 17 |
| Heavy (hold) | **Vault Strike**: swings over enemies, untouchable in the air, and stabs on landing. Charge sets the distance (2.6 to 6.4 m); an enemy ahead sets the landing spot | 32, up to ×1.7 charged |
| Special | **Grove Burst**: the twirling spear reflects shots, then a ring of bamboo bursts out and stands for 3 s, whipping enemies that touch it outwards | 26, then 5 per whip, 7.5 s cooldown |
| Dash | Low Step, one charge | 0.75 s |

**Spear tip and joints:** a combo or dash attack that connects 1.2 m or more from the near side of the enemy does ×1.4 damage, shows a gold ring and lights a joint (a small sap light circling the hero). Up to three; they go out 7 s after the last tip hit. The lunge of each swing stops by itself at spear length.
- Vault Strike uses the joints: +20% damage each. With all three, bamboo bursts out around the landing (20 damage, 2.8 m).
- Grove Burst uses the joints: the ring stands 0.8 s longer for each.

115 health (Tank 140, Rose 90), speed 6.2 (5.4 and 7.0). Tune in `forest-return/resources/player/stalker/` and the exports on `PlayerStalker`. `hitbox_size` in the attack resources gives each swing its own reach.

## Trying it
Middle ring in the hub, the FORM button in the main menu, or the co-op lobby. In a normal game the rescue unlocks it: see [IntroGuide.md](IntroGuide.md).

## Files
- Model and 20 clips: `ClaudeModels/P3_TheBambooStalker_Claude.blend/.glb`, built by `ClaudeModels/Source/intro_kit/p3_bamboo_model.py` and `p3_bamboo_anim.py`. Copy a new export into the game with `p3_game_tint.py` (it deepens the colours for the game's lights).
- Bamboo spikes: `ClaudeModels/Source/intro_kit/bamboo_stalks.py`
- Code: `scripts/player/stalker/`, `scripts/vfx/stalker/`
- Test: `tests/test_player_stalker.gd` (run without `--fixed-fps`: hit-stop uses real time)
- Sound: the five files in `assets/audio/player/mid/`, plus shared player sounds
