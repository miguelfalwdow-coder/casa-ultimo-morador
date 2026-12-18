extends CharacterBody2D

class_name PlayerController

signal position_changed(position: Vector2)
signal room_changed(room_name: String)
signal interaction_available(interactable: Node, action: String)
signal interaction_unavailable()
signal item_picked_up(item_id: String)
signal document_read(doc_id: String)
signal sanity_changed(value: float)
signal flashlight_toggled(enabled: bool)
signal damage_taken(amount: float, source: String)
signal death()

@export var move_speed: float = 180.0
@export var run_speed: float = 300.0
@export var acceleration: float = 15.0
@export var interaction_range: float = 50.0

# Componentes
@onready var sprite: AnimatedSprite2D = %Sprite
@onready var collision: CollisionShape2D = %CollisionShape2D
@onready var interaction_area: Area2D = %InteractionArea
@onready var flashlight: Light2D = %Flashlight
@onready var sanity_shader: ShaderMaterial = %SanityEffect

# Estado de movimento
var current_speed: float = 0.0
var target_velocity: Vector2 = Vector2.ZERO
var is_running: bool = false
var last_direction: Vector2 = Vector2(0, 1)  # Para animação

# Interação
var current_interactable: Node = null
var current_interaction_action: String = ""
var interaction_cooldown: float = 0.0

# Lanterna
var flashlight_enabled: bool = false
var flashlight_battery: float = 100.0
var flashlight_drain_rate: float = 5.0  # por segundo
var flashlight_recharge_rate: float = 2.0

# Sanidade visual
var current_sanity: float = 100.0

# Referências de sala atual
var current_room: String = "entrance"
var previous_room: String = ""

# Posição de spawn
var spawn_position: Vector2 = Vector2(640, 120)

# Instância singleton
static var instance: PlayerController = null

func _ready() -> void:
	instance = self
	ProcessMode = ProcessModeEnum.ALWAYS
	_setup_collision()
	_setup_animations()
	_setup_interaction_area()
	_restore_state()

func _setup_collision() -> void:
	collision_layer = 1
	collision_mask = 6  # Walls + Triggers

func _setup_animations() -> void:
	if sprite and sprite.sprite_frames:
		# Verificar se temos as animações necessárias
		var frames = sprite.sprite_frames
		var required_anims = [
			"idle_down", "idle_up", "idle_left", "idle_right",
			"walk_down", "walk_up", "walk_left", "walk_right",
			"run_down", "run_up", "run_left", "run_right"
		]
		for anim in required_anims:
			if not frames.has_animation(anim):
				print("Animação faltando: ", anim)

func _setup_interaction_area() -> void:
	interaction_area.area_entered.connect(_on_interaction_area_entered)
	interaction_area.area_exited.connect(_on_interaction_area_exited)

func _restore_state() -> void:
	# Restaurar posição salva
	if GameManager.has_flag("player_position"):
		var pos = GameManager.get_flag("player_position")
		if pos is Vector2:
			global_position = pos
	else:
		global_position = spawn_position

	# Restaurar sala
	if GameManager.has_flag("player_room"):
		current_room = GameManager.get_flag("player_room")
		previous_room = current_room

func _process(delta: float) -> void:
	_handle_movement(delta)
	_update_animation(delta)
	_update_flashlight(delta)
	_update_sanity_shader()
	_update_interaction_cooldown(delta)
	_check_room_transition()

func _physics_process(delta: float) -> void:
	velocity = target_velocity
	move_and_slide()
	position_changed.emit(global_position)

func _handle_movement(delta: float) -> void:
	var input_dir = InputManager.get_move_direction()
	var speed = run_speed if (is_running and InputManager.is_running()) else move_speed

	if input_dir != Vector2.ZERO:
		target_velocity = input_dir * speed
		last_direction = input_dir
	else:
		target_velocity = Vector2.ZERO

	# Suavizar aceleração
	velocity = velocity.lerp(target_velocity, acceleration * delta)

