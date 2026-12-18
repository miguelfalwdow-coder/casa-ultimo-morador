extends CharacterBody2D

@onready var sprite: AnimatedSprite2D = %Sprite
@onready var collision: CollisionShape2D = %CollisionShape2D
@onready var detection_area: Area2D = %DetectionArea
@onready var noise_detector: Area2D = %DetectionArea/NoiseDetector
@onready var attack_area: Area2D = %AttackArea
@onready var aura_effect: Node2D = %AuraEffect
@onready var sanity_effect: CanvasModulate = %SanityEffect
@onready var audio: AudioStreamPlayer2D = %AudioPlayer
@onready var footstep_timer: Timer = %FootstepTimer
@onready var state_timer: Timer = %StateTimer
@onready var jumpscare_timer: Timer = %JumpscareTimer

# Estados da IA
enum AIState {
	IDLE,
	PATROL,
	INVESTIGATE,
	CHASE,
	STALK,
	ATTACK,
	FEINT,
	TELEPORT,
	DESPAWN
}

var current_state: AIState = AIState.IDLE
var previous_state: AIState = AIState.IDLE

# Configurações por capítulo
var chapter_config: Dictionary = {
	1: {"speed": 60, "detection_range": 150, "aggression": 0.3, "teleport_chance": 0.05, "stalk_time": 5.0},
	2: {"speed": 80, "detection_range": 200, "aggression": 0.5, "teleport_chance": 0.1, "stalk_time": 8.0},
	3: {"speed": 100, "detection_range": 250, "aggression": 0.7, "teleport_chance": 0.15, "stalk_time": 10.0},
	4: {"speed": 120, "detection_range": 300, "aggression": 0.9, "teleport_chance": 0.2, "stalk_time": 15.0}
}

var current_chapter: int = 1
var config: Dictionary = {}

# Targets
var player: Node2D = null
var last_known_position: Vector2 = Vector2.ZERO
var patrol_points: Array[Vector2] = []
var current_patrol_index: int = 0

# Timers internos
var state_time: float = 0.0
var stalk_timer: float = 0.0
var jumpscare_ready: bool = false
var can_attack: bool = true

# Sanidade
var sanity_drain_rate: float = 5.0  # Por segundo quando próximo
var max_sanity_range: float = 300.0

# Movimento
var velocity_target: Vector2 = Vector2.ZERO
var acceleration: float = 500.0
var deceleration: float = 800.0

# Efeitos visuais
var flicker_timer: float = 0.0
var phase_shift: bool = false

func _ready() -> void:
	_setup_signals()
	_load_animations()
	_apply_chapter_config(1)

	# Conectar área de ataque
	attack_area.body_entered.connect(_on_attack_area_entered)

	# Timer de passos
	footstep_timer.timeout.connect(_play_footstep)

	# Timer de estado
	state_timer.timeout.connect(_on_state_timer_timeout)

	# Timer de jumpscare
	jumpscare_timer.timeout.connect(_execute_jumpscare)

	# Iniciar patrulha inicial
	call_deferred("_start_patrol")

func _setup_signals() -> void:
	detection_area.body_entered.connect(_on_detection_entered)
	detection_area.body_exited.connect(_on_detection_exited)
	noise_detector.body_entered.connect(_on_noise_detected)

func _load_animations() -> void:
	var anim_path = "res://assets/sprites/entities/observer.tres"
	if ResourceLoader.exists(anim_path):
		sprite.sprite_frames = load(anim_path)

func _apply_chapter_config(chapter: int) -> void:
	current_chapter = chapter
	config = chapter_config.get(chapter, chapter_config[1])

	# Ajustar raio de detecção
	(detection_area.get_node("CollisionShape").shape as CircleShape2D).radius = config.detection_range
	(noise_detector.get_node("CollisionShape").shape as CircleShape2D).radius = config.detection_range * 2

func _start_patrol() -> void:
	# Gerar pontos de patrulha baseados nas salas acessíveis
	patrol_points = HouseManager.get_patrol_points()
	if patrol_points.size() > 0:
		current_patrol_index = randi() % patrol_points.size()
		_change_state(AIState.PATROL)

