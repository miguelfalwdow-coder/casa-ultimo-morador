extends Node

class_name ObserverAI

static var instance: ObserverAI

signal state_changed(state: int)
signal player_detected(distance: float)
signal hunt_started()
signal hunt_ended()
signal jumpscare_triggered(type: String)
signal position_updated(position: Vector2)
signal aggression_changed(level: int)
signal minor_event_triggered(event_type: String)

enum AIState {
	IDLE = 0,
	OBSERVING = 1,
	STALKING = 2,
	HUNTING = 3,
	ATTACKING = 4,
	FINAL_CONFRONTATION = 5,
	BANISHED = 6
}

enum BehaviorType {
	PASSIVE = 0,
	CURIOUS = 1,
	AGGRESSIVE = 2,
	TRICKSTER = 3,
	TERRITORIAL = 4,
	RITUAL_BOUND = 5
}

var current_state: AIState = AIState.IDLE
var current_behavior: BehaviorType = BehaviorType.PASSIVE
var aggression_level: int = 1

# Configurações de movimento e detecção
var config := {
	"detection_range": 300.0,
	"stalk_range": 200.0,
	"attack_range": 50.0,
	"move_speed": 120.0,
	"stalk_speed": 60.0,
	"hunt_speed": 220.0,
	"wander_radius": 400.0,
	"state_cooldown": 3.0,
	"sanity_drain_rate": 5.0,
	"jumpscare_cooldown": 12.0,
	"hunt_duration": 15.0,
	"banish_duration": 30.0,
	"teleport_cooldown": 10.0
}

# Timers internos
var state_timer: float = 0.0
var hunt_timer: float = 0.0
var jumpscare_timer: float = 0.0
var banish_timer: float = 0.0
var teleport_timer: float = 0.0
var sanity_drain_timer: float = 0.0
var behavior_timer: float = 0.0

# Posições
var entity_position: Vector2 = Vector2(640, 100)
var target_position: Vector2 = Vector2.ZERO
var last_known_player_pos: Vector2 = Vector2.ZERO
var home_position: Vector2 = Vector2(640, 100)

# Referências
var player_ref: Node2D = null
var sprite_ref: AnimatedSprite2D = null
var light_ref: Light2D = null

# Histórico
var encounter_count: int = 0
var rooms_visited: Array[String] = []
var last_jumpscare_type: String = ""

# Salas conhecidas
var room_positions := {
	"entrance": Vector2(640, 120),
	"living_room": Vector2(350, 300),
	"kitchen": Vector2(850, 300),
	"bathroom": Vector2(950, 500),
	"hallway_1": Vector2(500, 400),
	"hallway_2": Vector2(750, 400),
	"elias_bedroom": Vector2(250, 500),
	"master_bedroom": Vector2(250, 150),
	"study": Vector2(150, 300),
	"basement": Vector2(640, 720),
	"attic": Vector2(640, 60),
	"final_room": Vector2(640, 360)
}

var unlocked_rooms: Array[String] = ["entrance"]

func _ready() -> void:
	instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_difficulty_settings()

func _load_difficulty_settings() -> void:
	var settings = SaveManager.instance.load_settings()
	var difficulty = settings.get("difficulty", "normal")

	match difficulty:
		"easy":
			config.move_speed *= 0.6
			config.hunt_speed *= 0.6
			config.sanity_drain_rate *= 0.4
			config.hunt_duration *= 0.6
			config.detection_range *= 0.8
		"normal":
			pass
		"hard":
			config.move_speed *= 1.3
			config.hunt_speed *= 1.3
			config.sanity_drain_rate *= 1.5
			config.hunt_duration *= 1.3
			config.detection_range *= 1.2
		"nightmare":
			config.move_speed *= 1.6
			config.hunt_speed *= 1.6
			config.sanity_drain_rate *= 2.0
			config.hunt_duration *= 1.5
			config.detection_range *= 1.4
			config.attack_range *= 1.3

func set_player(player: Node2D) -> void:
	player_ref = player

func set_sprite(sprite: AnimatedSprite2D) -> void:
	sprite_ref = sprite

func set_light(light: Light2D) -> void:
	light_ref = light

func unlock_room(room_name: String) -> void:
	if room_name not in unlocked_rooms:
		unlocked_rooms.append(room_name)