func _update_animation(delta: float) -> void:
	if not sprite or not sprite.sprite_frames:
		return

	var moving = velocity.length() > 10
	var running = is_running and InputManager.is_running()

	# Determinar direção da animação (isométrico 8 direções)
	var anim_dir = _get_animation_direction(last_direction)

	var prefix = "idle_"
	if moving:
		prefix = "run_" if running else "walk_"

	var anim_name = prefix + anim_dir

	if sprite.animation != anim_name and sprite.sprite_frames.has_animation(anim_name):
		sprite.play(anim_name)

	# Flip horizontal para esquerda/direita
	if anim_dir == "left":
		sprite.flip_h = true
	elif anim_dir == "right":
		sprite.flip_h = false

func _get_animation_direction(dir: Vector2) -> String:
	if dir == Vector2.ZERO:
		return "down"

	var angle = atan2(dir.y, dir.x)
	var deg = rad_to_deg(angle)

	# 8 direções: down, down-right, right, up-right, up, up-left, left, down-left
	if deg >= -22.5 and deg < 22.5:
		return "right"
	elif deg >= 22.5 and deg < 67.5:
		return "down_right"
	elif deg >= 67.5 and deg < 112.5:
		return "down"
	elif deg >= 112.5 and deg < 157.5:
		return "down_left"
	elif deg >= 157.5 or deg < -157.5:
		return "left"
	elif deg >= -157.5 and deg < -112.5:
		return "up_left"
	elif deg >= -112.5 and deg < -67.5:
		return "up"
	elif deg >= -67.5 and deg < -22.5:
		return "up_right"

	return "down"

func _update_flashlight(delta: float) -> void:
	if flashlight_enabled:
		flashlight_battery -= flashlight_drain_rate * delta
		if flashlight_battery <= 0:
			flashlight_battery = 0
			toggle_flashlight()
	else:
		flashlight_battery = min(flashlight_battery + flashlight_recharge_rate * delta, 100.0)

	flashlight.enabled = flashlight_enabled
	UIManager.get_ui_node("HUD")?.update_flashlight_battery(flashlight_battery)

func _update_sanity_shader() -> void:
	if sanity_shader:
		current_sanity = GameManager.sanity
		sanity_shader.set_shader_parameter("sanity", current_sanity / 100.0)
		sanity_shader.set_shader_parameter("time", Time.get_ticks_msec() / 1000.0)

func _update_interaction_cooldown(delta: float) -> void:
	if interaction_cooldown > 0:
		interaction_cooldown -= delta

func _check_room_transition() -> void:
	# Verificar em qual sala o jogador está baseado na posição
	var new_room = _get_room_at_position(global_position)
	if new_room != current_room:
		previous_room = current_room
		current_room = new_room
		room_changed.emit(current_room)
		GameManager.add_flag("area_visited_%s" % current_room)
		GameManager.visit_room(current_room)
		GameManager.add_flag("player_room", current_room)
		GameManager.add_flag("player_position", global_position)

		# Notificar ObserverAI
		if ObserverAI.is_instance_valid():
			ObserverAI.unlock_room(current_room)

func _get_room_at_position(pos: Vector2) -> String:
	# Definir bounds aproximados de cada sala
	var room_bounds = {
		"entrance": Rect2(480, 40, 320, 160),
		"living_room": Rect2(190, 220, 320, 160),
		"kitchen": Rect2(690, 220, 320, 160),
		"bathroom": Rect2(810, 420, 280, 160),
		"hallway_1": Rect2(380, 340, 240, 120),
		"hallway_2": Rect2(620, 340, 260, 120),
		"elias_bedroom": Rect2(130, 420, 240, 160),
		"master_bedroom": Rect2(130, 70, 240, 160),
		"study": Rect2(30, 220, 240, 160),
		"basement": Rect2(480, 640, 320, 160),
		"attic": Rect2(480, -20, 320, 160),
		"final_room": Rect2(480, 280, 320, 160)
	}

	for room in room_bounds:
		if room_bounds[room].has_point(pos):
			return room

	return current_room  # Manter sala anterior se não estiver em nenhuma

