class_name EnemyAudioController
extends Node3D
## Spatial 3D audio controller for Forest Return enemies & bosses.
## Auto-attaches via EnemyBase and reacts to state_machine.state_changed,
## hurtbox.hit_deflected, health.damaged, and health.died.

const MAX_DISTANCE := 55.0
const BOSS_MAX_DISTANCE := 65.0
const DEFAULT_UNIT_SIZE := 18.0
const BOSS_UNIT_SIZE := 20.0
const DEFAULT_POOL_SIZE := 4

# Shared fallback cues
const SFX_SHARED_ROBOT_DEATH := preload("res://assets/audio/shared/shared_robot_death.wav")
const SFX_SHARED_DEFLECT := preload("res://assets/audio/shared/shared_armor_deflect.wav")
const SFX_SHARED_SPAWN := preload("res://assets/audio/shared/shared_enemy_spawn.wav")
const SFX_SHARED_GLASS_CRACK := preload("res://assets/audio/shared/shared_glass_crack.wav")
const SFX_SHARED_GLASS_SHATTER := preload("res://assets/audio/shared/shared_glass_shatter.wav")
const SFX_SPRINKLER_ARM_REVERSE := preload("res://assets/audio/enemies_f1/sprinkler_spire/sprinkler_arm_reverse.wav")
const SFX_SPRINKLER_HIT := preload("res://assets/audio/enemies_f1/sprinkler_spire/sprinkler_hit.wav")
const SFX_MAGNET_CHAIN_SNAP := preload("res://assets/audio/enemies_f1/magnet_wench/magnetwench_chain_snap.wav")

# Hit cues for enemies that take hits without ever entering a Hit_React state.
const HIT_CUES := {
	"weed_wacker": preload("res://assets/audio/enemies_f1/weed_wacker/weedwacker_hit.wav"),
	"magnet_wench": preload("res://assets/audio/enemies_f1/magnet_wench/magnetwench_hit.wav"),
	"pollen_gyro": preload("res://assets/audio/enemies_f3/pollen_gyro/pollengyro_hit.wav"),
	"cholla_burr": preload("res://assets/audio/enemies_f4/cholla_burr/cholla_hit.wav"),
	"tumble_drone": preload("res://assets/audio/enemies_f4/tumble_drone/tumble_hit.wav"),
	"saguaro_bruiser": preload("res://assets/audio/enemies_f4/saguaro_bruiser/bruiser_hit.wav"),
	"collector": preload("res://assets/audio/enemies_f2/pruner/pruner_hit.wav"),
	"night_cereus": preload("res://assets/audio/enemies_f4/night_cereus/cereus_hit.wav"),
}

