extends CharacterBody2D

@onready var sprite: AnimatedSprite2D = %Sprite
@onready var collision: CollisionShape2D = %CollisionShape2D
@onready var interaction_area: Area2D = %InteractionArea
@onready var prompt_label: Label = %InteractionArea/Label
@onready var audio: AudioStreamPlayer2D = %AudioPlayer
@onready var dust: GpuParticles2D = %DustParticles

var door_id: String = ""
var destination_room: String = ""
var destination_spawn: String = ""
var locked: bool = false
var required_key: String = ""
var open: bool = false
var player_near: bool = false

func _ready() -> void:
	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)
	sprite.animation_finished.connect(_on_animation_finished)

func setup(door_id_param: String, dest_room: String, dest_spawn: String, locked_param: bool = false, key_id: String = "") -> void:
	door_id = door_id_param
	destination_room = dest_room
	destination_spawn = dest_spawn
	locked = locked_param
	required_key = key_id

	_update_visual_state()

func _update_visual_state() -> void:
	if open:
		sprite.play("open")
		collision.disabled = true
		interaction_area.monitoring = false
	elif locked:
		sprite.play("locked")
		collision.disabled = false
	else:
		sprite.play("closed")
		collision.disabled = false

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		player_near = true
		_check_interaction_availability()
		prompt_label.visible = true

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		player_near = false
		prompt_label.visible = false

func _check_interaction_availability() -> void:
	if open:
		prompt_label.text = "[E] Passar"
		prompt_label.font_color = Color(0.5, 1, 0.5, 1)
	elif locked:
		var has_key = InventoryManager.has_item(required_key)
		if has_key:
			prompt_label.text = "[E] Usar %s" % InventoryManager.get_item_display_name(required_key)
			prompt_label.font_color = Color(0.5, 0.8, 1, 1)
		else:
			prompt_label.text = "[Fechada] Requer: %s" % InventoryManager.get_item_display_name(required_key)
			prompt_label.font_color = Color(1, 0.5, 0.5, 1)
	else:
		prompt_label.text = "[E] Abrir porta"
		prompt_label.font_color = Color(0.9, 0.85, 0.9, 1)

func _unhandled_input(event: InputEvent) -> void:
	if not player_near or not InputManager.is_action_just_pressed("interact"):
		return

	if open:
		_transition_room()
	elif locked:
		var has_key = InventoryManager.has_item(required_key)
		if has_key:
			_unlock_and_open()
		else:
			AudioManager.play_sfx("door_locked", 0.7)
			UIManager.show_hint("Esta porta está trancada. Procure a %s." % InventoryManager.get_item_display_name(required_key), 3.0, "danger")
	else:
		_open_door()

func _open_door() -> void:
	open = true
	_update_visual_state()
	audio.play()
	dust.emitting = true

	# Verificar se é a porta principal para final de fuga
	if door_id == "main_exit":
		_check_escape_ending()

func _unlock_and_open() -> void:
	locked = false
	open = true
	InventoryManager.remove_item(required_key, 1)
	_update_visual_state()
	audio.play()
	dust.emitting = true
	UIManager.show_notification("Porta destrancada com %s!" % InventoryManager.get_item_display_name(required_key), 3.0, "success")

	if door_id == "main_exit":
		_check_escape_ending()

func _check_escape_ending() -> void:
	# Verificar se o jogador tem a Chave Mestra
	if InventoryManager.has_item("master_key"):
		GameManager.set_ending_available(GameManager.EndingType.ESCAPE, true)
		UIManager.show_notification("A Chave Mestra brilha na fechadura da porta principal...", 4.0, "item")

func _transition_room() -> void:
	SceneManager.change_scene(destination_room, "fade", 1.0, {"spawn_point": destination_spawn})

func _on_animation_finished() -> void:
	# Animação terminou
	pass

func try_open_from_other_side() -> void:
	# Chamado quando o jogador vem do outro lado
	if not open:
		_open_door()

func force_open() -> void:
	locked = false
	_open_door()

func force_close() -> void:
	open = false
	_update_visual_state()

func save_state() -> Dictionary:
	return {
		"door_id": door_id,
		"open": open,
		"locked": locked
	}

func load_state(data: Dictionary) -> void:
	open = data.get("open", false)
	locked = data.get("locked", locked)
	_update_visual_state()