func _on_interaction_area_entered(area: Area2D) -> void:
	if area.has_method("get_interaction_data"):
		var data = area.get_interaction_data()
		current_interactable = area
		current_interaction_action = data.action
		interaction_available.emit(area, data.action)
		UIManager.set_interaction_prompt(data.prompt, true)

func _on_interaction_area_exited(area: Area2D) -> void:
	if area == current_interactable:
		current_interactable = null
		current_interaction_action = ""
		interaction_unavailable.emit()
		UIManager.set_interaction_prompt("", false)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E, KEY_SPACE, KEY_ENTER:
				_try_interact()
			KEY_F:
				toggle_flashlight()
			KEY_I, KEY_TAB:
				UIManager.toggle_inventory()

func _try_interact() -> void:
	if interaction_cooldown > 0 or not current_interactable:
		return

	if current_interactable and current_interactable.has_method("interact"):
		var result = current_interactable.interact(current_interaction_action)
		if result:
			interaction_cooldown = 0.3
			AudioManager.play_sfx("ui_click", 0.6)

func interact_with_object(obj: Node, action: String) -> bool:
	if obj.has_method("interact"):
		return obj.interact(action)
	return false

# Métodos estáticos para acesso global
static func get_instance() -> PlayerController:
	return instance

static func toggle_flashlight() -> void:
	if instance:
		instance.flashlight_enabled = not instance.flashlight_enabled
		instance.flashlight_toggled.emit(instance.flashlight_enabled)
		AudioManager.play_sfx("switch_click", 0.5)

static func light_temp_source() -> void:
	if instance and instance.flashlight_battery > 10:
		instance.flashlight_enabled = true
		instance.flashlight_battery -= 10
		instance.flashlight_toggled.emit(true)

func take_damage(amount: float, source: String) -> void:
	GameManager.change_sanity(-amount)
	damage_taken.emit(amount, source)
	AudioManager.play_sfx("sanity_break", 0.5)

	if GameManager.sanity <= 0:
		die()

func die() -> void:
	death.emit()
	GameManager.register_death()
	AudioManager.play_music("game_over", 1.0)
	UIManager.show_game_over()

func heal_sanity(amount: float) -> void:
	GameManager.change_sanity(amount)
	AudioManager.play_sfx("ui_success", 0.7)

func set_spawn_position(pos: Vector2) -> void:
	spawn_position = pos

func respawn() -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	target_velocity = Vector2.ZERO

func save_state() -> void:
	GameManager.add_flag("player_position", global_position)
	GameManager.add_flag("player_room", current_room)

func is_near_mechanism() -> bool:
	if current_interactable and current_interactable.has_method("is_mechanism"):
		return current_interactable.is_mechanism()
	return false

func is_near_device() -> bool:
	if current_interactable and current_interactable.has_method("is_device"):
		return current_interactable.is_device()
	return false

func is_at_ritual_spot() -> bool:
	if current_interactable and current_interactable.has_method("is_ritual_spot"):
		return current_interactable.is_ritual_spot()
	return false

func activate_mechanism(item_id: String) -> void:
	if current_interactable and current_interactable.has_method("activate_with_item"):
		current_interactable.activate_with_item(item_id)

func activate_device(item_id: String) -> void:
	if current_interactable and current_interactable.has_method("activate_with_item"):
		current_interactable.activate_with_item(item_id)

func light_ritual_candle() -> void:
	if current_interactable and current_interactable.has_method("light_candle"):
		current_interactable.light_candle()

func get_current_room() -> String:
	return current_room

func get_flashlight_battery() -> float:
	return flashlight_battery

func set_flashlight_battery(value: float) -> void:
	flashlight_battery = clamp(value, 0.0, 100.0)