# Exact state -> audio cue maps per archetype.
# Prefix "loop:" plays on the dedicated looping AudioStreamPlayer3D until state exits.
const ARCHETYPE_MAP := {
	"compactor": {
		&"Idle": "loop:res://assets/audio/enemies_f1/compactor/compactor_idle_chatter.wav",
		&"Attack_Telegraph": "res://assets/audio/enemies_f1/compactor/compactor_telegraph_snap.wav",
		&"Attack_LeapBite": "res://assets/audio/enemies_f1/compactor/compactor_bite_impact.wav",
		&"Scrap_Feast": "res://assets/audio/enemies_f1/compactor/compactor_bite_impact.wav",
		&"Scrap_Spit": "res://assets/audio/enemies_f1/compactor/compactor_telegraph_snap.wav",
		&"Stagger_Knockback": "res://assets/audio/enemies_f1/compactor/compactor_hit.wav",
		&"Hit_React": "res://assets/audio/enemies_f1/compactor/compactor_hit.wav",
		&"Death": "res://assets/audio/enemies_f1/compactor/compactor_death.wav",
	},
	"scrap_magpie": {
		&"Fly_Move": "loop:res://assets/audio/enemies_f1/scrap_magpie/magpie_fly_loop.wav",
		&"Carry_Move": "loop:res://assets/audio/enemies_f1/scrap_magpie/magpie_fly_loop.wav",
		&"Swoop_Grab": "res://assets/audio/enemies_f1/scrap_magpie/magpie_swoop_grab.wav",
		&"Feed_Drop": "res://assets/audio/enemies_f1/scrap_magpie/magpie_feed_drop.wav",
		&"Bomb_Windup": "res://assets/audio/enemies_f1/scrap_magpie/magpie_bomb_windup.wav",
		&"Bomb_Toss": "res://assets/audio/enemies_f1/scrap_magpie/magpie_bomb_toss.wav",
		&"Beak_Stuck": "res://assets/audio/enemies_f1/scrap_magpie/magpie_beak_stuck.wav",
		&"Scratch": "res://assets/audio/enemies_f1/scrap_magpie/magpie_feed_drop.wav",
		&"Hit_React": "res://assets/audio/enemies_f1/scrap_magpie/magpie_hit.wav",
		&"Death": "res://assets/audio/enemies_f1/scrap_magpie/magpie_death.wav",
	},
	"lotus_tender": {
		&"Idle": "loop:res://assets/audio/enemies_f3/lotus_tender/lotustender_idle_pollen.wav",
		&"Sanctuary_Open": "res://assets/audio/enemies_f3/lotus_tender/lotustender_sanctuary_open.wav",
		&"Sanctuary_Channel": "loop:res://assets/audio/enemies_f3/lotus_tender/lotustender_sanctuary_loop.wav",
		&"Pollen_Swipe": "res://assets/audio/enemies_f3/maw_weaver/mawweaver_tendril_snap.wav",
		&"Glass_Break": "res://assets/audio/enemies_f3/lotus_tender/lotustender_glass_wilt.wav",
		&"Death": "res://assets/audio/enemies_f3/lotus_tender/lotustender_death.wav",
	},
	"bio_vat_sentinel": {
		&"Tripod_Walk": "res://assets/audio/enemies_f3/bio_vat/biovat_turret_track.wav",
		&"Laser_Charge": "res://assets/audio/enemies_f3/bio_vat/biovat_laser_charge.wav",
		&"Laser_Sweep": "loop:res://assets/audio/enemies_f3/bio_vat/biovat_laser_fire_loop.wav",
		&"Laser_Cooldown": "res://assets/audio/enemies_f3/bio_vat/biovat_laser_cooldown.wav",
		&"Vat_Break": "res://assets/audio/enemies_f3/bio_vat/biovat_tank_shatter.wav",
		&"Death": "res://assets/audio/enemies_f3/bio_vat/biovat_death.wav",
	},
	"pollen_gyro": {
		&"Idle_Hover": "loop:res://assets/audio/enemies_f3/pollen_gyro/pollengyro_hover_loop.wav",
		&"Orbit_Contract": "res://assets/audio/enemies_f3/pollen_gyro/pollengyro_orbit_contract.wav",
		&"Orbit_BurstRing": "res://assets/audio/enemies_f3/pollen_gyro/pollengyro_orbit_burst_ring.wav",
		&"PodBreak_Recoil": "res://assets/audio/enemies_f3/pollen_gyro/pollengyro_pod_break.wav",
		&"Death": "res://assets/audio/enemies_f3/pollen_gyro/pollengyro_death.wav",
	},
	"prism_scarab": {
		&"Idle": "loop:res://assets/audio/enemies_f3/prism_scarab/scarab_chrome_shimmer.wav",
		&"Shell_Brace": "res://assets/audio/enemies_f3/prism_scarab/scarab_reflect_deflect.wav",
		&"Prism_Open": "res://assets/audio/enemies_f3/prism_scarab/scarab_prism_open.wav",
		&"Prism_Burst": "loop:res://assets/audio/enemies_f3/prism_scarab/scarab_prism_beam_loop.wav",
		&"Prism_Close": "res://assets/audio/enemies_f3/prism_scarab/scarab_close_snap.wav",
		&"Stagger_Exposed": "res://assets/audio/enemies_f3/prism_scarab/scarab_flip_stagger.wav",
		&"Death": "res://assets/audio/bosses/glasshouse/glasshouse_p3_dome_shatter.wav",
	},
	"mirror_lily": {
		&"Idle": "loop:res://assets/audio/enemies_f2/mirror_lily/mirrorlily_drift_loop.wav",
		&"Drift_Move": "loop:res://assets/audio/enemies_f2/mirror_lily/mirrorlily_drift_loop.wav",
		&"Mirror_Hold": "res://assets/audio/enemies_f2/mirror_lily/mirrorlily_reflect_chime.wav",
		&"Turned": "res://assets/audio/enemies_f2/mirror_lily/mirrorlily_turned_spin.wav",
		&"Flash_Windup": "res://assets/audio/enemies_f2/mirror_lily/mirrorlily_flash_windup.wav",
		&"Flash_Fire": "res://assets/audio/enemies_f2/mirror_lily/mirrorlily_flash_fire.wav",
		&"Crack_Daze": "res://assets/audio/enemies_f2/mirror_lily/mirrorlily_crack_daze.wav",
		&"Mend": "res://assets/audio/enemies_f2/mirror_lily/mirrorlily_mend_chime.wav",
		&"Death": "res://assets/audio/enemies_f2/mirror_lily/mirrorlily_death.wav",
	},
	"crate_dropper": {
		&"Idle": "loop:res://assets/audio/enemies_f1/crate_dropper/cratedropper_hover_loop.wav",
		&"Hover_Move": "loop:res://assets/audio/enemies_f1/crate_dropper/cratedropper_hover_loop.wav",
		&"Drop_Telegraph": "res://assets/audio/enemies_f1/crate_dropper/cratedropper_drop_telegraph.wav",
		&"Drop_Release": "res://assets/audio/enemies_f1/crate_dropper/cratedropper_drop_release.wav",
		&"Reload": "res://assets/audio/enemies_f1/crate_dropper/cratedropper_reload.wav",
		&"Hit_React": "res://assets/audio/enemies_f1/crate_dropper/cratedropper_hit.wav",
		&"Death": "res://assets/audio/enemies_f1/crate_dropper/cratedropper_death.wav",
	},
	"thumper_pylon": {
		&"Move_Stomp": "loop:res://assets/audio/enemies_f1/thumper_pylon/thumper_stomp_move.wav",
		&"Slam_HoistWindup": "res://assets/audio/enemies_f1/thumper_pylon/thumper_hoist_windup.wav",
		&"Slam_ImpactRing": "res://assets/audio/enemies_f1/thumper_pylon/thumper_slam_impact_ring.wav",
		&"Slam_Retract": "res://assets/audio/enemies_f1/thumper_pylon/thumper_retract.wav",
		&"Jammed": "res://assets/audio/enemies_f1/thumper_pylon/thumper_jammed.wav",
		&"Hit_React": "res://assets/audio/enemies_f1/thumper_pylon/thumper_hit.wav",
		&"Death": "res://assets/audio/enemies_f1/thumper_pylon/thumper_death.wav",
	},
	"junk_hermit": {
		&"Walk": "loop:res://assets/audio/enemies_f1/junk_hermit/hermit_walk_shuffle.wav",
		&"Peek": "res://assets/audio/enemies_f1/junk_hermit/hermit_peek.wav",
		&"Slam_Windup": "res://assets/audio/enemies_f1/junk_hermit/hermit_slam_windup.wav",
		&"Slam": "res://assets/audio/enemies_f1/junk_hermit/hermit_slam_impact.wav",
		&"Shell_Off": "res://assets/audio/enemies_f1/junk_hermit/hermit_shell_off.wav",
		&"Naked_Run": "loop:res://assets/audio/enemies_f1/junk_hermit/hermit_naked_run_loop.wav",
		&"Dig": "res://assets/audio/enemies_f1/junk_hermit/hermit_dig_wear.wav",
		&"Wear_Struggle": "res://assets/audio/enemies_f1/junk_hermit/hermit_dig_wear.wav",
		&"Hit_React": "res://assets/audio/enemies_f1/junk_hermit/hermit_shell_off.wav",
		&"Death": "res://assets/audio/enemies_f1/junk_hermit/hermit_death.wav",
	},
	"cholla_burr": {
		&"Scuttle": "loop:res://assets/audio/enemies_f4/cholla_burr/cholla_scuttle_loop.wav",
		&"Throw_Windup": "res://assets/audio/enemies_f4/cholla_burr/cholla_throw_windup.wav",
		&"Throw": "res://assets/audio/enemies_f4/cholla_burr/cholla_throw.wav",
		&"Regrow": "res://assets/audio/enemies_f4/cholla_burr/cholla_regrow.wav",
		&"Death": "res://assets/audio/enemies_f4/cholla_burr/cholla_death.wav",
	},
	"tumble_drone": {
		&"Drift": "loop:res://assets/audio/enemies_f4/tumble_drone/tumble_drift_loop.wav",
		&"Roll_Windup": "res://assets/audio/enemies_f4/tumble_drone/tumble_roll_windup.wav",
		&"Roll_AttackLoop": "loop:res://assets/audio/enemies_f4/tumble_drone/tumble_roll_loop.wav",
		&"Roll_Stop": "res://assets/audio/enemies_f4/tumble_drone/tumble_stop.wav",
		&"Dizzy": "loop:res://assets/audio/enemies_f4/tumble_drone/tumble_dizzy_loop.wav",
		&"Death": "res://assets/audio/enemies_f4/tumble_drone/tumble_death.wav",
	},
	"saguaro_bruiser": {
		&"Walk": "loop:res://assets/audio/enemies_f4/saguaro_bruiser/bruiser_stomp_loop.wav",
		&"Hook_Windup": "res://assets/audio/enemies_f4/saguaro_bruiser/bruiser_hook_windup.wav",
		&"Hook": "res://assets/audio/enemies_f4/saguaro_bruiser/bruiser_hook_swing.wav",
		&"Slam_Windup": "res://assets/audio/enemies_f4/saguaro_bruiser/bruiser_slam_windup.wav",
		&"Slam": "res://assets/audio/enemies_f4/saguaro_bruiser/bruiser_slam_impact.wav",
		&"Clap_Windup": "res://assets/audio/enemies_f4/saguaro_bruiser/bruiser_slam_windup.wav",
		&"Clap": "res://assets/audio/enemies_f4/saguaro_bruiser/bruiser_clap.wav",
		&"Arm_Break": "res://assets/audio/enemies_f4/saguaro_bruiser/bruiser_arm_break.wav",
		&"Death": "res://assets/audio/enemies_f4/saguaro_bruiser/bruiser_death.wav",
	},
	"night_cereus": {
		&"Walk": "loop:res://assets/audio/enemies_f4/night_cereus/cereus_glide_loop.wav",
		&"Open": "res://assets/audio/enemies_f4/night_cereus/cereus_open.wav",
		&"Aim": "res://assets/audio/enemies_f4/night_cereus/cereus_aim.wav",
		&"Fire": "res://assets/audio/enemies_f4/night_cereus/cereus_fire.wav",
		&"Close": "res://assets/audio/enemies_f4/night_cereus/cereus_close.wav",
		&"Wilt": "res://assets/audio/enemies_f4/night_cereus/cereus_wilt.wav",
		&"Death": "res://assets/audio/enemies_f4/night_cereus/cereus_death.wav",
	},
	"weed_wacker": {
		&"Charge_Windup": "res://assets/audio/enemies_f1/weed_wacker/weedwacker_charge_windup.wav",
		&"Charge_Run": "loop:res://assets/audio/enemies_f1/weed_wacker/weedwacker_charge_loop.wav",
		&"Charge_Brake": "res://assets/audio/enemies_f1/weed_wacker/weedwacker_charge_brake.wav",
		&"WallCrash_Impact": "res://assets/audio/enemies_f1/weed_wacker/weedwacker_wallcrash.wav",
		&"Saw_Wedged": "loop:res://assets/audio/enemies_f1/weed_wacker/weedwacker_stun_loop.wav",
		&"Spin_Windup": "res://assets/audio/enemies_f1/weed_wacker/weedwacker_charge_windup.wav",
		&"Spin_Attack": "res://assets/audio/enemies_f1/weed_wacker/weedwacker_charge_brake.wav",
		&"WallCrash_StunLoop": "loop:res://assets/audio/enemies_f1/weed_wacker/weedwacker_stun_loop.wav",
		&"Death": "res://assets/audio/enemies_f1/weed_wacker/weedwacker_death.wav",
	},
	"sprinkler_spire": {
		&"Spin_Windup": "res://assets/audio/enemies_f1/sprinkler_spire/sprinkler_spin_windup.wav",
		&"Spin_FireLoop": "loop:res://assets/audio/enemies_f1/sprinkler_spire/sprinkler_spin_fire_loop.wav",
		&"Overheat_Vent": "res://assets/audio/enemies_f1/sprinkler_spire/sprinkler_overheat_vent.wav",
		&"Hit_React": "res://assets/audio/enemies_f1/sprinkler_spire/sprinkler_hit.wav",
		&"Death": "res://assets/audio/enemies_f1/sprinkler_spire/sprinkler_death.wav",
	},
	"magnet_wench": {
		&"Hook_Windup": "res://assets/audio/enemies_f1/magnet_wench/magnetwench_hook_windup.wav",
		&"Hook_LaunchAndPull": "res://assets/audio/enemies_f1/magnet_wench/magnetwench_hook_launch.wav",
		&"Hook_MissStuck": "res://assets/audio/enemies_f1/magnet_wench/magnetwench_hook_stuck.wav",
		&"Death": "res://assets/audio/enemies_f1/magnet_wench/magnetwench_death.wav",
	},
	"mulch_spitter": {
		&"Attack_Windup": "res://assets/audio/enemies_f1/mulch_spitter/mulchspitter_lob_windup.wav",
		&"Attack_Lob": "res://assets/audio/enemies_f1/mulch_spitter/mulchspitter_lob_fire.wav",
		&"Panic_Splash": "res://assets/audio/enemies_f1/mulch_spitter/mulchspitter_lob_windup.wav",
		&"DomeBreak_Stagger": "res://assets/audio/enemies_f1/mulch_spitter/mulchspitter_dome_break.wav",
		&"Death": "res://assets/audio/enemies_f1/mulch_spitter/mulchspitter_death.wav",
	},
	"scrap_isopod": {
		&"Curl_Enter": "res://assets/audio/enemies_f1/scrap_isopod/isopod_curl_enter.wav",
		&"Roll_ChargeWindup": "loop:res://assets/audio/enemies_f1/scrap_isopod/isopod_roll_loop.wav",
		&"Slam_Windup": "res://assets/audio/enemies_f1/scrap_isopod/isopod_curl_enter.wav",
		&"Slam_Land": "res://assets/audio/enemies_f1/scrap_isopod/isopod_wall_bounce.wav",
		&"Roll_AttackLoop": "loop:res://assets/audio/enemies_f1/scrap_isopod/isopod_roll_loop.wav",
		&"Roll_WallBounce": "res://assets/audio/enemies_f1/scrap_isopod/isopod_wall_bounce.wav",
		&"Roll_Deflect": "res://assets/audio/enemies_f1/scrap_isopod/isopod_deflect_clang.wav",
		&"Uncurl_DizzyLoop": "loop:res://assets/audio/enemies_f1/scrap_isopod/isopod_uncurl_dizzy.wav",
		&"Death": "res://assets/audio/enemies_f1/scrap_isopod/isopod_death.wav",
	},
	"care_pod": {
		&"Hop_Takeoff": "res://assets/audio/enemies_f1/care_pod/carepod_hop_takeoff.wav",
		&"Hop_Land": "res://assets/audio/enemies_f1/care_pod/carepod_hop_land.wav",
		&"Nova_PlantWindup": "res://assets/audio/enemies_f1/care_pod/carepod_nova_windup.wav",
		&"Nova_Burst": "res://assets/audio/enemies_f1/care_pod/carepod_nova_burst.wav",
		&"Kicked": "res://assets/audio/enemies_f1/care_pod/carepod_hop_takeoff.wav",
		&"Steam_Out": "res://assets/audio/enemies_f1/care_pod/carepod_hop_land.wav",
		&"Death": "res://assets/audio/enemies_f1/care_pod/carepod_death.wav",
	},
	"collector": {
		&"Lunge_Windup": "res://assets/audio/enemies_f2/pruner/pruner_doublesnap_cue.wav",
		&"Lunge_Dash": "res://assets/audio/enemies_f2/pruner/pruner_dash_xslash.wav",
		&"Lunge_Stuck": "res://assets/audio/enemies_f2/pruner/pruner_bladelock.wav",
		&"Sweep": "res://assets/audio/enemies_f1/weed_wacker/weedwacker_charge_windup.wav",
		&"Intro": "res://assets/audio/bosses/harvester/harvester_crane_windup.wav",
		&"Combo": "res://assets/audio/enemies_f4/saguaro_bruiser/bruiser_hook_windup.wav",
		&"Hook": "res://assets/audio/enemies_f1/magnet_wench/magnetwench_hook_windup.wav",
		&"Disc": "res://assets/audio/enemies_f2/pruner/pruner_doublesnap_cue.wav",
		&"Leap": "res://assets/audio/enemies_f4/saguaro_bruiser/bruiser_slam_windup.wav",
		&"Drain": "loop:res://assets/audio/bosses/oasis/oasis_pump_loop.wav",
		&"Stagger": "res://assets/audio/bosses/harvester/harvester_stagger_overheat.wav",
		&"Rage": "res://assets/audio/bosses/harvester/harvester_p2_open_furnace.wav",
		&"Flee": "res://assets/audio/enemies_f1/weed_wacker/weedwacker_wallcrash.wav",
		&"Death": "res://assets/audio/enemies_f2/pruner/pruner_death.wav",
	},
	"harvester": {
		&"Intro_Awaken": "res://assets/audio/bosses/harvester/harvester_intro_awaken.wav",
		&"Idle": "loop:res://assets/audio/bosses/harvester/harvester_idle_furnace.wav",
		&"Move_TreadRoll": "loop:res://assets/audio/bosses/harvester/harvester_tread_roll.wav",
		&"P1_CraneSweep_Windup": "res://assets/audio/bosses/harvester/harvester_crane_windup.wav",
		&"P1_CraneSweep_Slash": "res://assets/audio/bosses/harvester/harvester_crane_slash.wav",
		&"P1_CrusherSlam": "res://assets/audio/bosses/harvester/harvester_crusher_slam.wav",
		&"P1_MissileBarrage": "res://assets/audio/bosses/harvester/harvester_missile_launch.wav",
		&"P2_Transition_OpenFurnace": "res://assets/audio/bosses/harvester/harvester_p2_open_furnace.wav",
		&"P2_VacuumPull_Loop": "loop:res://assets/audio/bosses/harvester/harvester_p2_vacuum_loop.wav",
		&"P2_FurnaceSlam_Close": "res://assets/audio/bosses/harvester/harvester_p2_slam_close.wav",
		&"Stagger_Overheat": "res://assets/audio/bosses/harvester/harvester_stagger_overheat.wav",
		&"P1_CraneSweep_Reverse": "res://assets/audio/bosses/harvester/harvester_crane_slash.wav",
		&"Tread_Charge": "res://assets/audio/bosses/harvester/harvester_crane_windup.wav",
		&"Wall_Crash": "res://assets/audio/bosses/harvester/harvester_crusher_slam.wav",
		&"Slag_Mortar": "res://assets/audio/bosses/harvester/harvester_missile_launch.wav",
		&"P2_FlameSweep": "res://assets/audio/bosses/harvester/harvester_p2_open_furnace.wav",
		&"PartBreak_Recoil": "res://assets/audio/bosses/harvester/harvester_p2_slam_close.wav",
		&"Vent_Winded": "res://assets/audio/bosses/harvester/harvester_stagger_overheat.wav",
		&"Death_PlantLiberation": "res://assets/audio/bosses/harvester/harvester_death_liberation.wav",
	},
	"pruner": {
		&"Idle": "loop:res://assets/audio/enemies_f2/pruner/pruner_idle_hydraulic.wav",
		&"DashSlash_DoubleSnap": "res://assets/audio/enemies_f2/pruner/pruner_doublesnap_cue.wav",
		&"DashSlash_XCross": "res://assets/audio/enemies_f2/pruner/pruner_dash_xslash.wav",
		&"DashSlash_BladeLock": "res://assets/audio/enemies_f2/pruner/pruner_bladelock.wav",
		&"QuickSnip_Melee": "res://assets/audio/enemies_f2/pruner/pruner_quicksnip.wav",
		&"Hit_React": "res://assets/audio/enemies_f2/pruner/pruner_hit.wav",
		&"Death": "res://assets/audio/enemies_f2/pruner/pruner_death.wav",
	},
	"sap_siphon": {
		&"Idle_Hover": "loop:res://assets/audio/enemies_f2/sap_siphon/siphon_hover_loop.wav",
		&"Tether_Windup": "res://assets/audio/enemies_f2/sap_siphon/siphon_tether_windup.wav",
		&"Tether_ChannelLoop": "loop:res://assets/audio/enemies_f2/sap_siphon/siphon_tether_loop.wav",
		&"Tether_BreakStagger": "res://assets/audio/enemies_f2/sap_siphon/siphon_tether_break.wav",
		&"GlassCrack_Stagger": "res://assets/audio/enemies_f2/sap_siphon/siphon_glass_crack.wav",
		&"Death": "res://assets/audio/enemies_f2/sap_siphon/siphon_death_mist.wav",
	},
	"bark_golem": {
		&"Move_Stomp": "loop:res://assets/audio/enemies_f2/bark_golem/barkgolem_stomp.wav",
		&"Block_Hit": "res://assets/audio/enemies_f2/bark_golem/barkgolem_block_hit.wav",
		&"ShieldBreak_Stagger": "res://assets/audio/enemies_f2/bark_golem/barkgolem_shield_break.wav",
		&"Slam_Windup": "res://assets/audio/enemies_f2/bark_golem/barkgolem_slam_windup.wav",
		&"Slam_Impact": "res://assets/audio/enemies_f2/bark_golem/barkgolem_slam_impact.wav",
		&"ShieldBash_Swipe": "res://assets/audio/enemies_f2/bark_golem/barkgolem_shield_bash.wav",
		&"Death": "res://assets/audio/enemies_f2/bark_golem/barkgolem_death_liberation.wav",
		&"Death_Liberation": "res://assets/audio/enemies_f2/bark_golem/barkgolem_death_liberation.wav",
	},
	"vial_hauler": {
		&"Move_Strut": "loop:res://assets/audio/enemies_f2/vial_hauler/vialhauler_strut.wav",
		&"Move_Retreat": "loop:res://assets/audio/enemies_f2/vial_hauler/vialhauler_strut.wav",
		&"Panic_Run": "loop:res://assets/audio/enemies_f2/vial_hauler/vialhauler_panic_run.wav",
		&"Salvo_Throw3": "res://assets/audio/enemies_f2/vial_hauler/vialhauler_salvo_throw.wav",
		&"RackExplode_Stagger": "res://assets/audio/enemies_f2/vial_hauler/vialhauler_rack_explode.wav",
		&"Death": "res://assets/audio/enemies_f2/vial_hauler/vialhauler_death.wav",
	},
	"pitcher_mortar": {
		&"Idle": "loop:res://assets/audio/enemies_f2/pitcher_mortar/pitcher_idle_bubble.wav",
		&"Aim_Turn": "res://assets/audio/enemies_f2/pitcher_mortar/pitcher_aim_creak.wav",
		&"Mortar_ChargeWindup": "res://assets/audio/enemies_f2/pitcher_mortar/pitcher_charge_windup.wav",
		&"Mortar_Fire": "res://assets/audio/enemies_f2/pitcher_mortar/pitcher_fire_thoomp.wav",
		&"TripleLob_Barrage": "res://assets/audio/enemies_f2/pitcher_mortar/pitcher_fire_thoomp.wav",
		&"Stagger_LidSnap": "res://assets/audio/enemies_f2/pitcher_mortar/pitcher_lid_snap.wav",
		&"Death": "res://assets/audio/enemies_f2/pitcher_mortar/pitcher_death.wav",
	},
	"brood_hopper": {
		&"Idle": "loop:res://assets/audio/enemies_f2/brood_hopper/broodhopper_idle_croak.wav",
		&"Leap_AirLoop": "res://assets/audio/enemies_f2/brood_hopper/broodhopper_leap.wav",
		&"Leap_LandAndShake": "res://assets/audio/enemies_f2/brood_hopper/broodhopper_land_shake.wav",
		&"Brood_SpawnBurst": "res://assets/audio/enemies_f2/brood_hopper/broodhopper_tadpole_pop.wav",
		&"Death": "res://assets/audio/enemies_f2/brood_hopper/broodhopper_death.wav",
	},
	"glasswing_skimmer": {
		&"Idle_Hover": "loop:res://assets/audio/enemies_f2/glasswing/glasswing_wings_loop.wav",
		&"Move_StrafeGlide": "loop:res://assets/audio/enemies_f2/glasswing/glasswing_wings_loop.wav",
		&"Aim_LockWindup": "res://assets/audio/enemies_f2/glasswing/glasswing_laser_lock.wav",
		&"NeedleVolley_Fire": "res://assets/audio/enemies_f2/glasswing/glasswing_needle_volley.wav",
		&"StrafeDash_Burst": "res://assets/audio/enemies_f2/glasswing/glasswing_strafe_dash.wav",
		&"DiveSting_Melee": "res://assets/audio/enemies_f2/glasswing/glasswing_strafe_dash.wav",
		&"Death": "res://assets/audio/enemies_f2/glasswing/glasswing_death.wav",
	},
	"thorn_rifleman": {
		&"Move_Reposition": "loop:res://assets/audio/enemies_f2/thorn_rifleman/rifleman_scuttle.wav",
		&"Aim_LaserTrack": "res://assets/audio/enemies_f2/thorn_rifleman/rifleman_aim_track.wav",
		&"Rail_LockFlash": "res://assets/audio/enemies_f2/thorn_rifleman/rifleman_lock_chime.wav",
		&"Rail_FireRecoil": "res://assets/audio/enemies_f2/thorn_rifleman/rifleman_rail_fire.wav",
		&"Aim_BreakStagger": "res://assets/audio/enemies_f2/thorn_rifleman/rifleman_aim_break.wav",
		&"Hit_React": "res://assets/audio/enemies_f2/thorn_rifleman/rifleman_hit.wav",
		&"Death": "res://assets/audio/enemies_f2/thorn_rifleman/rifleman_death.wav",
	},
	"valve_monk": {
		&"Walk": "loop:res://assets/audio/enemies_f2/valve_monk/valvemonk_walk.wav",
		&"Valve_Grab": "res://assets/audio/enemies_f2/valve_monk/valvemonk_valve_grab.wav",
		&"Valve_Crank": "loop:res://assets/audio/enemies_f2/valve_monk/valvemonk_valve_crank_loop.wav",
		&"Valve_Reverse": "res://assets/audio/enemies_f2/valve_monk/valvemonk_valve_reverse.wav",
		&"Wheel_Spin": "loop:res://assets/audio/enemies_f2/valve_monk/valvemonk_wheel_spin_free.wav",
		&"Hit_React": "res://assets/audio/enemies_f2/valve_monk/valvemonk_valve_grab.wav",
		&"Death": "res://assets/audio/enemies_f2/valve_monk/valvemonk_death.wav",
	},
	"aegis_canister": {
		&"Idle": "loop:res://assets/audio/enemies_f2/aegis_canister/aegis_hum_loop.wav",
		&"Move_GuardRoll": "loop:res://assets/audio/enemies_f2/aegis_canister/aegis_roll_loop.wav",
		&"Shield_BlockFlare": "res://assets/audio/enemies_f2/aegis_canister/aegis_block_zap.wav",
		&"Shield_Pulse": "res://assets/audio/enemies_f2/aegis_canister/aegis_pulse.wav",
		&"Shield_BreakStagger": "res://assets/audio/enemies_f2/aegis_canister/aegis_shield_break.wav",
		&"Hit_React": "res://assets/audio/enemies_f2/aegis_canister/aegis_hit.wav",
		&"Death": "res://assets/audio/enemies_f2/aegis_canister/aegis_death.wav",
	},
	"sovereign_tendril": {
		&"Snap": "res://assets/audio/enemies_f3/maw_weaver/mawweaver_tendril_snap.wav",
		&"Death": "res://assets/audio/enemies_f3/lotus_tender/lotustender_death.wav",
	},
	"glasshouse": {
		&"Intro_Awaken": "res://assets/audio/bosses/glasshouse/glasshouse_intro.wav",
		&"Beam_Sweep": "res://assets/audio/bosses/glasshouse/glasshouse_p1_beam_sweep.wav",
		&"Shield_Carousel": "res://assets/audio/bosses/glasshouse/glasshouse_p1_shield_rotate.wav",
		&"Crush_Slam": "res://assets/audio/bosses/harvester/harvester_crusher_slam.wav",
		&"Sap_Rain": "res://assets/audio/enemies_f1/mulch_spitter/mulchspitter_lob_windup.wav",
		&"Vine_Call": "res://assets/audio/bosses/glasshouse/glasshouse_p2_tendril_erupt.wav",
		&"Solar_Spokes": "res://assets/audio/enemies_f3/bio_vat/biovat_laser_charge.wav",
		&"Solar_Rotor": "loop:res://assets/audio/enemies_f3/bio_vat/biovat_laser_fire_loop.wav",
		&"Vent_Winded": "res://assets/audio/enemies_f3/bio_vat/biovat_laser_cooldown.wav",
		&"Stagger": "res://assets/audio/bosses/harvester/harvester_stagger_overheat.wav",
		&"Dome_Crack": "res://assets/audio/bosses/glasshouse/glasshouse_p2_dome_crack.wav",
		&"Dome_Shatter": "res://assets/audio/bosses/glasshouse/glasshouse_p3_dome_shatter.wav",
		&"Death_Liberation": "res://assets/audio/bosses/glasshouse/glasshouse_death_liberation.wav",
	},
	"oasis_engine": {
		&"Idle": "loop:res://assets/audio/bosses/oasis/oasis_pump_loop.wav",
		&"Intro_Awaken": "res://assets/audio/bosses/oasis/oasis_intro.wav",
		&"Spout": "res://assets/audio/bosses/oasis/oasis_p3_spout.wav",
		&"Storm_Call": "res://assets/audio/bosses/oasis/oasis_p2_storm_call.wav",
		&"Steam_Jets": "loop:res://assets/audio/bosses/oasis/oasis_p2_storm_loop.wav",
		&"Overheat": "res://assets/audio/bosses/oasis/oasis_p2_flushed_out.wav",
		&"Rain_Break": "res://assets/audio/bosses/oasis/oasis_p3_tanks_crack.wav",
		&"Stagger": "res://assets/audio/bosses/oasis/oasis_stagger.wav",
		&"Death_Liberation": "res://assets/audio/bosses/oasis/oasis_death_liberation.wav",
	},
	"centipede": {
		&"Move_SlitherWave": "loop:res://assets/audio/bosses/centipede/centipede_slither_loop.wav",
		&"Mandible_SnapLunge": "res://assets/audio/bosses/centipede/centipede_mandible_snap.wav",
		&"TailPincer_Sweep": "res://assets/audio/bosses/centipede/centipede_tail_sweep.wav",
		&"AcidVent_Barrage": "res://assets/audio/bosses/centipede/centipede_acid_barrage.wav",
		&"Acid_Spit": "res://assets/audio/bosses/centipede/centipede_acid_barrage.wav",
		&"Slither_Rush": "loop:res://assets/audio/bosses/centipede/centipede_slither_loop.wav",
		&"Pipe_Hunt": "loop:res://assets/audio/bosses/centipede/centipede_slither_loop.wav",
		&"Wall_Crash": "res://assets/audio/bosses/centipede/centipede_segment_break.wav",
		&"PipeErupt_Ambush": "res://assets/audio/bosses/centipede/centipede_pipe_erupt.wav",
		&"SegmentBreak_Recoil": "res://assets/audio/bosses/centipede/centipede_segment_break.wav",
		&"Death_Liberation": "res://assets/audio/bosses/centipede/centipede_death_liberation.wav",
	},
}

