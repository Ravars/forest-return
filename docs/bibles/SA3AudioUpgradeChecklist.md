# Forest Return — Stable Audio 3 Upgrade Checklist

> **Rule:** Always pass **integer `--seconds`** (`1`, `2`, `3`, `4`...) to `sa3_tflite.py` (`sm-sfx` for SFX, `medium` for music/ambience) to avoid GitHub Issue #124 static divergence.
> **Post-processing:** Mono 16-bit 44.1 kHz (stereo for music), leading silence trimmed, smooth fade-out or crossfade loop, peak-normalized.

**Progress:** `370 / 370` total cues completed with Stable Audio 3 (`0` remaining).

## `ambience/`
- [x] `ambience/amb_floor1_trashbin.wav`
- [x] `ambience/amb_floor2_hydroponics.wav`
- [x] `ambience/amb_floor3_conservatory.wav`
- [x] `ambience/amb_floor4_desert.wav`
- [x] `ambience/amb_hub_rat_village.wav`

## `bosses/centipede/`
- [x] `bosses/centipede/centipede_acid_barrage.wav`
- [x] `bosses/centipede/centipede_death_liberation.wav`
- [x] `bosses/centipede/centipede_mandible_snap.wav`
- [x] `bosses/centipede/centipede_pipe_erupt.wav`
- [x] `bosses/centipede/centipede_segment_break.wav`
- [x] `bosses/centipede/centipede_slither_loop.wav`
- [x] `bosses/centipede/centipede_tail_sweep.wav`

## `bosses/glasshouse/`
- [x] `bosses/glasshouse/glasshouse_death_liberation.wav`
- [x] `bosses/glasshouse/glasshouse_intro.wav`
- [x] `bosses/glasshouse/glasshouse_p1_beam_sweep.wav`
- [x] `bosses/glasshouse/glasshouse_p1_shield_rotate.wav`
- [x] `bosses/glasshouse/glasshouse_p2_dome_crack.wav`
- [x] `bosses/glasshouse/glasshouse_p2_tendril_erupt.wav`
- [x] `bosses/glasshouse/glasshouse_p3_dome_shatter.wav`

## `bosses/harvester/`
- [x] `bosses/harvester/harvester_crane_slash.wav`
- [x] `bosses/harvester/harvester_crane_windup.wav`
- [x] `bosses/harvester/harvester_crusher_slam.wav`
- [x] `bosses/harvester/harvester_death_liberation.wav`
- [x] `bosses/harvester/harvester_idle_furnace.wav`
- [x] `bosses/harvester/harvester_intro_awaken.wav`
- [x] `bosses/harvester/harvester_missile_launch.wav`
- [x] `bosses/harvester/harvester_p2_open_furnace.wav`
- [x] `bosses/harvester/harvester_p2_slam_close.wav`
- [x] `bosses/harvester/harvester_p2_vacuum_loop.wav`
- [x] `bosses/harvester/harvester_stagger_overheat.wav`
- [x] `bosses/harvester/harvester_tread_roll.wav`