func _process(delta: float) -> void:
	if current_state == AIState.BANISHED:
		_process_banished(delta)
		return

	if not player_ref:
		return

	_update_timers(delta)
	_update_behavior(delta)
	_check_state_transitions()
	_update_position(delta)
	_update_visuals()
	_update_audio_effects(delta)

func _update_timers(delta: float) -> void:
	state_timer += delta

	if current_state == AIState.HUNTING:
		hunt_timer += delta
	if current_state == AIState.ATTACKING:
		jumpscare_timer += delta
	if current_state == AIState.BANISHED:
		banish_timer += delta

	teleport_timer += delta
	behavior_timer += delta

	# Sanity drain quando perto
	var dist = entity_position.distance_to(player_ref.global_position)
	if dist < config.detection_range:
		sanity_drain_timer += delta
		if sanity_drain_timer >= 1.0:
			var drain = config.sanity_drain_rate * (1.0 - dist / config.detection_range)
			GameManager.instance.change_sanity(-drain)
			sanity_drain_timer = 0.0

func _update_behavior(delta: float) -> void:
	match current_state:
		AIState.IDLE:
			_behavior_idle(delta)
		AIState.OBSERVING:
			_behavior_observing(delta)
		AIState.STALKING:
			_behavior_stalking(delta)
		AIState.HUNTING:
			_behavior_hunting(delta)
		AIState.ATTACKING:
			_behavior_attacking(delta)
		AIState.FINAL_CONFRONTATION:
			_behavior_final(delta)

func _behavior_idle(delta: float) -> void:
	# Vagar aleatoriamente entre salas desbloqueadas
	if behavior_timer > randf_range(15.0, 40.0):
		_teleport_to_random_room()
		behavior_timer = 0.0

func _behavior_observing(delta: float) -> void:
	# Observar de longe, manter distância
	var ideal_pos = last_known_player_pos + Vector2(randf_range(-150, 150), randf_range(-150, 150))
	var dir = (ideal_pos - entity_position).normalized()
	entity_position += dir * config.move_speed * 0.5 * delta

	# Manter na stalk range
	var dist = entity_position.distance_to(last_known_player_pos)
	if dist > config.stalk_range:
		entity_position = last_known_player_pos + dir * config.stalk_range

	if behavior_timer > randf_range(8.0, 20.0):
		if randf() < aggression_level * 0.12:
			_set_state(AIState.STALKING)
		behavior_timer = 0.0

func _behavior_stalking(delta: float) -> void:
	# Seguir silenciosamente
	var direction = (player_ref.global_position - entity_position).normalized()
	entity_position += direction * config.stalk_speed * delta

	last_known_player_pos = player_ref.global_position

	var dist = entity_position.distance_to(player_ref.global_position)
	if dist < config.stalk_range * 0.4:
		entity_position = player_ref.global_position + direction * config.stalk_range * 0.4

	if behavior_timer > randf_range(10.0, 25.0):
		if randf() < aggression_level * 0.18:
			_set_state(AIState.HUNTING)
			hunt_started.emit()
		behavior_timer = 0.0

func _behavior_hunting(delta: float) -> void:
	# Perseguição ativa
	var direction = (player_ref.global_position - entity_position).normalized()
	entity_position += direction * config.hunt_speed * delta

	last_known_player_pos = player_ref.global_position

	var dist = entity_position.distance_to(player_ref.global_position)
	if dist <= config.attack_range:
		_trigger_attack()

	# Timeout de caça
	if hunt_timer >= config.hunt_duration:
		_set_state(AIState.STALKING)
		hunt_ended.emit()
		hunt_timer = 0.0

func _behavior_attacking(delta: float) -> void:
	if jumpscare_timer >= 2.5:
		_set_state(AIState.STALKING)
		hunt_ended.emit()
		jumpscare_timer = 0.0
		_set_state(AIState.BANISHED)

func _behavior_final(delta: float) -> void:
	# Posicionar para confronto final
	entity_position = player_ref.global_position + Vector2(0, -180)

func _process_banished(delta: float) -> void:
	banish_timer += delta
	if banish_timer >= config.banish_duration:
		_set_state(AIState.IDLE)
		banish_timer = 0.0
		entity_position = home_position

