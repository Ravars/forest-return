# Floor 4 Boss: Sounds to Generate

> **Boss:** The Oasis Engine, a pump planted on a giant desert plant. It sounds like old steel, sand and trapped water.
> **How it works:** the game already calls every file below. Until a file exists, that moment is silent. Save the file under the exact name, open Godot once so it imports, and it plays.
> **Folder:** `forest-return/assets/audio/bosses/oasis/`
> **Format:** WAV, mono, 16-bit, 44.1 kHz. No silence at the start. Loops must join without a click.
> **Seconds** are whole numbers for Stable Audio. "Trim to" is how long the sound should last in the game.

## All phases (10)

| Done | File | Seconds | Trim to | When it plays | Prompt |
| :-: | :--- | :-: | :-: | :--- | :--- |
| [x] | `oasis_intro.wav` | 4 | 3.2 | It wakes up: coughs, catches, slaps both leaves down (about 2.4 s in) | Huge old oil pump engine coughing and starting up, metal groaning, then two heavy leafy slams on sand, game boss intro |
| [x] | `oasis_pump_loop.wav` | 5 | loop, 4.8 | Between attacks. One pump stroke lasts 2.4 s | Slow heavy pumpjack working, creaking steel beam, deep piston thump, water sloshing in tanks, seamless loop |
| [x] | `oasis_leaf_windup.wav` | 1 | 1.0 | A leaf is drawn back or raised, before a sweep or a slam | Thick leather strap and steel cable stretching tight, rising creak, tension, no impact |
| [x] | `oasis_leaf_sweep.wav` | 1 | 0.8 | A leaf swings round the whole front | Massive heavy whoosh of a giant leaf sweeping low over sand, wide and fast, sand spray |
| [x] | `oasis_leaf_slam.wav` | 1 | 0.9 | A leaf slaps the ground | Giant wet leaf slapping hard on sand, deep thud with a leathery crack |
| [x] | `oasis_drill_rumble.wav` | 2 | 1.6 | The drill digs towards the player. The burst follows right after | Large drill grinding underground, muffled rumble getting closer and louder, no ending hit |
| [x] | `oasis_drill_burst.wav` | 1 | 1.0 | The drill bursts out of the floor | Steel drill bursting up through sand and stone, sharp explosive crunch, debris |
| [x] | `oasis_drill_stuck.wav` | 2 | 2.0 | The drill is stuck: hit it now | Machine straining to pull out a jammed drill, motor whining and slipping, metal squeaks |
| [x] | `oasis_drill_free.wav` | 1 | 0.6 | The drill comes loose | Drill popping free with a metal clank and falling sand, short |
| [x] | `oasis_stagger.wav` | 2 | 1.8 | It is knocked off balance | Huge pump losing balance, collapsing metal clang, steam hiss, engine stalling |

## Phase 2: sandstorm (6)

| Done | File | Seconds | Trim to | When it plays | Prompt |
| :-: | :--- | :-: | :-: | :--- | :--- |
| [x] | `oasis_p2_storm_call.wav` | 3 | 2.4 | It spins its leaves and the storm rises | Giant fan spinning faster and faster, wind rising into a roaring sandstorm |
| [x] | `oasis_p2_storm_loop.wav` | 6 | loop, 6.0 | While it hunts under the sand | Sandstorm wind with hissing sand, faint gurgling water moving underground, seamless loop |
| [x] | `oasis_p2_dive.wav` | 1 | 0.9 | It goes under | Heavy machine sinking fast into sand, sucking swoosh, sand pouring in |
| [x] | `oasis_p2_burst_warning.wav` | 1 | 1.0 | The glow stops: it is about to burst out. Must cut through the storm loop | Water pressure rising in a pipe, rattling bubbles climbing in pitch, clear warning, no explosion |
| [x] | `oasis_p2_burst.wav` | 2 | 1.4 | It bursts out of the sand | Powerful geyser of water and sand exploding out of the ground, deep boom |
| [x] | `oasis_p2_flushed_out.wav` | 2 | 1.8 | Its glow ran out: it is thrown up and the storm drops | Big machine thrown out of the sand, metal crash, water gushing out, wind dying down |

## Phase 3: rain (6)

| Done | File | Seconds | Trim to | When it plays | Prompt |
| :-: | :--- | :-: | :-: | :--- | :--- |
| [x] | `oasis_p3_tanks_crack.wav` | 2 | 1.2 | The tanks strain and crack. The burst follows 1.15 s later | Thick glass water tank cracking under pressure, spreading creaks, building up, no final shatter |
| [x] | `oasis_p3_tanks_burst.wav` | 2 | 2.0 | Both tanks burst and the rain starts | Two large glass tanks shattering, huge splash of water, glass falling |
| [x] | `oasis_p3_rain_loop.wav` | 8 | loop, 8.0 | For the rest of the fight | Steady rain falling on mud and puddles, soft, no thunder, seamless loop |
| [x] | `oasis_p3_leaf_stuck.wav` | 1 | 1.0 | The leaf sinks into the mud: hit it now | Heavy wet squelch, something big sinking into thick mud with suction |
| [x] | `oasis_p3_spout.wav` | 2 | 1.4 | It pumps water into the air, twice, half a second apart | Pump forcing out two strong jets of water, pressurised spurts, wet hiss |
| [x] | `oasis_p3_drop_splash.wav` | 1 | 0.5 | Each heavy drop lands. Up to six at once, so keep it short and light | Single big water drop splashing on mud, short |

## The end (1)

| Done | File | Seconds | Trim to | When it plays | Prompt |
| :-: | :--- | :-: | :-: | :--- | :--- |
| [x] | `oasis_death_liberation.wav` | 5 | 4.5 | The pump stops (1.5 s in), then flowers cover the desert | Big pump engine grinding to a halt, last metal groan, then gentle magical bloom of plants and light rain, hopeful |

## Optional, not connected yet

These would replace borrowed sounds. They have no file name in the game yet, so tell me when you have them.

- Boss music. The fight plays the Harvester's music now.
- Arena ambience. It plays the Conservatory's now.
- Noon warning (3 s) and Noon flare (2.5 s), for all of Floor 4. They borrow a laser charge and a light beam now.