## `bosses/oasis/` *(Floor 4 Boss — B4 The Oasis Engine, wired in code, pending generation)*
- [x] `bosses/oasis/oasis_intro.wav`
- [x] `bosses/oasis/oasis_pump_loop.wav`
- [x] `bosses/oasis/oasis_leaf_windup.wav`
- [x] `bosses/oasis/oasis_leaf_sweep.wav`
- [x] `bosses/oasis/oasis_leaf_slam.wav`
- [x] `bosses/oasis/oasis_drill_rumble.wav`
- [x] `bosses/oasis/oasis_drill_burst.wav`
- [x] `bosses/oasis/oasis_drill_stuck.wav`
- [x] `bosses/oasis/oasis_drill_free.wav`
- [x] `bosses/oasis/oasis_stagger.wav`
- [x] `bosses/oasis/oasis_p2_storm_call.wav`
- [x] `bosses/oasis/oasis_p2_storm_loop.wav`
- [x] `bosses/oasis/oasis_p2_dive.wav`
- [x] `bosses/oasis/oasis_p2_burst_warning.wav`
- [x] `bosses/oasis/oasis_p2_burst.wav`
- [x] `bosses/oasis/oasis_p2_flushed_out.wav`
- [x] `bosses/oasis/oasis_p3_tanks_crack.wav`
- [x] `bosses/oasis/oasis_p3_tanks_burst.wav`
- [x] `bosses/oasis/oasis_p3_rain_loop.wav`
- [x] `bosses/oasis/oasis_p3_leaf_stuck.wav`
- [x] `bosses/oasis/oasis_p3_spout.wav`
- [x] `bosses/oasis/oasis_p3_drop_splash.wav`
- [x] `bosses/oasis/oasis_death_liberation.wav`

## `enemies_f1/care_pod/`
- [x] `enemies_f1/care_pod/carepod_death.wav`
- [x] `enemies_f1/care_pod/carepod_hop_land.wav`
- [x] `enemies_f1/care_pod/carepod_hop_takeoff.wav`
- [x] `enemies_f1/care_pod/carepod_nova_burst.wav`
- [x] `enemies_f1/care_pod/carepod_nova_windup.wav`

## `enemies_f1/compactor/`
- [x] `enemies_f1/compactor/compactor_bite_impact.wav`
- [x] `enemies_f1/compactor/compactor_death.wav`
- [x] `enemies_f1/compactor/compactor_hit.wav`
- [x] `enemies_f1/compactor/compactor_idle_chatter.wav`
- [x] `enemies_f1/compactor/compactor_telegraph_snap.wav`

## `enemies_f1/mulch_spitter/`
- [x] `enemies_f1/mulch_spitter/mulchspitter_death.wav`
- [x] `enemies_f1/mulch_spitter/mulchspitter_dome_break.wav`
- [x] `enemies_f1/mulch_spitter/mulchspitter_lob_fire.wav`
- [x] `enemies_f1/mulch_spitter/mulchspitter_lob_windup.wav`
- [x] `enemies_f1/mulch_spitter/mulchspitter_puddle_splat.wav`

## `enemies_f1/scrap_isopod/`
- [x] `enemies_f1/scrap_isopod/isopod_curl_enter.wav`
- [x] `enemies_f1/scrap_isopod/isopod_death.wav`
- [x] `enemies_f1/scrap_isopod/isopod_deflect_clang.wav`
- [x] `enemies_f1/scrap_isopod/isopod_roll_loop.wav`
- [x] `enemies_f1/scrap_isopod/isopod_uncurl_dizzy.wav`
- [x] `enemies_f1/scrap_isopod/isopod_wall_bounce.wav`

## `enemies_f1/weed_wacker/`
- [x] `enemies_f1/weed_wacker/weedwacker_charge_brake.wav`
- [x] `enemies_f1/weed_wacker/weedwacker_charge_loop.wav`
- [x] `enemies_f1/weed_wacker/weedwacker_charge_windup.wav`
- [x] `enemies_f1/weed_wacker/weedwacker_death.wav`
- [x] `enemies_f1/weed_wacker/weedwacker_hit.wav`
- [x] `enemies_f1/weed_wacker/weedwacker_stun_loop.wav`
- [x] `enemies_f1/weed_wacker/weedwacker_wallcrash.wav`

## `enemies_f1/sprinkler_spire/` *(NEW — N1, pending generation)*
- [x] `enemies_f1/sprinkler_spire/sprinkler_spin_windup.wav`
- [x] `enemies_f1/sprinkler_spire/sprinkler_spin_fire_loop.wav`
- [x] `enemies_f1/sprinkler_spire/sprinkler_arm_reverse.wav`
- [x] `enemies_f1/sprinkler_spire/sprinkler_overheat_vent.wav`
- [x] `enemies_f1/sprinkler_spire/sprinkler_hit.wav`
- [x] `enemies_f1/sprinkler_spire/sprinkler_death.wav`

