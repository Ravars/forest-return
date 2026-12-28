# Forest Return — Implemented Audios List

> **Sources of Truth:** [`MasterAudioAndSFXBible.md`](MasterAudioAndSFXBible.md) · [`SA3AudioUpgradeChecklist.md`](SA3AudioUpgradeChecklist.md) · [`ImplementedCharactersList.md`](ImplementedCharactersList.md)  
> **Godot Project:** `forest-return/assets/audio/` (Audition all clips live in `scenes/test/audio_test_lab.tscn`)

---

## Summary Dashboard

| Metric | Count | Notes |
| :--- | :-: | :--- |
| **Total `.wav` Files on Disk** | **370** | Imported in `forest-return/assets/audio/` |
| **Wired & Active in Godot** | **352 / 370** | `100%` of all implemented characters, F1–F4 enemies, bosses, Hub & UI |
| **Upgraded with Stable Audio 3** | **370 / 370** | Tracked in [`SA3AudioUpgradeChecklist.md`](SA3AudioUpgradeChecklist.md) |
| **On Disk (Unwired: Unmodeled F3 + Legacy Player Fallbacks)** | **18** | `canopy_crawler`, `shear_stag`, `maw_weaver` + unused `player/fast` & `player/mid` |
| **Cataloged Cues Pending Generation** | **0** | Floor 4: 23 `bosses/oasis/` (wired in code) + 4 F4 ambience/music/Noon |

---

## Group Summary Matrix