func _check_state_transitions() -> void:
	if state_timer < config.state_cooldown:
		return

	var dist = entity_position.distance_to(player_ref.global_position)
	var sanity = GameManager.instance.sanity

	match current_state:
		AIState.IDLE:
			if dist < config.detection_range:
				if sanity < 40 and aggression_level >= 4:
					_set_state(AIState.HUNTING)
					hunt_started.emit()
				elif sanity < 65:
					_set_state(AIState.STALKING)
				else:
					_set_state(AIState.OBSERVING)
		AIState.OBSERVING:
			if dist > config.detection_range * 1.5:
				_set_state(AIState.IDLE)
			elif dist < config.stalk_range:
				_set_state(AIState.STALKING)
		AIState.STALKING:
			if dist > config.detection_range:
				_set_state(AIState.IDLE)
			elif aggression_level >= 4 and randf() < 0.03:
				_set_state(AIState.HUNTING)
				hunt_started.emit()

func _update_position(delta: float) -> void:
	position_updated.emit(entity_position)

func _update_visuals() -> void:
	if sprite_ref:
		sprite_ref.global_position = entity_position
		_update_sprite_animation()

	if light_ref:
		light_ref.global_position = entity_position
		# Intensidade da luz baseada no estado
		match current_state:
			AIState.HUNTING:
				light_ref.energy = 1.5
				light_ref.color = Color(1, 0.2, 0.2)
			AIState.ATTACKING:
				light_ref.energy = 3.0
				light_ref.color = Color(1, 0, 0)
			AIState.FINAL_CONFRONTATION:
				light_ref.energy = 2.5
				light_ref.color = Color(0.8, 0, 0.8)
			AIState.BANISHED:
				light_ref.energy = 0.0
			_:
				light_ref.energy = 0.8
				light_ref.color = Color(0.5, 0.3, 0.6)

func _update_sprite_animation() -> void:
	if not sprite_ref:
		return

	match current_state:
		AIState.IDLE:
			sprite_ref.play("idle")
		AIState.OBSERVING:
			sprite_ref.play("watch")
		AIState.STALKING:
			sprite_ref.play("stalk")
		AIState.HUNTING:
			sprite_ref.play("hunt")
		AIState.ATTACKING:
			sprite_ref.play("attack")
		AIState.FINAL_CONFRONTATION:
			sprite_ref.play("final")
		AIState.BANISHED:
			sprite_ref.play("banished")

func _update_audio_effects(delta: float) -> void:
	var dist = entity_position.distance_to(player_ref.global_position)

	if dist < config.detection_range:
		player_detected.emit(dist)

		match current_state:
			AIState.HUNTING:
				if randf() < 0.015:
					AudioManager.instance.play_entity_sfx("entity_footstep", 0.9)
				if randf() < 0.003:
					AudioManager.instance.play_entity_sfx("entity_breath", 0.7)
			AIState.STALKING:
				if randf() < 0.008:
					AudioManager.instance.play_entity_sfx("entity_whisper", 0.5)
			AIState.OBSERVING:
				if randf() < 0.003:
					AudioManager.instance.play_entity_sfx("entity_whisper", 0.3)

	# Efeitos visuais
	if current_state == AIState.HUNTING and dist < 250:
		var intensity = 1.0 - (dist / 250.0)
		UIManager.instance.apply_screen_effect("hunt_vignette", intensity)
		UIManager.instance.apply_screen_effect("chromatic_aberration", intensity * 0.4)
	elif current_state == AIState.ATTACKING:
		UIManager.instance.apply_screen_effect("jumpscare_flash", 1.0)
		UIManager.instance.apply_screen_effect("screen_shake", 1.0)

func _trigger_attack() -> void:
	_set_state(AIState.ATTACKING)
	jumpscare_timer = 0.0

	var jumpscare_types = [
		"face_close", "sudden_rush", "screen_glitch",
		"audio_burst", "fake_crash", "mirror_scare",
		"door_slam_face", "light_explosion"
	]

	var jumpscare = jumpscare_types.pick_random()
	last_jumpscare_type = jumpscare

	jumpscare_triggered.emit(jumpscare)

	AudioManager.instance.play_entity_sfx("entity_scream", 1.0)
	AudioManager.instance.play_entity_sfx("entity_attack", 1.0)
	AudioManager.instance.play_sfx("sanity_break", 0.8)

	GameManager.instance.register_entity_encounter("attack_" + jumpscare)
	GameManager.instance.change_sanity(-35)
	encounter_count += 1