## `enemies_f1/magnet_wench/` *(NEW — N3, pending generation)*
- [x] `enemies_f1/magnet_wench/magnetwench_hook_windup.wav`
- [x] `enemies_f1/magnet_wench/magnetwench_hook_launch.wav`
- [x] `enemies_f1/magnet_wench/magnetwench_hook_stuck.wav`
- [x] `enemies_f1/magnet_wench/magnetwench_chain_snap.wav`
- [x] `enemies_f1/magnet_wench/magnetwench_hit.wav`
- [x] `enemies_f1/magnet_wench/magnetwench_death.wav`

## `enemies_f1/crate_dropper/` *(NEW — N6, pending generation)*
- [x] `enemies_f1/crate_dropper/cratedropper_hover_loop.wav`
- [x] `enemies_f1/crate_dropper/cratedropper_drop_telegraph.wav`
- [x] `enemies_f1/crate_dropper/cratedropper_drop_release.wav`
- [x] `enemies_f1/crate_dropper/cratedropper_reload.wav`
- [x] `enemies_f1/crate_dropper/cratedropper_hit.wav`
- [x] `enemies_f1/crate_dropper/cratedropper_death.wav`

## `enemies_f1/thumper_pylon/` *(NEW — N8, pending generation)*
- [x] `enemies_f1/thumper_pylon/thumper_stomp_move.wav`
- [x] `enemies_f1/thumper_pylon/thumper_hoist_windup.wav`
- [x] `enemies_f1/thumper_pylon/thumper_slam_impact_ring.wav`
- [x] `enemies_f1/thumper_pylon/thumper_retract.wav`
- [x] `enemies_f1/thumper_pylon/thumper_jammed.wav`
- [x] `enemies_f1/thumper_pylon/thumper_hit.wav`
- [x] `enemies_f1/thumper_pylon/thumper_death.wav`

## `enemies_f1/scrap_magpie/` *(NEW — N13, pending generation)*
- [x] `enemies_f1/scrap_magpie/magpie_fly_loop.wav`
- [x] `enemies_f1/scrap_magpie/magpie_swoop_grab.wav`
- [x] `enemies_f1/scrap_magpie/magpie_bomb_windup.wav`
- [x] `enemies_f1/scrap_magpie/magpie_bomb_toss.wav`
- [x] `enemies_f1/scrap_magpie/magpie_feed_drop.wav`
- [x] `enemies_f1/scrap_magpie/magpie_beak_stuck.wav`
- [x] `enemies_f1/scrap_magpie/magpie_hit.wav`
- [x] `enemies_f1/scrap_magpie/magpie_death.wav`

## `enemies_f1/junk_hermit/` *(NEW — N15, pending generation)*
- [x] `enemies_f1/junk_hermit/hermit_walk_shuffle.wav`
- [x] `enemies_f1/junk_hermit/hermit_peek.wav`
- [x] `enemies_f1/junk_hermit/hermit_slam_windup.wav`
- [x] `enemies_f1/junk_hermit/hermit_slam_impact.wav`
- [x] `enemies_f1/junk_hermit/hermit_shell_off.wav`
- [x] `enemies_f1/junk_hermit/hermit_naked_run_loop.wav`
- [x] `enemies_f1/junk_hermit/hermit_dig_wear.wav`
- [x] `enemies_f1/junk_hermit/hermit_death.wav`