| Audio Group | On Disk | Wired in Godot | SA3 Upgraded | Primary Godot Wiring |
| :--- | :-: | :-: | :-: | :--- |
| `ambience/` | 5 | 5/5 | 5/5 | `base_level.tscn`, `floor1_boss_fight.tscn`, `floor1_run.tscn`, `floor2_boss_fight.tscn` (+8) |
| `bosses/centipede/` | 7 | 7/7 | 7/7 | `enemy_audio_controller.gd` |
| `bosses/glasshouse/` | 7 | 7/7 | 7/7 | `enemy_audio_controller.gd` |
| `bosses/harvester/` | 12 | 12/12 | 12/12 | `cleanup_robot.gd`, `enemy_audio_controller.gd`, `intro_gate.gd` |
| `bosses/oasis/` | 23 | 23/23 | 23/23 | `enemy_audio_controller.gd`, `oasis_drill_slam_state.gd`, `oasis_leaf_slam_state.gd`, `oasis_leaf_stuck_state.gd` (+5) |
| `enemies_f1/care_pod/` | 5 | 5/5 | 5/5 | `care_pod_vfx.gd`, `enemy_audio_controller.gd` |
| `enemies_f1/compactor/` | 5 | 5/5 | 5/5 | `crusher_pit.gd`, `enemy_audio_controller.gd` |
| `enemies_f1/crate_dropper/` | 6 | 6/6 | 6/6 | `enemy_audio_controller.gd` |
| `enemies_f1/junk_hermit/` | 8 | 8/8 | 8/8 | `enemy_audio_controller.gd` |
| `enemies_f1/magnet_wench/` | 6 | 6/6 | 6/6 | `enemy_audio_controller.gd` |
| `enemies_f1/mulch_spitter/` | 5 | 5/5 | 5/5 | `enemy_audio_controller.gd`, `sludge_glob_projectile.gd` |
| `enemies_f1/scrap_isopod/` | 6 | 6/6 | 6/6 | `enemy_audio_controller.gd` |
| `enemies_f1/scrap_magpie/` | 8 | 8/8 | 8/8 | `enemy_audio_controller.gd` |
| `enemies_f1/sprinkler_spire/` | 6 | 6/6 | 6/6 | `audio_monitor.gd`, `enemy_audio_controller.gd` |
| `enemies_f1/thumper_pylon/` | 7 | 7/7 | 7/7 | `enemy_audio_controller.gd` |
| `enemies_f1/weed_wacker/` | 7 | 7/7 | 7/7 | `enemy_audio_controller.gd` |
| `enemies_f2/aegis_canister/` | 7 | 7/7 | 7/7 | `enemy_audio_controller.gd` |
| `enemies_f2/bark_golem/` | 7 | 7/7 | 7/7 | `enemy_audio_controller.gd` |
| `enemies_f2/brood_hopper/` | 5 | 5/5 | 5/5 | `enemy_audio_controller.gd` |
| `enemies_f2/glasswing/` | 5 | 5/5 | 5/5 | `enemy_audio_controller.gd` |
| `enemies_f2/mirror_lily/` | 8 | 8/8 | 8/8 | `enemy_audio_controller.gd` |
| `enemies_f2/pitcher_mortar/` | 6 | 6/6 | 6/6 | `enemy_audio_controller.gd` |
| `enemies_f2/pruner/` | 7 | 7/7 | 7/7 | `enemy_audio_controller.gd` |
| `enemies_f2/sap_siphon/` | 6 | 6/6 | 6/6 | `enemy_audio_controller.gd` |
| `enemies_f2/thorn_rifleman/` | 7 | 7/7 | 7/7 | `enemy_audio_controller.gd` |
| `enemies_f2/valve_monk/` | 7 | 7/7 | 7/7 | `enemy_audio_controller.gd`, `valve_monk_vfx.gd` |
| `enemies_f2/vial_hauler/` | 6 | 6/6 | 6/6 | `chemical_flask_projectile.gd`, `enemy_audio_controller.gd` |
| `enemies_f3/bio_vat/` | 6 | 6/6 | 6/6 | `enemy_audio_controller.gd` |
| `enemies_f3/canopy_crawler/` | 5 | 0/5 | 5/5 | *Unmodeled F3 enemy* |
| `enemies_f3/lotus_tender/` | 5 | 5/5 | 5/5 | `enemy_audio_controller.gd` |
| `enemies_f3/maw_weaver/` | 4 | 1/4 | 4/4 | `enemy_audio_controller.gd` |
| `enemies_f3/pollen_gyro/` | 6 | 6/6 | 6/6 | `enemy_audio_controller.gd` |
| `enemies_f3/prism_scarab/` | 6 | 6/6 | 6/6 | `enemy_audio_controller.gd` |
| `enemies_f3/shear_stag/` | 4 | 0/4 | 4/4 | *Unmodeled F3 enemy* |
| `enemies_f4/cholla_burr/` | 8 | 8/8 | 8/8 | `clinging_burrs.gd`, `enemy_audio_controller.gd` |
| `enemies_f4/night_cereus/` | 8 | 8/8 | 8/8 | `enemy_audio_controller.gd` |
| `enemies_f4/saguaro_bruiser/` | 9 | 9/9 | 9/9 | `enemy_audio_controller.gd` |
| `enemies_f4/tumble_drone/` | 8 | 8/8 | 8/8 | `enemy_audio_controller.gd`, `tumble_drone_enemy.gd` |
| `hub/` | 9 | 9/9 | 9/9 | `cleanup_robot.gd`, `mother_tree.gd`, `rat_blacksmith.tres`, `rescue_run.gd` (+2) |
| `music/` | 3 | 3/3 | 3/3 | `floor1_boss_fight.tscn`, `floor1_run.tscn`, `floor2_boss_fight.tscn`, `floor2_run.tscn` (+7) |
| `player/fast/` | 5 | 1/5 | 5/5 | `rose_juice_controller.gd` |
| `player/mid/` | 5 | 3/5 | 5/5 | `intro_arrival.gd`, `seed_film.gd` |
| `player/rose/` | 16 | 16/16 | 16/16 | `rose_juice_controller.gd` |
| `player/sprout/` | 7 | 7/7 | 7/7 | `sprout_juice_controller.gd` |
| `player/stalker/` | 16 | 16/16 | 16/16 | `stalker_juice_controller.gd` |
| `player/tank/` | 20 | 20/20 | 20/20 | `combat_juice_controller.gd`, `intro_arrival.gd`, `mother_tree.gd`, `seed_film.gd` (+1) |
| `shared/` | 15 | 15/15 | 15/15 | `breakable_prop.gd`, `captive_pod.gd`, `combat_juice_controller.gd`, `enemy_audio_controller.gd` (+7) |
| `ui/` | 11 | 11/11 | 11/11 | `seed_film.gd`, `ui_audio_helper.gd` |