var _enemy: EnemyBase = null
var _archetype_key: String = ""
var _state_map: Dictionary = {}
var _stream_cache: Dictionary = {}
var _players: Array[AudioStreamPlayer3D] = []
var _player_idx: int = 0
var _loop_player: AudioStreamPlayer3D = null
var _current_loop_path: String = ""


func setup(enemy: EnemyBase) -> void:
	_enemy = enemy
	_archetype_key = _detect_archetype(enemy)
	_state_map = ARCHETYPE_MAP.get(_archetype_key, {})

	_build_players()

	if enemy.state_machine != null and not enemy.state_machine.state_changed.is_connected(_on_state_changed):
		enemy.state_machine.state_changed.connect(_on_state_changed)
	if enemy.hurtbox != null and not enemy.hurtbox.hit_deflected.is_connected(_on_hit_deflected):
		enemy.hurtbox.hit_deflected.connect(_on_hit_deflected)
	if enemy.health != null and not enemy.health.damaged.is_connected(_on_damaged):
		enemy.health.damaged.connect(_on_damaged)
	if enemy.health != null and not enemy.health.died.is_connected(_on_died):
		enemy.health.died.connect(_on_died)

	# Play spawn cue for regular enemies (Harvester uses its own Intro_Awaken state).
	if not _is_boss_archetype():
		call_deferred("_play_spawn_sfx")