## `enemies_f2/aegis_canister/` *(N11 — 7 WAVs on disk)*
- [x] `enemies_f2/aegis_canister/aegis_block_zap.wav`
- [x] `enemies_f2/aegis_canister/aegis_death.wav`
- [x] `enemies_f2/aegis_canister/aegis_hit.wav`
- [x] `enemies_f2/aegis_canister/aegis_hum_loop.wav`
- [x] `enemies_f2/aegis_canister/aegis_pulse.wav`
- [x] `enemies_f2/aegis_canister/aegis_roll_loop.wav`
- [x] `enemies_f2/aegis_canister/aegis_shield_break.wav`

## `enemies_f2/bark_golem/`
- [x] `enemies_f2/bark_golem/barkgolem_block_hit.wav`
- [x] `enemies_f2/bark_golem/barkgolem_death_liberation.wav`
- [x] `enemies_f2/bark_golem/barkgolem_shield_bash.wav`
- [x] `enemies_f2/bark_golem/barkgolem_shield_break.wav`
- [x] `enemies_f2/bark_golem/barkgolem_slam_impact.wav`
- [x] `enemies_f2/bark_golem/barkgolem_slam_windup.wav`
- [x] `enemies_f2/bark_golem/barkgolem_stomp.wav`

## `enemies_f2/brood_hopper/`
- [x] `enemies_f2/brood_hopper/broodhopper_death.wav`
- [x] `enemies_f2/brood_hopper/broodhopper_idle_croak.wav`
- [x] `enemies_f2/brood_hopper/broodhopper_land_shake.wav`
- [x] `enemies_f2/brood_hopper/broodhopper_leap.wav`
- [x] `enemies_f2/brood_hopper/broodhopper_tadpole_pop.wav`

## `enemies_f2/glasswing/`
- [x] `enemies_f2/glasswing/glasswing_death.wav`
- [x] `enemies_f2/glasswing/glasswing_laser_lock.wav`
- [x] `enemies_f2/glasswing/glasswing_needle_volley.wav`
- [x] `enemies_f2/glasswing/glasswing_strafe_dash.wav`
- [x] `enemies_f2/glasswing/glasswing_wings_loop.wav`

## `enemies_f2/pitcher_mortar/`
- [x] `enemies_f2/pitcher_mortar/pitcher_aim_creak.wav`
- [x] `enemies_f2/pitcher_mortar/pitcher_charge_windup.wav`
- [x] `enemies_f2/pitcher_mortar/pitcher_death.wav`
- [x] `enemies_f2/pitcher_mortar/pitcher_fire_thoomp.wav`
- [x] `enemies_f2/pitcher_mortar/pitcher_idle_bubble.wav`
- [x] `enemies_f2/pitcher_mortar/pitcher_lid_snap.wav`

## `enemies_f2/pruner/`
- [x] `enemies_f2/pruner/pruner_bladelock.wav`
- [x] `enemies_f2/pruner/pruner_dash_xslash.wav`
- [x] `enemies_f2/pruner/pruner_death.wav`
- [x] `enemies_f2/pruner/pruner_doublesnap_cue.wav`
- [x] `enemies_f2/pruner/pruner_hit.wav`
- [x] `enemies_f2/pruner/pruner_idle_hydraulic.wav`
- [x] `enemies_f2/pruner/pruner_quicksnip.wav`

## `enemies_f2/sap_siphon/`
- [x] `enemies_f2/sap_siphon/siphon_death_mist.wav`
- [x] `enemies_f2/sap_siphon/siphon_glass_crack.wav`
- [x] `enemies_f2/sap_siphon/siphon_hover_loop.wav`
- [x] `enemies_f2/sap_siphon/siphon_tether_break.wav`
- [x] `enemies_f2/sap_siphon/siphon_tether_loop.wav`
- [x] `enemies_f2/sap_siphon/siphon_tether_windup.wav`

