extends Node

const AMBIENCE_STREAMS := {
	&"island": preload("res://audio/island_ambience.wav"),
	&"flight": preload("res://audio/flight_ambience.wav")
}
const CORE_HUM_STREAM: AudioStreamWAV = preload("res://audio/core_hum.wav")
const EFFECT_STREAMS := {
	&"ui_click": preload("res://audio/ui_click.wav"),
	&"footstep": preload("res://audio/footstep.wav"),
	&"jump": preload("res://audio/jump.wav"),
	&"landing": preload("res://audio/landing.wav"),
	&"core_interact": preload("res://audio/core_interact.wav"),
	&"core_pulse": preload("res://audio/core_pulse.wav"),
	&"core_restoration": preload("res://audio/core_restoration.wav"),
	&"rune_0": preload("res://audio/rune_0.wav"),
	&"rune_1": preload("res://audio/rune_1.wav"),
	&"rune_2": preload("res://audio/rune_2.wav"),
	&"rune_3": preload("res://audio/rune_3.wav"),
	&"rune_wrong": preload("res://audio/rune_wrong.wav"),
	&"matrix_complete": preload("res://audio/matrix_complete.wav"),
	&"echo_collect": preload("res://audio/echo_collect.wav"),
	&"obstacle_hit": preload("res://audio/obstacle_hit.wav"),
	&"flight_complete": preload("res://audio/flight_complete.wav"),
	&"auren_emerge": preload("res://audio/auren_emerge.wav")
}
const SFX_COOLDOWNS := {
	&"footstep": 130,
	&"core_interact": 280,
	&"ui_click": 75,
	&"obstacle_hit": 300
}
const SFX_VOICE_COUNT := 4
const CORE_HUM_RANGE := 180.0
const AMBIENCE_VOLUME_DB := -23.0

var ambience_player: AudioStreamPlayer
var core_hum_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var active_ambience := &""
var requested_ambience := &""
var ambience_generation := 0
var next_sfx_voice := 0
var last_sfx_time_msec: Dictionary = {}
var core_hum_enabled := true
var core_hum_target_db := -60.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ambience_player = AudioStreamPlayer.new()
	ambience_player.name = "AmbiencePlayer"
	ambience_player.volume_db = -60.0
	add_child(ambience_player)

	core_hum_player = AudioStreamPlayer.new()
	core_hum_player.name = "CoreHumPlayer"
	core_hum_player.stream = CORE_HUM_STREAM
	configure_loop(CORE_HUM_STREAM)
	core_hum_player.volume_db = -60.0
	add_child(core_hum_player)

	for index in range(SFX_VOICE_COUNT):
		var voice := AudioStreamPlayer.new()
		voice.name = "SFXVoice%d" % index
		add_child(voice)
		sfx_players.append(voice)

	set_ambience(&"island")


func _process(delta: float) -> void:
	core_hum_player.volume_db = move_toward(
		core_hum_player.volume_db,
		core_hum_target_db,
		delta * 24.0
	)
	if core_hum_target_db <= -60.0 and core_hum_player.volume_db <= -59.5:
		if core_hum_player.is_playing():
			core_hum_player.stop()


func set_ambience(ambience_name: StringName) -> void:
	if not AMBIENCE_STREAMS.has(ambience_name):
		push_error("AudioManager received an unknown ambience: %s" % ambience_name)
		return
	if requested_ambience == ambience_name:
		return

	requested_ambience = ambience_name
	ambience_generation += 1
	switch_ambience(ambience_name, ambience_generation)


func switch_ambience(ambience_name: StringName, generation: int) -> void:
	if ambience_player.is_playing():
		var fade_out := create_tween()
		fade_out.tween_property(ambience_player, "volume_db", -60.0, 0.35).set_trans(Tween.TRANS_SINE)
		await fade_out.finished
	if generation != ambience_generation:
		return

	ambience_player.stop()
	var ambience_stream := AMBIENCE_STREAMS[ambience_name] as AudioStreamWAV
	configure_loop(ambience_stream)
	ambience_player.stream = ambience_stream
	ambience_player.volume_db = -60.0
	ambience_player.play()
	active_ambience = ambience_name

	var fade_in := create_tween()
	fade_in.tween_property(ambience_player, "volume_db", AMBIENCE_VOLUME_DB, 0.8).set_trans(Tween.TRANS_SINE)


func configure_loop(stream: AudioStreamWAV) -> void:
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	var bytes_per_sample := 2 if stream.format == AudioStreamWAV.FORMAT_16_BITS else 1
	var channel_count := 2 if stream.stereo else 1
	stream.loop_end = stream.data.size() / (bytes_per_sample * channel_count)


func update_core_hum(distance_to_core: float, is_restored: bool) -> void:
	if not core_hum_enabled or distance_to_core > CORE_HUM_RANGE:
		core_hum_target_db = -60.0
		return

	if not core_hum_player.is_playing():
		core_hum_player.volume_db = -60.0
		core_hum_player.play()

	var proximity := 1.0 - clampf(distance_to_core / CORE_HUM_RANGE, 0.0, 1.0)
	core_hum_target_db = lerpf(-34.0, -25.5, proximity)
	if is_restored:
		core_hum_target_db += 1.5


func set_core_hum_enabled(enabled: bool) -> void:
	core_hum_enabled = enabled
	if not enabled:
		core_hum_target_db = -60.0


func fade_audio_for_transition(duration: float = 0.18) -> void:
	core_hum_target_db = -60.0
	var fade := create_tween().set_parallel(true)
	if is_instance_valid(ambience_player) and ambience_player.is_playing():
		fade.tween_property(ambience_player, "volume_db", -60.0, duration)
	for voice in sfx_players:
		if voice.is_playing():
			fade.tween_property(voice, "volume_db", -60.0, duration)


func play_rune_tone(rune_index: int, pitch_scale: float = 1.0) -> void:
	var safe_index := clampi(rune_index, 0, 3)
	var effect_name := StringName("rune_%d" % safe_index)
	play_sfx(effect_name, -15.0, pitch_scale)


func play_sfx(effect_name: StringName, volume_db: float = -12.0, pitch_scale: float = 1.0) -> void:
	if not EFFECT_STREAMS.has(effect_name):
		push_error("AudioManager received an unknown sound effect: %s" % effect_name)
		return

	var now := Time.get_ticks_msec()
	var cooldown_msec := int(SFX_COOLDOWNS.get(effect_name, 0))
	if (
		cooldown_msec > 0
		and last_sfx_time_msec.has(effect_name)
		and now - int(last_sfx_time_msec[effect_name]) < cooldown_msec
	):
		return
	last_sfx_time_msec[effect_name] = now

	var voice := find_available_sfx_voice()
	voice.stop()
	voice.stream = EFFECT_STREAMS[effect_name]
	voice.volume_db = volume_db
	voice.pitch_scale = clampf(pitch_scale, 0.7, 1.4)
	voice.play()


func find_available_sfx_voice() -> AudioStreamPlayer:
	for offset in range(sfx_players.size()):
		var index := (next_sfx_voice + offset) % sfx_players.size()
		if not sfx_players[index].is_playing():
			next_sfx_voice = (index + 1) % sfx_players.size()
			return sfx_players[index]

	var voice := sfx_players[next_sfx_voice]
	next_sfx_voice = (next_sfx_voice + 1) % sfx_players.size()
	return voice