---

## Complete File-by-File Inventory

### `ambience/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `amb_floor1_trashbin.wav` | ✅ | ✅ | `floor1_boss_fight.tscn`, `floor1_run.tscn`, `intro_run.tscn`, `rescue_run.tscn` |
| `amb_floor2_hydroponics.wav` | ✅ | ✅ | `floor2_boss_fight.tscn`, `floor2_run.tscn` |
| `amb_floor3_conservatory.wav` | ✅ | ✅ | `floor3_boss_fight.tscn`, `floor3_run.tscn`, `floor4_noon_test.tscn` |
| `amb_floor4_desert.wav` | ✅ | ✅ | `floor4_boss_fight.tscn`, `floor4_run.tscn` |
| `amb_hub_rat_village.wav` | ✅ | ✅ | `base_level.tscn` |

### `bosses/centipede/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `centipede_acid_barrage.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `centipede_death_liberation.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `centipede_mandible_snap.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `centipede_pipe_erupt.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `centipede_segment_break.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `centipede_slither_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `centipede_tail_sweep.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `bosses/glasshouse/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `glasshouse_death_liberation.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `glasshouse_intro.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `glasshouse_p1_beam_sweep.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `glasshouse_p1_shield_rotate.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `glasshouse_p2_dome_crack.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `glasshouse_p2_tendril_erupt.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `glasshouse_p3_dome_shatter.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `bosses/harvester/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `harvester_crane_slash.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `harvester_crane_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `harvester_crusher_slam.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `harvester_death_liberation.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `harvester_idle_furnace.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `harvester_intro_awaken.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `harvester_missile_launch.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `harvester_p2_open_furnace.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `harvester_p2_slam_close.wav` | ✅ | ✅ | `enemy_audio_controller.gd`, `intro_gate.gd` |
| `harvester_p2_vacuum_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `harvester_stagger_overheat.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `harvester_tread_roll.wav` | ✅ | ✅ | `cleanup_robot.gd`, `enemy_audio_controller.gd` |

