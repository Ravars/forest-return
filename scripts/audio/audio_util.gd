class_name AudioUtil
extends RefCounted
## Shared audio helpers used across RoomAudioDirector, EnemyAudioController,
## MotherTree, and CombatJuiceController.


## Ensures an AudioStreamWAV loops cleanly across its full length.
## In Godot 4, setting LOOP_FORWARD while loop_end == 0 loops 0 samples (silence).
static func ensure_wav_loop(stream: AudioStream) -> void:
	if not (stream is AudioStreamWAV):
		return
	var wav := stream as AudioStreamWAV
	var total_samples := int(round(wav.get_length() * float(wav.mix_rate)))
	if total_samples > 0:
		wav.loop_begin = 0
		if wav.loop_end <= wav.loop_begin:
			wav.loop_end = total_samples
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
