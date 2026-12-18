extends Node

class_name AudioManager

static var instance: AudioManager

# Canais de áudio
var music_player: AudioStreamPlayer
var ambient_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var voice_player: AudioStreamPlayer
var ui_player: AudioStreamPlayer

# Volumes
var _master_volume: float = 1.0
var _music_volume: float = 0.7
var _sfx_volume: float = 1.0
var _ambient_volume: float = 0.6
var _voice_volume: float = 1.0
var _ui_volume: float = 1.0

# Música atual
var current_music: String = ""
var music_fade_duration: float = 2.0
var _music_fade_tween: Tween

# Pool de sons para performance
var sfx_pool: Array[AudioStreamPlayer] = []
const MAX_SFX_CHANNELS = 16

# Referências de áudio (carregadas sob demanda)
var _audio_cache: Dictionary = {}

func _ready() -> void:
	instance = self
	# Criar players principais
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	music_player.bus = "Music"
	add_child(music_player)

	ambient_player = AudioStreamPlayer.new()
	ambient_player.name = "AmbientPlayer"
	ambient_player.bus = "Ambient"
	add_child(ambient_player)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SfxPlayer"
	sfx_player.bus = "SFX"
	add_child(sfx_player)

	voice_player = AudioStreamPlayer.new()
	voice_player.name = "VoicePlayer"
	voice_player.bus = "Voice"
	add_child(voice_player)

	ui_player = AudioStreamPlayer.new()
	ui_player.name = "UIPlayer"
	ui_player.bus = "UI"
	add_child(ui_player)

	# Criar pool de SFX
	for i in range(MAX_SFX_CHANNELS):
		var pool_player = AudioStreamPlayer.new()
		pool_player.name = "SfxPool_%d" % i
		pool_player.bus = "SFX"
		add_child(pool_player)
		sfx_pool.append(pool_player)

	# Configurar bus de áudio
	_setup_audio_buses()

func _setup_audio_buses() -> void:
	var audio_server = AudioServer
	# Os buses são configurados no project.godot, mas podemos ajustar volumes aqui
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(_master_volume))
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(_music_volume))
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(_sfx_volume))
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("Ambient"), linear_to_db(_ambient_volume))
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("Voice"), linear_to_db(_voice_volume))
	audio_server.set_bus_volume_db(AudioServer.get_bus_index("UI"), linear_to_db(_ui_volume))

func _get_pool_player() -> AudioStreamPlayer:
	for player in sfx_pool:
		if not player.playing:
			return player
	# Se todos ocupados, retorna o primeiro (vai interromper)
	return sfx_pool[0]

## Música
func play_music(music_path: String, fade: bool = true, loop: bool = true) -> void:
	if current_music == music_path and music_player.playing:
		return

	var stream = _load_audio_stream(music_path)
	if not stream:
		push_error("Não foi possível carregar música: %s" % music_path)
		return

	current_music = music_path
	music_player.stream = stream
	music_player.loop_mode = 0 if loop else 1

	if fade and music_player.playing:
		_fade_out_music(Callable(self, "_start_music").bind(music_path))
	else:
		music_player.play()

func _start_music(music_path: String) -> void:
	var stream = _load_audio_stream(music_path)
	if stream:
		music_player.stream = stream
		music_player.play()

func _fade_out_music(callback: Callable) -> void:
	if _music_fade_tween and _music_fade_tween.is_running():
		_music_fade_tween.kill()
	_music_fade_tween = create_tween()
	_music_fade_tween.tween_property(music_player, "volume_db", -80, music_fade_duration).set_trans(Tween.TRANS_LINEAR)
	_music_fade_tween.tween_callback(callback)
	_music_fade_tween.finished.connect(func(): music_player.stop())

func stop_music(fade: bool = true) -> void:
	if fade:
		_fade_out_music(Callable(self, "_stop_music_callback"))
	else:
		music_player.stop()
	current_music = ""

func _stop_music_callback() -> void:
	music_player.stop()

func pause_music() -> void:
	music_player.pause()

func resume_music() -> void:
	if current_music != "" and not music_player.playing:
		music_player.play()

func set_music_volume(volume: float) -> void:
	_music_volume = clamp(volume, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(_music_volume * _master_volume))