## `enemies_f2/thorn_rifleman/` *(N10 — 7 WAVs on disk)*
- [x] `enemies_f2/thorn_rifleman/rifleman_aim_break.wav`
- [x] `enemies_f2/thorn_rifleman/rifleman_aim_track.wav`
- [x] `enemies_f2/thorn_rifleman/rifleman_death.wav`
- [x] `enemies_f2/thorn_rifleman/rifleman_hit.wav`
- [x] `enemies_f2/thorn_rifleman/rifleman_lock_chime.wav`
- [x] `enemies_f2/thorn_rifleman/rifleman_rail_fire.wav`
- [x] `enemies_f2/thorn_rifleman/rifleman_scuttle.wav`

## `enemies_f2/valve_monk/` *(NEW — N17, pending generation)*
- [x] `enemies_f2/valve_monk/valvemonk_walk.wav`
- [x] `enemies_f2/valve_monk/valvemonk_valve_grab.wav`
- [x] `enemies_f2/valve_monk/valvemonk_valve_crank_loop.wav`
- [x] `enemies_f2/valve_monk/valvemonk_vent_blast.wav`
- [x] `enemies_f2/valve_monk/valvemonk_valve_reverse.wav`
- [x] `enemies_f2/valve_monk/valvemonk_wheel_spin_free.wav`
- [x] `enemies_f2/valve_monk/valvemonk_death.wav`

## `enemies_f2/mirror_lily/` *(NEW — N19, pending generation)*
- [x] `enemies_f2/mirror_lily/mirrorlily_drift_loop.wav`
- [x] `enemies_f2/mirror_lily/mirrorlily_reflect_chime.wav`
- [x] `enemies_f2/mirror_lily/mirrorlily_turned_spin.wav`
- [x] `enemies_f2/mirror_lily/mirrorlily_flash_windup.wav`
- [x] `enemies_f2/mirror_lily/mirrorlily_flash_fire.wav`
- [x] `enemies_f2/mirror_lily/mirrorlily_crack_daze.wav`
- [x] `enemies_f2/mirror_lily/mirrorlily_mend_chime.wav`
- [x] `enemies_f2/mirror_lily/mirrorlily_death.wav`

## `enemies_f2/vial_hauler/`
- [x] `enemies_f2/vial_hauler/vialhauler_death.wav`
- [x] `enemies_f2/vial_hauler/vialhauler_flask_shatter.wav`
- [x] `enemies_f2/vial_hauler/vialhauler_panic_run.wav`
- [x] `enemies_f2/vial_hauler/vialhauler_rack_explode.wav`
- [x] `enemies_f2/vial_hauler/vialhauler_salvo_throw.wav`
- [x] `enemies_f2/vial_hauler/vialhauler_strut.wav`

## `enemies_f3/bio_vat/`
- [x] `enemies_f3/bio_vat/biovat_death.wav`
- [x] `enemies_f3/bio_vat/biovat_laser_charge.wav`
- [x] `enemies_f3/bio_vat/biovat_laser_cooldown.wav`
- [x] `enemies_f3/bio_vat/biovat_laser_fire_loop.wav`
- [x] `enemies_f3/bio_vat/biovat_tank_shatter.wav`
- [x] `enemies_f3/bio_vat/biovat_turret_track.wav`

## `enemies_f3/canopy_crawler/`
- [x] `enemies_f3/canopy_crawler/crawler_antenna_ping.wav`
- [x] `enemies_f3/canopy_crawler/crawler_sporewall_blast.wav`
- [x] `enemies_f3/canopy_crawler/crawler_stomp.wav`
- [x] `enemies_f3/canopy_crawler/crawler_terrarium_break.wav`
- [x] `enemies_f3/canopy_crawler/crawler_thorn_needle.wav`

## `enemies_f3/lotus_tender/`
- [x] `enemies_f3/lotus_tender/lotustender_death.wav`
- [x] `enemies_f3/lotus_tender/lotustender_glass_wilt.wav`
- [x] `enemies_f3/lotus_tender/lotustender_idle_pollen.wav`
- [x] `enemies_f3/lotus_tender/lotustender_sanctuary_loop.wav`
- [x] `enemies_f3/lotus_tender/lotustender_sanctuary_open.wav`