func _process(delta: float) -> void:
	if GameManager.get_state() != GameManager.GameState.PLAYING:
		return

	_update_timers(delta)
	_update_ai(delta)
	_update_movement(delta)
	_update_visual_effects(delta)
	_update_sanity_effect(delta)

func _update_timers(delta: float) -> void:
	state_time += delta
	flicker_timer += delta

func _update_ai(delta: float) -> void:
	if not player or current_state == AIState.DESPAWN:
		return

	var distance_to_player = global_position.distance_to(player.global_position)
	var config_speed = config.speed
	var config_aggression = config.aggression

	match current_state:
		AIState.IDLE:
			if state_time > 2.0:
				_change_state(AIState.PATROL)

		AIState.PATROL:
			_patrol_behavior(delta)
			# Verificar se deve investigar ruído ou ver jogador
			if distance_to_player < config.detection_range * 0.5:
				_change_state(AIState.INVESTIGATE)

		AIState.INVESTIGATE:
			_investigate_behavior(delta)
			if distance_to_player < config.detection_range:
				if randf() < config_aggression:
					_change_state(AIState.CHASE)
				else:
					_change_state(AIState.STALK)

		AIState.STALK:
			_stalk_behavior(delta)
			stalk_timer += delta
			if stalk_timer > config.stalk_time:
				if randf() < 0.5:
					_change_state(AIState.CHASE)
				else:
					_change_state(AIState.TELEPORT)

		AIState.CHASE:
			_chase_behavior(delta)
			if distance_to_player < 50:
				_change_state(AIState.ATTACK)

		AIState.ATTACK:
			_attack_behavior(delta)

		AIState.FEINT:
			_feint_behavior(delta)

		AIState.TELEPORT:
			_teleport_behavior(delta)

func _patrol_behavior(delta: float) -> void:
	if patrol_points.empty():
		return

	var target = patrol_points[current_patrol_index]
	var direction = (target - global_position).normalized()

	if global_position.distance_to(target) < 30:
		current_patrol_index = (current_patrol_index + 1) % patrol_points.size()
		# Chance de teleportar entre pontos distantes
		if randf() < config.teleport_chance:
			_change_state(AIState.TELEPORT)
	else:
		velocity_target = direction * config_speed * 0.5

func _investigate_behavior(delta: float) -> void:
	if last_known_position != Vector2.ZERO:
		var direction = (last_known_position - global_position).normalized()
		velocity_target = direction * config_speed * 0.7

		if global_position.distance_to(last_known_position) < 30:
			last_known_position = Vector2.ZERO
			_change_state(AIState.STALK)
	else:
		_change_state(AIState.STALK)

func _stalk_behavior(delta: float) -> void:
	# Ficar perto do jogador mas não atacar ainda
	if player:
		var direction = (player.global_position - global_position).normalized()
		var distance = global_position.distance_to(player.global_position)

		# Manter distância de stalking (100-150)
		if distance > 150:
			velocity_target = direction * config_speed * 0.6
		elif distance < 80:
			velocity_target = -direction * config_speed * 0.4
		else:
			velocity_target = Vector2.ZERO

		# Olhar para o jogador
		sprite.flip_h = player.global_position.x < global_position.x

func _chase_behavior(delta: float) -> void:
	if player:
		var direction = (player.global_position - global_position).normalized()
		velocity_target = direction * config_speed

		sprite.flip_h = player.global_position.x < global_position.x

		# Chance de feint (finta)
		if randf() < 0.02 and state_time > 1.0:
			_change_state(AIState.FEINT)

func _attack_behavior(delta: float) -> void:
	velocity_target = Vector2.ZERO

	if can_attack and jumpscare_ready:
		_prepare_jumpscare()

func _feint_behavior(delta: float) -> void:
	# Movimento errático para confundir
	var rand_dir = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
	velocity_target = rand_dir * config_speed * 1.5

	if state_time > 0.5:
		_change_state(AIState.CHASE)

