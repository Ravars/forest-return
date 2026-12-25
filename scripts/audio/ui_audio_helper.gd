class_name UIAudioHelper
extends RefCounted
## Lightweight static helper for playing non-spatial UI SFX on the "UI" bus.

const SFX_HOVER := preload("res://assets/audio/ui/ui_hover.wav")
const SFX_CONFIRM := preload("res://assets/audio/ui/ui_confirm.wav")
const SFX_BACK := preload("res://assets/audio/ui/ui_back.wav")
const SFX_TAB := preload("res://assets/audio/ui/ui_tab_switch.wav")
const SFX_BOON_OPEN := preload("res://assets/audio/ui/ui_boon_open.wav")
const SFX_BOON_CHOOSE := preload("res://assets/audio/ui/ui_boon_choose.wav")
const SFX_FORGE := preload("res://assets/audio/ui/ui_trade_forge.wav")
const SFX_MASK := preload("res://assets/audio/ui/ui_trade_mask.wav")
const SFX_BLACKSMITH_UPGRADE := preload("res://assets/audio/hub/hub_blacksmith_upgrade.wav")
const SFX_SHAMAN_MASK_EQUIP := preload("res://assets/audio/hub/hub_shaman_mask_equip.wav")
const SFX_INTERACT_TRADEMASK := preload("res://assets/audio/player/tank/tank_interact_trademask.wav")
const SFX_DENIED := preload("res://assets/audio/ui/ui_trade_denied.wav")
const SFX_REABSORBED := preload("res://assets/audio/ui/ui_banner_reabsorbed.wav")
const SFX_CLEARED := preload("res://assets/audio/ui/ui_banner_cleared.wav")


static func play(host: Node, stream: AudioStream, volume_db: float = -2.0) -> void:
	if host == null or stream == null or not host.is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	p.bus = &"UI" if AudioServer.get_bus_index(&"UI") >= 0 else &"Master"
	host.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