## `enemies_f3/maw_weaver/`
- [x] `enemies_f3/maw_weaver/mawweaver_claw_rend.wav`
- [x] `enemies_f3/maw_weaver/mawweaver_death_collar_snap.wav`
- [x] `enemies_f3/maw_weaver/mawweaver_telegraph_crouch.wav`
- [x] `enemies_f3/maw_weaver/mawweaver_tendril_snap.wav`

## `enemies_f3/pollen_gyro/` *(NEW — N2, pending generation)*
- [x] `enemies_f3/pollen_gyro/pollengyro_hover_loop.wav`
- [x] `enemies_f3/pollen_gyro/pollengyro_orbit_contract.wav`
- [x] `enemies_f3/pollen_gyro/pollengyro_orbit_burst_ring.wav`
- [x] `enemies_f3/pollen_gyro/pollengyro_pod_break.wav`
- [x] `enemies_f3/pollen_gyro/pollengyro_hit.wav`
- [x] `enemies_f3/pollen_gyro/pollengyro_death.wav`

## `enemies_f3/prism_scarab/`
- [x] `enemies_f3/prism_scarab/scarab_chrome_shimmer.wav`
- [x] `enemies_f3/prism_scarab/scarab_close_snap.wav`
- [x] `enemies_f3/prism_scarab/scarab_flip_stagger.wav`
- [x] `enemies_f3/prism_scarab/scarab_prism_beam_loop.wav`
- [x] `enemies_f3/prism_scarab/scarab_prism_open.wav`
- [x] `enemies_f3/prism_scarab/scarab_reflect_deflect.wav`

## `enemies_f3/shear_stag/`
- [x] `enemies_f3/shear_stag/shearstag_charge_grind.wav`
- [x] `enemies_f3/shear_stag/shearstag_floor_stuck.wav`
- [x] `enemies_f3/shear_stag/shearstag_mandible_clack.wav`
- [x] `enemies_f3/shear_stag/shearstag_pincer_slam.wav`

## `enemies_f4/cholla_burr/`
- [x] `enemies_f4/cholla_burr/cholla_burr_shake.wav`
- [x] `enemies_f4/cholla_burr/cholla_burr_stick.wav`
- [x] `enemies_f4/cholla_burr/cholla_death.wav`
- [x] `enemies_f4/cholla_burr/cholla_hit.wav`
- [x] `enemies_f4/cholla_burr/cholla_regrow.wav`
- [x] `enemies_f4/cholla_burr/cholla_scuttle_loop.wav`
- [x] `enemies_f4/cholla_burr/cholla_throw.wav`
- [x] `enemies_f4/cholla_burr/cholla_throw_windup.wav`

## `enemies_f4/night_cereus/`
- [x] `enemies_f4/night_cereus/cereus_aim.wav`
- [x] `enemies_f4/night_cereus/cereus_close.wav`
- [x] `enemies_f4/night_cereus/cereus_death.wav`
- [x] `enemies_f4/night_cereus/cereus_fire.wav`
- [x] `enemies_f4/night_cereus/cereus_glide_loop.wav`
- [x] `enemies_f4/night_cereus/cereus_hit.wav`
- [x] `enemies_f4/night_cereus/cereus_open.wav`
- [x] `enemies_f4/night_cereus/cereus_wilt.wav`

## `enemies_f4/saguaro_bruiser/`
- [x] `enemies_f4/saguaro_bruiser/bruiser_arm_break.wav`
- [x] `enemies_f4/saguaro_bruiser/bruiser_clap.wav`
- [x] `enemies_f4/saguaro_bruiser/bruiser_death.wav`
- [x] `enemies_f4/saguaro_bruiser/bruiser_hit.wav`
- [x] `enemies_f4/saguaro_bruiser/bruiser_hook_swing.wav`
- [x] `enemies_f4/saguaro_bruiser/bruiser_hook_windup.wav`
- [x] `enemies_f4/saguaro_bruiser/bruiser_slam_impact.wav`
- [x] `enemies_f4/saguaro_bruiser/bruiser_slam_windup.wav`
- [x] `enemies_f4/saguaro_bruiser/bruiser_stomp_loop.wav`