func _teleport_behavior(delta: float) -> void:
	# Teleport para perto do jogador ou ponto de patrulha
	if player and randf() < 0.7:
		# Teleport atrás do jogador
		var behind_pos = player.global_position - (player.velocity.normalized() * 100)
		# Validar posição
		if _is_position_valid(behind_pos):
			global_position = behind_pos
		else:
			# Tentar posição aleatória perto
			for i in range(5):
				var rand_pos = player.global_position + Vector2(randf_range(-150, 150), randf_range(-150, 150))
				if _is_position_valid(rand_pos):
					global_position = rand_pos
					break
	else:
		# Teleport para ponto de patrulha aleatório
		if patrol_points.size() > 0:
			global_position = patrol_points[randi() % patrol_points.size()]

	# Efeito visual de teleport
	_play_teleport_effect()

	# Cooldown após teleport
	_change_state(AIState.IDLE)
	state_timer.start(2.0)

func _is_position_valid(pos: Vector2) -> void:
	# Verificar se não está dentro de parede
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsPointQueryParameters2D.create(pos)
	var result = space_state.intersect_point(query)
	return result.size() == 0

func _prepare_jumpscare() -> void:
	jumpscare_ready = false
	can_attack = false
	jumpscare_timer.start(0.5)  # Delay antes do jumpscare

	# Parar movimento
	velocity_target = Vector2.ZERO

	# Olhar para o jogador
	if player:
		sprite.flip_h = player.global_position.x < global_position.x
		sprite.play("attack_windup")

	AudioManager.play_sfx("entity_attack_warning", 1.0)

func _execute_jumpscare() -> void:
	# Trigger jumpscare no UIManager
	UIManager.trigger_jumpscare("observer")

	# Dano ao jogador
	if player and player.has_method("take_damage"):
		player.take_damage(30)

	# Efeito de sanidade massivo
	GameManager.modify_sanity(-30)

	# Após jumpscare, recuar
	_change_state(AIState.STALK)
	stalk_timer = 0.0
	can_attack = false

	# Cooldown de ataque
	var attack_cooldown_timer = Timer.new()
	attack_cooldown_timer.one_shot = true
	attack_cooldown_timer.wait_time = 10.0
	attack_cooldown_timer.timeout.connect(_reset_attack_cooldown)
	add_child(attack_cooldown_timer)
	attack_cooldown_timer.start()

func _reset_attack_cooldown() -> void:
	can_attack = true
	jumpscare_ready = true

func _on_state_timer_timeout() -> void:
	# Timer genérico para transições de estado
	if current_state == AIState.IDLE:
		_change_state(AIState.PATROL)

func _play_footstep() -> void:
	if current_state in [AIState.PATROL, AIState.INVESTIGATE, AIState.STALK, AIState.CHASE]:
		AudioManager.play_sfx("entity_footstep", 0.4, global_position)

func _play_teleport_effect() -> void:
	AudioManager.play_sfx("entity_teleport", 0.8, global_position)

	# Partículas
	var particles = preload("res://scenes/effects/entity_teleport_particles.tscn").instantiate()
	particles.global_position = global_position
	get_parent().add_child(particles)

	# Flash visual
	sprite.modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 1.0, 0.3)

func _update_movement(delta: float) -> void:
	# Suavizar velocidade
	velocity = velocity.lerp(velocity_target, acceleration * delta)

	# Aplicar movimento
	move_and_slide()

	# Atualizar animação baseada na velocidade
	if velocity.length() > 10:
		sprite.play("walk")
		sprite.speed_scale = 1.0 + velocity.length() / 200.0
	else:
		sprite.play("idle")
		sprite.speed_scale = 1.0