### `bosses/oasis/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `oasis_death_liberation.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `oasis_drill_burst.wav` | ✅ | ✅ | `oasis_drill_slam_state.gd` |
| `oasis_drill_free.wav` | ✅ | ✅ | `oasis_drill_slam_state.gd` |
| `oasis_drill_rumble.wav` | ✅ | ✅ | `oasis_drill_slam_state.gd` |
| `oasis_drill_stuck.wav` | ✅ | ✅ | `oasis_drill_slam_state.gd` |
| `oasis_intro.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `oasis_leaf_slam.wav` | ✅ | ✅ | `oasis_leaf_slam_state.gd` |
| `oasis_leaf_sweep.wav` | ✅ | ✅ | `oasis_leaf_sweep_state.gd` |
| `oasis_leaf_windup.wav` | ✅ | ✅ | `oasis_leaf_slam_state.gd`, `oasis_leaf_sweep_state.gd` |
| `oasis_p2_burst.wav` | ✅ | ✅ | `oasis_storm_hunt_state.gd` |
| `oasis_p2_burst_warning.wav` | ✅ | ✅ | `oasis_storm_hunt_state.gd` |
| `oasis_p2_dive.wav` | ✅ | ✅ | `oasis_storm_hunt_state.gd` |
| `oasis_p2_flushed_out.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `oasis_p2_storm_call.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `oasis_p2_storm_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `oasis_p3_drop_splash.wav` | ✅ | ✅ | `oasis_water_drop.gd` |
| `oasis_p3_leaf_stuck.wav` | ✅ | ✅ | `oasis_leaf_stuck_state.gd` |
| `oasis_p3_rain_loop.wav` | ✅ | ✅ | `oasis_weather.gd` |
| `oasis_p3_spout.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `oasis_p3_tanks_burst.wav` | ✅ | ✅ | `oasis_rain_break_state.gd` |
| `oasis_p3_tanks_crack.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `oasis_pump_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `oasis_stagger.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f1/care_pod/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `carepod_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `carepod_hop_land.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `carepod_hop_takeoff.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `carepod_nova_burst.wav` | ✅ | ✅ | `care_pod_vfx.gd`, `enemy_audio_controller.gd` |
| `carepod_nova_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f1/compactor/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `compactor_bite_impact.wav` | ✅ | ✅ | `crusher_pit.gd`, `enemy_audio_controller.gd` |
| `compactor_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `compactor_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `compactor_idle_chatter.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `compactor_telegraph_snap.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f1/crate_dropper/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `cratedropper_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cratedropper_drop_release.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cratedropper_drop_telegraph.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cratedropper_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cratedropper_hover_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cratedropper_reload.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f1/junk_hermit/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `hermit_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `hermit_dig_wear.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `hermit_naked_run_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `hermit_peek.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `hermit_shell_off.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `hermit_slam_impact.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `hermit_slam_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `hermit_walk_shuffle.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f1/magnet_wench/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `magnetwench_chain_snap.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `magnetwench_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `magnetwench_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `magnetwench_hook_launch.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `magnetwench_hook_stuck.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `magnetwench_hook_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f1/mulch_spitter/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `mulchspitter_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `mulchspitter_dome_break.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `mulchspitter_lob_fire.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `mulchspitter_lob_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `mulchspitter_puddle_splat.wav` | ✅ | ✅ | `sludge_glob_projectile.gd` |

### `enemies_f1/scrap_isopod/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `isopod_curl_enter.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `isopod_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `isopod_deflect_clang.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `isopod_roll_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `isopod_uncurl_dizzy.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `isopod_wall_bounce.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f1/scrap_magpie/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `magpie_beak_stuck.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `magpie_bomb_toss.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `magpie_bomb_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `magpie_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `magpie_feed_drop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `magpie_fly_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `magpie_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `magpie_swoop_grab.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f1/sprinkler_spire/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `sprinkler_arm_reverse.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `sprinkler_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `sprinkler_hit.wav` | ✅ | ✅ | `audio_monitor.gd`, `enemy_audio_controller.gd` |
| `sprinkler_overheat_vent.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `sprinkler_spin_fire_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `sprinkler_spin_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f1/thumper_pylon/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `thumper_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `thumper_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `thumper_hoist_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `thumper_jammed.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `thumper_retract.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `thumper_slam_impact_ring.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `thumper_stomp_move.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f1/weed_wacker/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `weedwacker_charge_brake.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `weedwacker_charge_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `weedwacker_charge_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `weedwacker_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `weedwacker_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `weedwacker_stun_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `weedwacker_wallcrash.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f2/aegis_canister/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `aegis_block_zap.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `aegis_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `aegis_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `aegis_hum_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `aegis_pulse.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `aegis_roll_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `aegis_shield_break.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f2/bark_golem/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `barkgolem_block_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `barkgolem_death_liberation.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `barkgolem_shield_bash.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `barkgolem_shield_break.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `barkgolem_slam_impact.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `barkgolem_slam_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `barkgolem_stomp.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f2/brood_hopper/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `broodhopper_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `broodhopper_idle_croak.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `broodhopper_land_shake.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `broodhopper_leap.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `broodhopper_tadpole_pop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f2/glasswing/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `glasswing_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `glasswing_laser_lock.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `glasswing_needle_volley.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `glasswing_strafe_dash.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `glasswing_wings_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f2/mirror_lily/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `mirrorlily_crack_daze.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `mirrorlily_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `mirrorlily_drift_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `mirrorlily_flash_fire.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `mirrorlily_flash_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `mirrorlily_mend_chime.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `mirrorlily_reflect_chime.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `mirrorlily_turned_spin.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f2/pitcher_mortar/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `pitcher_aim_creak.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pitcher_charge_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pitcher_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pitcher_fire_thoomp.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pitcher_idle_bubble.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pitcher_lid_snap.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f2/pruner/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `pruner_bladelock.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pruner_dash_xslash.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pruner_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pruner_doublesnap_cue.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pruner_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pruner_idle_hydraulic.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pruner_quicksnip.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f2/sap_siphon/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `siphon_death_mist.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `siphon_glass_crack.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `siphon_hover_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `siphon_tether_break.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `siphon_tether_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `siphon_tether_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f2/thorn_rifleman/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `rifleman_aim_break.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `rifleman_aim_track.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `rifleman_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `rifleman_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `rifleman_lock_chime.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `rifleman_rail_fire.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `rifleman_scuttle.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f2/valve_monk/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `valvemonk_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `valvemonk_valve_crank_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `valvemonk_valve_grab.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `valvemonk_valve_reverse.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `valvemonk_vent_blast.wav` | ✅ | ✅ | `valve_monk_vfx.gd` |
| `valvemonk_walk.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `valvemonk_wheel_spin_free.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f2/vial_hauler/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `vialhauler_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `vialhauler_flask_shatter.wav` | ✅ | ✅ | `chemical_flask_projectile.gd` |
| `vialhauler_panic_run.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `vialhauler_rack_explode.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `vialhauler_salvo_throw.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `vialhauler_strut.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f3/bio_vat/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `biovat_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `biovat_laser_charge.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `biovat_laser_cooldown.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `biovat_laser_fire_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `biovat_tank_shatter.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `biovat_turret_track.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f3/canopy_crawler/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `crawler_antenna_ping.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `crawler_sporewall_blast.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `crawler_stomp.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `crawler_terrarium_break.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `crawler_thorn_needle.wav` | ⏳ | ✅ | *Pending enemy scene* |

### `enemies_f3/lotus_tender/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `lotustender_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `lotustender_glass_wilt.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `lotustender_idle_pollen.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `lotustender_sanctuary_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `lotustender_sanctuary_open.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f3/maw_weaver/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `mawweaver_claw_rend.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `mawweaver_death_collar_snap.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `mawweaver_telegraph_crouch.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `mawweaver_tendril_snap.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f3/pollen_gyro/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `pollengyro_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pollengyro_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pollengyro_hover_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pollengyro_orbit_burst_ring.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pollengyro_orbit_contract.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `pollengyro_pod_break.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f3/prism_scarab/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `scarab_chrome_shimmer.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `scarab_close_snap.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `scarab_flip_stagger.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `scarab_prism_beam_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `scarab_prism_open.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `scarab_reflect_deflect.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f3/shear_stag/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `shearstag_charge_grind.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `shearstag_floor_stuck.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `shearstag_mandible_clack.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `shearstag_pincer_slam.wav` | ⏳ | ✅ | *Pending enemy scene* |