func _play_spawn_sfx() -> void:
	_play_stream(SFX_SHARED_SPAWN, -3.5, randf_range(0.92, 1.08), &"SFX")


func _detect_archetype(enemy: EnemyBase) -> String:
	if enemy.stats != null and not enemy.stats.audio_archetype_id.is_empty():
		var explicit := String(enemy.stats.audio_archetype_id).to_lower()
		if ARCHETYPE_MAP.has(explicit):
			return explicit
	var src := (enemy.scene_file_path + " " + enemy.name).to_lower()
	for key in ARCHETYPE_MAP.keys():
		if src.contains(String(key)):
			return String(key)
	return ""


func _build_players() -> void:
	var is_boss := _is_boss_archetype()
	for i in range(DEFAULT_POOL_SIZE):
		var p := _make_player3d(is_boss)
		add_child(p)
		_players.append(p)
	_loop_player = _make_player3d(is_boss)
	_loop_player.volume_db = -1.0 if is_boss else -1.5
	add_child(_loop_player)


func _is_boss_archetype() -> bool:
	return (_enemy != null and _enemy.is_boss()) or (_archetype_key in ["harvester", "centipede", "glasshouse", "oasis_engine"])


func _make_player3d(is_boss: bool = false) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.max_distance = BOSS_MAX_DISTANCE if is_boss else MAX_DISTANCE
	p.unit_size = BOSS_UNIT_SIZE if is_boss else DEFAULT_UNIT_SIZE
	p.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	return p