func _teleport_to_random_room() -> void:
	if teleport_timer < config.teleport_cooldown:
		return

	var available = []
	for room in unlocked_rooms:
		if room_positions.has(room):
			available.append(room)

	if available.is_empty():
		return

	var target = available.pick_random()
	rooms_visited.append(target)

	entity_position = room_positions[target] + Vector2(randf_range(-80, 80), randf_range(-80, 80))

	AudioManager.instance.play_entity_sfx("entity_vanish", 0.5)
	AudioManager.instance.play_entity_sfx("entity_appear", 0.7)

	teleport_timer = 0.0

func _set_state(new_state: AIState) -> void:
	if new_state == current_state:
		return

	current_state = new_state
	state_timer = 0.0
	state_changed.emit(int(new_state))

	# Mudar música baseada no estado
	match new_state:
		AIState.HUNTING:
			AudioManager.instance.play_music("entity_chase", 1.0)
		AIState.ATTACKING:
			AudioManager.instance.play_music("entity_encounter", 0.5)
		AIState.FINAL_CONFRONTATION:
			AudioManager.instance.play_music("revelation", 1.0)
		AIState.BANISHED:
			AudioManager.instance.play_music("exploration_tense", 3.0)
		AIState.OBSERVING:
			AudioManager.instance.play_music("entity_near", 2.0)

func set_state(state: AIState) -> void:
	_set_state(state)

func set_behavior(behavior: BehaviorType) -> void:
	current_behavior = behavior

func set_aggression(level: int) -> void:
	aggression_level = clamp(level, 1, 5)
	aggression_changed.emit(aggression_level)

	config.move_speed = 120.0 * (1.0 + (aggression_level - 1) * 0.15)
	config.hunt_speed = 220.0 * (1.0 + (aggression_level - 1) * 0.2)
	config.sanity_drain_rate = 5.0 * aggression_level
	config.detection_range = 300.0 * (1.0 + (aggression_level - 1) * 0.1)

func increase_aggression(amount: int = 1) -> void:
	set_aggression(aggression_level + amount)

func trigger_minor_event(event_type: String) -> void:
	minor_event_triggered.emit(event_type)

	match event_type:
		"kitchen_poltergeist":
			AudioManager.instance.play_sfx("object_move", 0.7)
			AudioManager.instance.play_sfx("glass_break", 0.4)
			UIManager.instance.apply_screen_effect("screen_shake", 0.3)
		"lights_flicker":
			AudioManager.instance.play_sfx("lights_flicker", 0.6)
			UIManager.instance.apply_screen_effect("lights_flicker", 0.5)
		"whisper":
			AudioManager.instance.play_entity_sfx("entity_whisper", 0.5)
		"footsteps_above":
			AudioManager.instance.play_sfx("footstep_creak", 0.5)
		"door_slam_nearby":
			AudioManager.instance.play_sfx("door_slam", 0.8)
			UIManager.instance.apply_screen_effect("screen_shake", 0.4)
		"writing_appears":
			AudioManager.instance.play_sfx("scratch_wall", 0.6)
		"child_laugh":
			AudioManager.instance.play_sfx("child_laugh", 0.4)
		"music_box":
			AudioManager.instance.play_sfx("music_box", 0.5)

func banish(duration: float = -1) -> void:
	if duration > 0:
		config.banish_duration = duration
	_set_state(AIState.BANISHED)
	banish_timer = 0.0

func force_hunt() -> void:
	if current_state not in [AIState.HUNTING, AIState.ATTACKING, AIState.BANISHED]:
		_set_state(AIState.HUNTING)
		hunt_started.emit()
		hunt_timer = 0.0

func force_final_confrontation() -> void:
	_set_state(AIState.FINAL_CONFRONTATION)

func get_state() -> AIState:
	return current_state

func get_position() -> Vector2:
	return entity_position

func get_distance_to_player() -> float:
	if player_ref:
		return entity_position.distance_to(player_ref.global_position)
	return INF

func is_hunting() -> bool:
	return current_state == AIState.HUNTING

func is_attacking() -> bool:
	return current_state == AIState.ATTACKING

func is_banished() -> bool:
	return current_state == AIState.BANISHED

func get_encounter_count() -> int:
	return encounter_count

func reset_ai() -> void:
	current_state = AIState.IDLE
	current_behavior = BehaviorType.PASSIVE
	aggression_level = 1
	entity_position = home_position
	state_timer = 0.0
	hunt_timer = 0.0
	jumpscare_timer = 0.0
	banish_timer = 0.0
	teleport_timer = 0.0
	encounter_count = 0
	last_jumpscare_type = ""
	rooms_visited.clear()
	unlocked_rooms = ["entrance"]
	_load_difficulty_settings()