func _update_visual_effects(delta: float) -> void:
	# Efeito de piscar baseado no estado
	match current_state:
		AIState.STALK:
			# Piscar lento
			if fmod(flicker_timer, 2.0) < 0.1:
				sprite.modulate = Color(1, 1, 1, 0.5)
			else:
				sprite.modulate = Color(1, 1, 1, 1)
		AIState.CHASE:
			# Piscar rápido
			if fmod(flicker_timer, 0.5) < 0.1:
				sprite.modulate = Color(1, 0.5, 0.5, 0.8)
			else:
				sprite.modulate = Color(1, 1, 1, 1)
		AIState.ATTACK:
			# Vermelho intenso
			sprite.modulate = Color(1, 0.2, 0.2, 1)
		_:
			sprite.modulate = Color(1, 1, 1, 1)

	# Fase shift (transparência) quando sanidade baixa
	var sanity = GameManager.get_sanity()
	if sanity < 30:
		phase_shift = true
		sprite.modulate = Color(1, 1, 1, 0.7 + sin(flicker_timer * 5) * 0.2)
	else:
		phase_shift = false

func _update_sanity_effect(delta: float) -> void:
	if not player:
		return

	var distance = global_position.distance_to(player.global_position)
	if distance < max_sanity_range:
		var intensity = 1.0 - (distance / max_sanity_range)
		var drain = sanity_drain_rate * intensity * delta
		GameManager.modify_sanity(-drain)

		# Efeito visual no jogador
		sanity_effect.color = Color(1, 1, 1, intensity * 0.3)
	else:
		sanity_effect.color = Color(1, 1, 1, 0)

func _change_state(new_state: AIState) -> void:
	if new_state == current_state:
		return

	previous_state = current_state
	current_state = new_state
	state_time = 0.0

	# Configurar timers baseados no estado
	match new_state:
		AIState.STALK:
			stalk_timer = 0.0
		AIState.INVESTIGATE:
			state_timer.start(5.0)
		AIState.CHASE:
			state_timer.start(10.0)  # Max chase time

	# Log para debug
	print("[Observer] Estado alterado: %s -> %s" % [previous_state, new_state])

func _on_detection_entered(body: Node) -> void:
	if body.is_in_group("player"):
		player = body
		last_known_position = body.global_position

		if current_state == AIState.PATROL or current_state == AIState.IDLE:
			_change_state(AIState.INVESTIGATE)

func _on_detection_exited(body: Node) -> void:
	if body.is_in_group("player"):
		last_known_position = body.global_position
		player = null

		if current_state == AIState.INVESTIGATE:
			# Continuar investigando última posição conhecida
			pass

func _on_noise_detected(body: Node) -> void:
	if body.is_in_group("player") and current_state != AIState.CHASE and current_state != AIState.ATTACK:
		last_known_position = body.global_position
		_change_state(AIState.INVESTIGATE)

func _on_attack_area_entered(body: Node) -> void:
	if body.is_in_group("player") and current_state == AIState.ATTACK:
		# Já tratado pelo jumpscare
		pass

func set_player(target: Node2D) -> void:
	player = target

func force_despawn() -> void:
	_change_state(AIState.DESPAWN)
	velocity_target = Vector2.ZERO
	visible = false
	collision.disabled = true
	detection_area.monitoring = false

func force_spawn_at(position: Vector2) -> void:
	global_position = position
	visible = true
	collision.disabled = false
	detection_area.monitoring = true
	_change_state(AIState.IDLE)

func set_chapter(chapter: int) -> void:
	_apply_chapter_config(chapter)

func get_state_name() -> String:
	match current_state:
		AIState.IDLE: return "Ocioso"
		AIState.PATROL: return "Patrulha"
		AIState.INVESTIGATE: return "Investigando"
		AIState.STALK: return "Espreitando"
		AIState.CHASE: return "Perseguindo"
		AIState.ATTACK: return "Atacando"
		AIState.FEINT: return "Finta"
		AIState.TELEPORT: return "Teleportando"
		AIState.DESPAWN: return "Desaparecido"
		_: return "Desconhecido"

func save_state() -> Dictionary:
	return {
		"position": global_position,
		"state": current_state,
		"chapter": current_chapter,
		"patrol_index": current_patrol_index
	}

func load_state(data: Dictionary) -> void:
	global_position = data.get("position", global_position)
	current_chapter = data.get("chapter", 1)
	_apply_chapter_config(current_chapter)
	current_patrol_index = data.get("patrol_index", 0)
	_change_state(AIState(data.get("state", 0)))