### `enemies_f4/cholla_burr/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `cholla_burr_shake.wav` | ✅ | ✅ | `clinging_burrs.gd` |
| `cholla_burr_stick.wav` | ✅ | ✅ | `clinging_burrs.gd` |
| `cholla_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cholla_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cholla_regrow.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cholla_scuttle_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cholla_throw.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cholla_throw_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f4/night_cereus/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `cereus_aim.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cereus_close.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cereus_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cereus_fire.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cereus_glide_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cereus_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cereus_open.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `cereus_wilt.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f4/saguaro_bruiser/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `bruiser_arm_break.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `bruiser_clap.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `bruiser_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `bruiser_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `bruiser_hook_swing.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `bruiser_hook_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `bruiser_slam_impact.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `bruiser_slam_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `bruiser_stomp_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `enemies_f4/tumble_drone/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `tumble_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `tumble_dizzy_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `tumble_drift_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `tumble_hit.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `tumble_hit_back.wav` | ✅ | ✅ | `tumble_drone_enemy.gd` |
| `tumble_roll_loop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `tumble_roll_windup.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `tumble_stop.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |

### `hub/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `hub_biospring_loop.wav` | ✅ | ✅ | `mother_tree.gd` |
| `hub_blacksmith_anvil.wav` | ✅ | ✅ | `rat_blacksmith.tres` |
| `hub_blacksmith_upgrade.wav` | ✅ | ✅ | `ui_audio_helper.gd` |
| `hub_elevator_clank.wav` | ✅ | ✅ | `cleanup_robot.gd`, `rescue_run.gd` |
| `hub_lantern_flicker.wav` | ✅ | ✅ | `mother_tree.gd` |
| `hub_shaman_chimes.wav` | ✅ | ✅ | `mother_tree.gd` |
| `hub_shaman_mask_equip.wav` | ✅ | ✅ | `ui_audio_helper.gd` |
| `hub_tree_hum_loop.wav` | ✅ | ✅ | `mother_tree.gd` |
| `plant_liberate_chime.wav` | ✅ | ✅ | `seed_film.gd` |