## Ambiente
func play_ambient(ambient_path: String, fade: bool = true, loop: bool = true) -> void:
	var stream = _load_audio_stream(ambient_path)
	if not stream:
		return
	ambient_player.stream = stream
	ambient_player.loop_mode = 0 if loop else 1
	ambient_player.play()

func stop_ambient(fade: bool = true) -> void:
	if fade:
		var tween = create_tween()
		tween.tween_property(ambient_player, "volume_db", -80, 1.5).set_trans(Tween.TRANS_LINEAR)
		tween.finished.connect(func(): ambient_player.stop())
	else:
		ambient_player.stop()

func set_ambient_volume(volume: float) -> void:
	_ambient_volume = clamp(volume, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambient"), linear_to_db(_ambient_volume * _master_volume))

## Efeitos Sonoros (SFX)
func play_sfx(sfx_path: String, volume: float = 1.0, pitch: float = 1.0, position: Vector2 = Vector2.ZERO) -> AudioStreamPlayer:
	var stream = _load_audio_stream(sfx_path)
	if not stream:
		return null

	var player = _get_pool_player()
	player.stream = stream
	player.volume_db = linear_to_db(clamp(volume, 0.0, 1.0) * _sfx_volume * _master_volume)
	player.pitch_scale = pitch
	player.play()
	return player

func play_sfx_at_position(sfx_path: String, position: Vector2, volume: float = 1.0, max_distance: float = 500.0, listener_position: Vector2 = Vector2.ZERO) -> void:
	var distance = position.distance_to(listener_position)
	if distance > max_distance:
		return
	var attenuation = 1.0 - (distance / max_distance)
	play_sfx(sfx_path, volume * attenuation)

func play_footstep(surface_type: String = "wood", intensity: float = 1.0) -> void:
	var footstep_sounds = {
		"wood": ["res://assets/audio/sfx/footstep_wood_1.ogg", "res://assets/audio/sfx/footstep_wood_2.ogg", "res://assets/audio/sfx/footstep_wood_3.ogg"],
		"stone": ["res://assets/audio/sfx/footstep_stone_1.ogg", "res://assets/audio/sfx/footstep_stone_2.ogg"],
		"carpet": ["res://assets/audio/sfx/footstep_carpet_1.ogg", "res://assets/audio/sfx/footstep_carpet_2.ogg"],
		"metal": ["res://assets/audio/sfx/footstep_metal_1.ogg", "res://assets/audio/sfx/footstep_metal_2.ogg"],
		"dirt": ["res://assets/audio/sfx/footstep_dirt_1.ogg", "res://assets/audio/sfx/footstep_dirt_2.ogg"]
	}
	var sounds = footstep_sounds.get(surface_type, footstep_sounds["wood"])
	var sound = sounds.pick_random()
	play_sfx(sound, intensity * 0.5, randf_range(0.9, 1.1))

func play_door_sound(door_type: String = "wood", action: String = "open") -> void:
	var sounds = {
		"wood_open": "res://assets/audio/sfx/door_wood_open.ogg",
		"wood_close": "res://assets/audio/sfx/door_wood_close.ogg",
		"wood_creak": "res://assets/audio/sfx/door_wood_creak.ogg",
		"metal_open": "res://assets/audio/sfx/door_metal_open.ogg",
		"metal_close": "res://assets/audio/sfx/door_metal_close.ogg",
		"locked": "res://assets/audio/sfx/door_locked.ogg"
	}
	var key = "%s_%s" % [door_type, action]
	if sounds.has(key):
		play_sfx(sounds[key])

func play_interaction_sound(interaction_type: String) -> void:
	var sounds = {
		"pickup": "res://assets/audio/sfx/pickup.ogg",
		"read": "res://assets/audio/sfx/paper_rustle.ogg",
		"switch": "res://assets/audio/sfx/switch_click.ogg",
		"puzzle_success": "res://assets/audio/sfx/puzzle_success.ogg",
		"puzzle_fail": "res://assets/audio/sfx/puzzle_fail.ogg",
		"key_use": "res://assets/audio/sfx/key_use.ogg",
		"drawer_open": "res://assets/audio/sfx/drawer_open.ogg",
		"drawer_close": "res://assets/audio/sfx/drawer_close.ogg"
	}
	if sounds.has(interaction_type):
		play_sfx(sounds[interaction_type])

func play_ui_sound(ui_type: String) -> void:
	var sounds = {
		"click": "res://assets/audio/sfx/ui_click.ogg",
		"hover": "res://assets/audio/sfx/ui_hover.ogg",
		"error": "res://assets/audio/sfx/ui_error.ogg",
		"success": "res://assets/audio/sfx/ui_success.ogg",
		"menu_open": "res://assets/audio/sfx/menu_open.ogg",
		"menu_close": "res://assets/audio/sfx/menu_close.ogg",
		"page_turn": "res://assets/audio/sfx/page_turn.ogg"
	}
	if sounds.has(ui_type):
		var player = ui_player
		player.stream = _load_audio_stream(sounds[ui_type])
		player.volume_db = linear_to_db(_ui_volume * _master_volume)
		player.play()

## Voz / Narração
func play_voice(voice_path: String, volume: float = 1.0) -> void:
	var stream = _load_audio_stream(voice_path)
	if not stream:
		return
	voice_player.stream = stream
	voice_player.volume_db = linear_to_db(clamp(volume, 0.0, 1.0) * _voice_volume * _master_volume)
	voice_player.play()

func stop_voice() -> void:
	voice_player.stop()

## Observer / Entidade
func play_observer_sound(sound_type: String, intensity: float = 1.0) -> void:
	var sounds = {
		"presence": ["res://assets/audio/sfx/observer_presence_1.ogg", "res://assets/audio/sfx/observer_presence_2.ogg"],
		"footsteps": ["res://assets/audio/sfx/observer_footstep_1.ogg", "res://assets/audio/sfx/observer_footstep_2.ogg", "res://assets/audio/sfx/observer_footstep_3.ogg"],
		"breathing": "res://assets/audio/sfx/observer_breathing.ogg",
		"whisper": ["res://assets/audio/sfx/observer_whisper_1.ogg", "res://assets/audio/sfx/observer_whisper_2.ogg"],
		"scream": "res://assets/audio/sfx/observer_scream.ogg",
		"teleport": "res://assets/audio/sfx/observer_teleport.ogg",
		"attack": "res://assets/audio/sfx/observer_attack.ogg",
		"heartbeat": "res://assets/audio/sfx/heartbeat.ogg"
	}

	if sounds.has(sound_type):
		var sound_list = sounds[sound_type]
		var sound = sound_list if sound_list is String else sound_list.pick_random()
		play_sfx(sound, intensity)

func play_entity_sfx(sound_type: String, intensity: float = 1.0) -> void:
	var sounds = {
		"entity_appear": "res://assets/audio/sfx/observer_appear.ogg",
		"entity_vanish": "res://assets/audio/sfx/observer_vanish.ogg",
		"entity_footstep": "res://assets/audio/sfx/observer_footstep.ogg",
		"entity_breath": "res://assets/audio/sfx/observer_breath.ogg",
		"entity_whisper": "res://assets/audio/sfx/observer_whisper.ogg",
		"entity_scream": "res://assets/audio/sfx/observer_scream.ogg",
		"entity_attack": "res://assets/audio/sfx/observer_attack.ogg",
		"entity_heartbeat": "res://assets/audio/sfx/heartbeat.ogg"
	}
	if sounds.has(sound_type):
		play_sfx(sounds[sound_type], intensity)

## Volume Master
func set_master_volume(volume: float) -> void:
	_master_volume = clamp(volume, 0.0, 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(_master_volume))
	_update_all_bus_volumes()

func _update_all_bus_volumes() -> void:
	set_music_volume(_music_volume)
	set_ambient_volume(_ambient_volume)
	# SFX, Voice, UI são atualizados no play

func get_master_volume() -> float:
	return _master_volume

func get_music_volume() -> float:
	return _music_volume

func get_sfx_volume() -> float:
	return _sfx_volume

## Cache de áudio
func _load_audio_stream(path: String) -> AudioStream:
	if _audio_cache.has(path):
		return _audio_cache[path]
	var stream = load(path)
	if stream:
		_audio_cache[path] = stream
	return stream

func preload_audio(paths: Array[String]) -> void:
	for path in paths:
		_load_audio_stream(path)

func clear_cache() -> void:
	_audio_cache.clear()

## Utilitários
static func linear_to_db(linear: float) -> float:
	if linear <= 0.0:
		return -80.0
	return 20.0 * (log(linear) / log(10.0))

static func db_to_linear(db: float) -> float:
	return pow(10.0, db / 20.0)