func _on_state_changed(_from_state: StringName, to_state: StringName) -> void:
	if not _state_map.has(to_state):
		_stop_loop()
		return
	var entry: String = String(_state_map[to_state])
	if entry.begins_with("loop:"):
		_start_loop(entry.substr(5))
	else:
		_stop_loop()
		var vol := 2.0 if _is_boss_archetype() else 0.5
		_play_path(entry, vol, randf_range(0.93, 1.07))


func _on_hit_deflected(_hit_data: HitData) -> void:
	_play_stream(SFX_SHARED_DEFLECT, -1.5, randf_range(0.94, 1.06), &"Impacts")


func _on_damaged(_amount: float, hit_data: HitData) -> void:
	if _enemy == null or _enemy.state_machine == null:
		return
	if hit_data != null and hit_data.poise_damage <= 0.0:
		return # Heat, not a blow.
	var cur := _enemy.state_machine.get_current_state_name()
	if _archetype_key == "sprinkler_spire":
		if cur == &"Spin_FireLoop":
			_play_stream(SFX_SPRINKLER_ARM_REVERSE, 0.5, randf_range(0.94, 1.06), &"Impacts")
		else:
			_play_stream(SFX_SPRINKLER_HIT, 0.0, randf_range(0.94, 1.06), &"Impacts")
	elif _archetype_key == "magnet_wench" and cur == &"Hook_LaunchAndPull":
		_play_stream(SFX_MAGNET_CHAIN_SNAP, -1.5, randf_range(0.94, 1.06), &"Impacts")
	elif HIT_CUES.has(_archetype_key):
		if _enemy.health.current_health > 0.0: # The killing hit has its own Death cue.
			_play_stream(HIT_CUES[_archetype_key], 0.0, randf_range(0.94, 1.06), &"Impacts")
	elif _archetype_key in ["mulch_spitter", "sap_siphon", "bio_vat_sentinel", "mirror_lily", "lotus_tender"]:
		_play_stream(SFX_SHARED_GLASS_CRACK, -5.0, randf_range(0.92, 1.08), &"Impacts")