### `music/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `music_boss_harvester.wav` | ✅ | ✅ | `floor1_boss_fight.tscn`, `floor2_boss_fight.tscn`, `floor3_boss_fight.tscn` |
| `music_boss_oasis.wav` | ✅ | ✅ | `floor4_boss_fight.tscn` |
| `music_floor1_combat.wav` | ✅ | ✅ | `floor1_run.tscn`, `floor2_run.tscn`, `floor3_run.tscn`, `floor4_noon_test.tscn`, `floor4_run.tscn`, `intro_run.gd`, `rescue_run.tscn` |

### `player/fast/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `fast_dash_quick.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `fast_hit.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `fast_special_burst.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `fast_strike_1.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `fast_strike_2.wav` | ⏳ | ✅ | *Pending enemy scene* |

### `player/mid/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `mid_dash.wav` | ✅ | ✅ | `seed_film.gd` |
| `mid_hit.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `mid_special.wav` | ✅ | ✅ | `intro_arrival.gd`, `seed_film.gd` |
| `mid_strike_1.wav` | ⏳ | ✅ | *Pending enemy scene* |
| `mid_strike_2.wav` | ✅ | ✅ | `intro_arrival.gd` |

### `player/rose/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `rose_bud_bloom.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_bud_plant.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_combo1_thrust.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_combo2_cut.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_combo3_flurry.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_combo4_pirouette.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_dash_fleche.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_dash_petalstep.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_death.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_footstep_light.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_hit_light.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_lance_charge_loop.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_lance_release.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_perfect_dodge.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_tempest_loop.wav` | ✅ | ✅ | `rose_juice_controller.gd` |
| `rose_tempest_reflect.wav` | ✅ | ✅ | `rose_juice_controller.gd` |

### `player/sprout/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `sprout_fall_quiet.wav` | ✅ | ✅ | `sprout_juice_controller.gd` |
| `sprout_footstep_tiny.wav` | ✅ | ✅ | `sprout_juice_controller.gd` |
| `sprout_hit_flinch.wav` | ✅ | ✅ | `sprout_juice_controller.gd` |
| `sprout_punch_1.wav` | ✅ | ✅ | `sprout_juice_controller.gd` |
| `sprout_punch_2.wav` | ✅ | ✅ | `sprout_juice_controller.gd` |
| `sprout_punch_3.wav` | ✅ | ✅ | `sprout_juice_controller.gd` |
| `sprout_tumble_dash.wav` | ✅ | ✅ | `sprout_juice_controller.gd` |

### `player/stalker/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `stalker_combo1_thrust.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_combo2_sweep.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_combo3_whirl.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_combo4_skychop.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_dash_lowreap.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_dash_lowstep.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_death.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_footstep_cane.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_grove_erupt.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_grove_twirl.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_grove_whip.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_hit_light.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_tip_sweetspot.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_vault_charge_loop.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_vault_land_stab.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |
| `stalker_vault_leap.wav` | ✅ | ✅ | `stalker_juice_controller.gd` |