## `enemies_f4/tumble_drone/`
- [x] `enemies_f4/tumble_drone/tumble_death.wav`
- [x] `enemies_f4/tumble_drone/tumble_dizzy_loop.wav`
- [x] `enemies_f4/tumble_drone/tumble_drift_loop.wav`
- [x] `enemies_f4/tumble_drone/tumble_hit.wav`
- [x] `enemies_f4/tumble_drone/tumble_hit_back.wav`
- [x] `enemies_f4/tumble_drone/tumble_roll_loop.wav`
- [x] `enemies_f4/tumble_drone/tumble_roll_windup.wav`
- [x] `enemies_f4/tumble_drone/tumble_stop.wav`

## `hub/`
- [x] `hub/hub_biospring_loop.wav`
- [x] `hub/hub_blacksmith_anvil.wav`
- [x] `hub/hub_blacksmith_upgrade.wav`
- [x] `hub/hub_elevator_clank.wav`
- [x] `hub/hub_lantern_flicker.wav`
- [x] `hub/hub_shaman_chimes.wav`
- [x] `hub/hub_shaman_mask_equip.wav`
- [x] `hub/hub_tree_hum_loop.wav`
- [x] `hub/plant_liberate_chime.wav`

## `music/`
- [x] `music/music_boss_harvester.wav`
- [x] `music/music_boss_oasis.wav`
- [x] `music/music_floor1_combat.wav`

## `player/fast/`
- [x] `player/fast/fast_dash_quick.wav`
- [x] `player/fast/fast_hit.wav`
- [x] `player/fast/fast_special_burst.wav`
- [x] `player/fast/fast_strike_1.wav`
- [x] `player/fast/fast_strike_2.wav`

## `player/mid/`
- [x] `player/mid/mid_dash.wav`
- [x] `player/mid/mid_hit.wav`
- [x] `player/mid/mid_special.wav`
- [x] `player/mid/mid_strike_1.wav`
- [x] `player/mid/mid_strike_2.wav`

## `player/rose/` *(Briar Rose — dedicated set, currently reuses `player/fast/`)*
- [x] `player/rose/rose_footstep_light.wav`
- [x] `player/rose/rose_dash_petalstep.wav`
- [x] `player/rose/rose_perfect_dodge.wav`
- [x] `player/rose/rose_combo1_thrust.wav`
- [x] `player/rose/rose_combo2_cut.wav`
- [x] `player/rose/rose_combo3_flurry.wav`
- [x] `player/rose/rose_combo4_pirouette.wav`
- [x] `player/rose/rose_dash_fleche.wav`
- [x] `player/rose/rose_lance_charge_loop.wav`
- [x] `player/rose/rose_lance_release.wav`
- [x] `player/rose/rose_tempest_loop.wav`
- [x] `player/rose/rose_tempest_reflect.wav`
- [x] `player/rose/rose_bud_plant.wav`
- [x] `player/rose/rose_bud_bloom.wav`
- [x] `player/rose/rose_hit_light.wav`
- [x] `player/rose/rose_death.wav`

