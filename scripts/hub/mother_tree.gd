class_name MotherTree
extends Node3D
## The Mother Tree herself. Bare at first; as the hub comes alive she gets leaves, flowers around her roots, and
## brighter sap.

## How alive the hub must be for each stage.
const STAGES: Array[float] = [0.12, 0.38, 0.70]

const SFX_TREE_HUM := preload("res://assets/audio/hub/hub_tree_hum_loop.wav")
const SFX_BIOSPRING := preload("res://assets/audio/hub/hub_biospring_loop.wav")
const SFX_LANTERN := preload("res://assets/audio/hub/hub_lantern_flicker.wav")
const SFX_SHAMAN_CHIMES := preload("res://assets/audio/hub/hub_shaman_chimes.wav")
const SFX_FREE_PLANT := preload("res://assets/audio/player/tank/tank_interact_freeplant.wav")

@onready var _model: Node3D = $Model
@onready var _glow: OmniLight3D = $SapGlow

var stage: int = -1
var _sap: ShaderMaterial = null
var _power: float = 0.7


func _ready() -> void:
	var sap := _model.find_child("Sap", true, false) as MeshInstance3D
	_sap = (sap.get_active_material(0) as ShaderMaterial).duplicate() as ShaderMaterial
	sap.material_override = _sap
	show_life(HubGarden.life(), false)
	_setup_hub_spatial_audio()


func _setup_hub_spatial_audio() -> void:
	_spawn_hub_loop(SFX_TREE_HUM, Vector3(0.0, 2.5, 0.0), -10.0, 28.0)
	_spawn_hub_loop(SFX_BIOSPRING, Vector3(4.5, 0.4, 3.0), -13.0, 20.0)
	_spawn_hub_loop(SFX_LANTERN, Vector3(-7.0, 1.6, 1.5), -14.0, 18.0)
	_spawn_hub_loop(SFX_SHAMAN_CHIMES, Vector3(-8.5, 2.4, -3.5), -13.0, 20.0)


func _spawn_hub_loop(stream: AudioStream, local_pos: Vector3, vol_db: float, max_dist: float) -> void:
	if stream == null:
		return
	# Not duplicated: a copy loses its resource_path, and AudioMonitor (F4) could not count it.
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		var total_samples := int(round(wav.get_length() * float(wav.mix_rate)))
		if total_samples > 0:
			wav.loop_begin = 0
			if wav.loop_end <= wav.loop_begin:
				wav.loop_end = total_samples
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.position = local_pos
	p.volume_db = vol_db
	p.unit_size = 9.0
	p.max_distance = max_dist
	p.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"
	add_child(p)
	p.play()


static func stage_for(life: float) -> int:
	var found := 0
	for need in STAGES:
		if life >= need:
			found += 1
	return found


## True when she has reached a new stage.
func show_life(life: float, lively: bool) -> bool:
	var before := stage
	stage = stage_for(life)
	_power = lerpf(0.7, 1.35, life)
	_set_power(_power)
	_glow.light_energy = lerpf(3.4, 6.0, life)
	_glow.omni_range = lerpf(9.0, 14.0, life)
	if stage == before:
		return false
	for level in range(1, 4):
		for part: String in ["Canopy_%d", "Garden_%d", "GardenGlow_%d"]:
			_show(part % level, stage >= level, lively and level > before)
	_show("Bloom", stage >= 3, lively)
	_show("Dry", stage <= 1, false)
	return lively and stage > before


## Light runs up through her, and leaves come down.
func rejoice() -> void:
	UIAudioHelper.play(self, SFX_FREE_PLANT, -2.0)
	var beat := create_tween()
	beat.tween_method(_set_power, _power, 2.6, 0.7).set_trans(Tween.TRANS_SINE)
	beat.tween_method(_set_power, 2.6, _power, 1.8).set_trans(Tween.TRANS_SINE)
	for side: float in [-6.0, 0.0, 6.0]:
		TankFx.leaves(self, global_position + Vector3(side, 6.5, 2.0), 14, 2.2, Vector3.DOWN, 80.0, 2.6)


func _set_power(value: float) -> void:
	_sap.set_shader_parameter(&"power", value)


func _show(part_name: String, on: bool, lively: bool) -> void:
	var part := _model.find_child(part_name, true, false) as Node3D
	part.visible = on
	if on and lively:
		part.scale = Vector3.ONE * 0.86
		create_tween().tween_property(part, ^"scale", Vector3.ONE, 1.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