### `player/tank/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `tank_combo1_cleave.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `tank_combo2_reverse.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `tank_combo3_slam.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `tank_combo3_windup.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `tank_dash_recover.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `tank_dash_rootstep.wav` | ✅ | ✅ | `combat_juice_controller.gd`, `seed_film.gd` |
| `tank_dash_uppercut.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `tank_death_collapse.wav` | ✅ | ✅ | `intro_arrival.gd` |
| `tank_footstep_wood.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `tank_heavy_charge_loop.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `tank_heavy_charge_ready.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `tank_heavy_release_slam.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `tank_hit_heavy.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `tank_hit_light.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `tank_idle_creak.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `tank_interact_freeplant.wav` | ✅ | ✅ | `mother_tree.gd` |
| `tank_interact_trademask.wav` | ✅ | ✅ | `ui_audio_helper.gd` |
| `tank_rebirth_rise.wav` | ✅ | ✅ | `combat_juice_controller.gd`, `seed_film.gd` |
| `tank_special_rootslam.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `tank_special_windup.wav` | ✅ | ✅ | `combat_juice_controller.gd` |

### `shared/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `noon_flare.wav` | ✅ | ✅ | `noon_cycle.gd` |
| `noon_warning.wav` | ✅ | ✅ | `noon_cycle.gd` |
| `shared_armor_deflect.wav` | ✅ | ✅ | `combat_juice_controller.gd`, `enemy_audio_controller.gd`, `pressure_vent.gd` |
| `shared_enemy_spawn.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `shared_glass_crack.wav` | ✅ | ✅ | `enemy_audio_controller.gd` |
| `shared_glass_shatter.wav` | ✅ | ✅ | `breakable_prop.gd`, `captive_pod.gd`, `enemy_audio_controller.gd` |
| `shared_hitstop_subthud.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `shared_hybrid_liberate.wav` | ✅ | ✅ | `hub_bed.gd` |
| `shared_maul_impact_heavy.wav` | ✅ | ✅ | `combat_juice_controller.gd`, `hub_area.gd`, `pressure_vent.gd` |
| `shared_maul_impact_light.wav` | ✅ | ✅ | `breakable_prop.gd`, `combat_juice_controller.gd`, `shade_cover.gd` |
| `shared_maul_impact_mid.wav` | ✅ | ✅ | `breakable_prop.gd`, `captive_pod.gd`, `combat_juice_controller.gd`, `shade_cover.gd` |
| `shared_pickup_scrap.wav` | ✅ | ✅ | `pickup_drop.gd` |
| `shared_pickup_seed.wav` | ✅ | ✅ | `pickup_drop.gd`, `seed_film.gd` |
| `shared_player_spawn.wav` | ✅ | ✅ | `combat_juice_controller.gd` |
| `shared_robot_death.wav` | ✅ | ✅ | `enemy_audio_controller.gd`, `hub_area.gd` |

### `ui/`
| File | In-Game | SA3 | Referenced In |
| :--- | :-: | :-: | :--- |
| `ui_back.wav` | ✅ | ✅ | `ui_audio_helper.gd` |
| `ui_banner_cleared.wav` | ✅ | ✅ | `seed_film.gd`, `ui_audio_helper.gd` |
| `ui_banner_reabsorbed.wav` | ✅ | ✅ | `ui_audio_helper.gd` |
| `ui_boon_choose.wav` | ✅ | ✅ | `ui_audio_helper.gd` |
| `ui_boon_open.wav` | ✅ | ✅ | `ui_audio_helper.gd` |
| `ui_confirm.wav` | ✅ | ✅ | `ui_audio_helper.gd` |
| `ui_hover.wav` | ✅ | ✅ | `ui_audio_helper.gd` |
| `ui_tab_switch.wav` | ✅ | ✅ | `ui_audio_helper.gd` |
| `ui_trade_denied.wav` | ✅ | ✅ | `ui_audio_helper.gd` |
| `ui_trade_forge.wav` | ✅ | ✅ | `ui_audio_helper.gd` |
| `ui_trade_mask.wav` | ✅ | ✅ | `ui_audio_helper.gd` |