## `player/stalker/` *(Bamboo Stalker — dedicated set, currently reuses `player/mid/`)*
- [x] `player/stalker/stalker_footstep_cane.wav`
- [x] `player/stalker/stalker_dash_lowstep.wav`
- [x] `player/stalker/stalker_combo1_thrust.wav`
- [x] `player/stalker/stalker_combo2_sweep.wav`
- [x] `player/stalker/stalker_combo3_whirl.wav`
- [x] `player/stalker/stalker_combo4_skychop.wav`
- [x] `player/stalker/stalker_dash_lowreap.wav`
- [x] `player/stalker/stalker_tip_sweetspot.wav`
- [x] `player/stalker/stalker_vault_charge_loop.wav`
- [x] `player/stalker/stalker_vault_leap.wav`
- [x] `player/stalker/stalker_vault_land_stab.wav`
- [x] `player/stalker/stalker_grove_twirl.wav`
- [x] `player/stalker/stalker_grove_erupt.wav`
- [x] `player/stalker/stalker_grove_whip.wav`
- [x] `player/stalker/stalker_hit_light.wav`
- [x] `player/stalker/stalker_death.wav`

## `player/sprout/` *(Intro Form — pending generation)*
- [x] `player/sprout/sprout_footstep_tiny.wav`
- [x] `player/sprout/sprout_punch_1.wav`
- [x] `player/sprout/sprout_punch_2.wav`
- [x] `player/sprout/sprout_punch_3.wav`
- [x] `player/sprout/sprout_tumble_dash.wav`
- [x] `player/sprout/sprout_hit_flinch.wav`
- [x] `player/sprout/sprout_fall_quiet.wav`

## `player/tank/`
- [x] `player/tank/tank_combo1_cleave.wav`
- [x] `player/tank/tank_combo2_reverse.wav`
- [x] `player/tank/tank_combo3_slam.wav`
- [x] `player/tank/tank_combo3_windup.wav`
- [x] `player/tank/tank_dash_recover.wav`
- [x] `player/tank/tank_dash_rootstep.wav`
- [x] `player/tank/tank_dash_uppercut.wav`
- [x] `player/tank/tank_death_collapse.wav`
- [x] `player/tank/tank_footstep_wood.wav`
- [x] `player/tank/tank_heavy_charge_loop.wav`
- [x] `player/tank/tank_heavy_charge_ready.wav`
- [x] `player/tank/tank_heavy_release_slam.wav`
- [x] `player/tank/tank_hit_heavy.wav`
- [x] `player/tank/tank_hit_light.wav`
- [x] `player/tank/tank_idle_creak.wav`
- [x] `player/tank/tank_interact_freeplant.wav`
- [x] `player/tank/tank_interact_trademask.wav`
- [x] `player/tank/tank_rebirth_rise.wav`
- [x] `player/tank/tank_special_rootslam.wav`
- [x] `player/tank/tank_special_windup.wav`

## `shared/`
- [x] `shared/noon_flare.wav`
- [x] `shared/noon_warning.wav`
- [x] `shared/shared_armor_deflect.wav`
- [x] `shared/shared_enemy_spawn.wav`
- [x] `shared/shared_glass_crack.wav`
- [x] `shared/shared_glass_shatter.wav`
- [x] `shared/shared_hitstop_subthud.wav`
- [x] `shared/shared_hybrid_liberate.wav`
- [x] `shared/shared_maul_impact_heavy.wav`
- [x] `shared/shared_maul_impact_light.wav`
- [x] `shared/shared_maul_impact_mid.wav`
- [x] `shared/shared_pickup_scrap.wav`
- [x] `shared/shared_pickup_seed.wav`
- [x] `shared/shared_player_spawn.wav`
- [x] `shared/shared_robot_death.wav`

## `ui/`
- [x] `ui/ui_back.wav`
- [x] `ui/ui_banner_cleared.wav`
- [x] `ui/ui_banner_reabsorbed.wav`
- [x] `ui/ui_boon_choose.wav`
- [x] `ui/ui_boon_open.wav`
- [x] `ui/ui_confirm.wav`
- [x] `ui/ui_hover.wav`
- [x] `ui/ui_tab_switch.wav`
- [x] `ui/ui_trade_denied.wav`
- [x] `ui/ui_trade_forge.wav`
- [x] `ui/ui_trade_mask.wav`