func _on_died(_killing_hit: HitData) -> void:
	_stop_loop()
	# Only use shared fallback when this enemy archetype has no custom Death cue.
	if not _state_map.has(&"Death") and not _state_map.has(&"Death_PlantLiberation") and not _state_map.has(&"Death_Liberation"):
		_play_stream(SFX_SHARED_ROBOT_DEATH, -2.0, randf_range(0.93, 1.07), &"Impacts")


## For moments inside a state that need a sound of their own.
func play_cue(res_path: String, volume_db: float = 0.5) -> void:
	_play_path(res_path, volume_db, randf_range(0.94, 1.06))


func _play_path(res_path: String, volume_db: float, pitch: float) -> void:
	var stream := _load_cached(res_path)
	if stream != null:
		_play_stream(stream, volume_db, pitch, &"SFX")


func _play_stream(stream: AudioStream, volume_db: float, pitch: float, bus_name: StringName) -> void:
	if _players.is_empty() or stream == null:
		return
	var p := _players[_player_idx % _players.size()]
	_player_idx += 1
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.bus = bus_name if AudioServer.get_bus_index(bus_name) >= 0 else &"Master"
	p.play()


func _start_loop(res_path: String) -> void:
	if _loop_player == null:
		return
	if _current_loop_path == res_path and _loop_player.playing:
		return
	var stream := _load_cached(res_path)
	if stream == null:
		return
	AudioUtil.ensure_wav_loop(stream)
	_current_loop_path = res_path
	_loop_player.stream = stream
	_loop_player.play()


func _stop_loop() -> void:
	if _loop_player != null and _loop_player.playing:
		_loop_player.stop()
	_current_loop_path = ""


func _load_cached(res_path: String) -> AudioStream:
	if _stream_cache.has(res_path):
		return _stream_cache[res_path] as AudioStream
	if not ResourceLoader.exists(res_path):
		return null
	var res := load(res_path) as AudioStream
	_stream_cache[res_path] = res
	return res
