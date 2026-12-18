extends StaticBody2D

@onready var sprite: AnimatedSprite2D = %Sprite
@onready var collision: CollisionShape2D = %CollisionShape2D
@onready var interaction_area: Area2D = %InteractionArea
@onready var prompt_label: Label = %InteractionArea/Label
@onready var components: Node2D = %PuzzleComponents
@onready var audio: AudioStreamPlayer2D = %AudioPlayer

var mechanism_id: String = ""
var puzzle_id: String = ""
var mechanism_type: String = "lever"  # lever, button, dial, pressure_plate, candle, mirror, etc.
var state: int = 0  # Estado atual do mecanismo
var max_states: int = 2
var solved: bool = false
var requires_item: String = ""
var player_near: bool = false
var interaction_cooldown: float = 0.0

signal state_changed(new_state: int)
signal mechanism_solved()

func _ready() -> void:
	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)
	set_process(true)

func _process(delta: float) -> void:
	if interaction_cooldown > 0:
		interaction_cooldown -= delta

func setup(mechanism_id_param: String, puzzle_id_param: String, type_param: String, max_states_param: int = 2, item_req: String = "") -> void:
	mechanism_id = mechanism_id_param
	puzzle_id = puzzle_id_param
	mechanism_type = type_param
	max_states = max_states_param
	requires_item = item_req
	state = 0
	solved = false

	_configurar_visual()
	_update_prompt()

func _configurar_visual() -> void:
	var sprite_path = "res://assets/sprites/mechanisms/%s.tres" % mechanism_type
	if ResourceLoader.exists(sprite_path):
		sprite.sprite_frames = load(sprite_path)
		sprite.play("state_%d" % state)

	# Ajustar área de interação baseada no tipo
	match mechanism_type:
		"lever", "switch":
			(interaction_area.get_node("CollisionShape").shape as RectangleShape2D).size = Vector2(80, 80)
		"button", "pressure_plate":
			(interaction_area.get_node("CollisionShape").shape as RectangleShape2D).size = Vector2(64, 64)
		"dial", "valve":
			(interaction_area.get_node("CollisionShape").shape as RectangleShape2D).size = Vector2(96, 96)
		"candle":
			(interaction_area.get_node("CollisionShape").shape as RectangleShape2D).size = Vector2(48, 80)
		"mirror":
			(interaction_area.get_node("CollisionShape").shape as RectangleShape2D).size = Vector2(80, 120)
		_:
			(interaction_area.get_node("CollisionShape").shape as RectangleShape2D).size = Vector2(96, 96)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		player_near = true
		_update_prompt()
		prompt_label.visible = true

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		player_near = false
		prompt_label.visible = false

func _update_prompt() -> void:
	if solved:
		prompt_label.text = "[Resolvido]"
		prompt_label.font_color = Color(0.5, 1, 0.5, 1)
	elif requires_item != "" and not InventoryManager.has_item(requires_item):
		prompt_label.text = "Requer: %s" % InventoryManager.get_item_display_name(requires_item)
		prompt_label.font_color = Color(1, 0.5, 0.5, 1)
	else:
		var action_name = _get_action_name()
		prompt_label.text = "[E] %s" % action_name
		prompt_label.font_color = Color(0.7, 0.9, 0.7, 1)

func _get_action_name() -> String:
	match mechanism_type:
		"lever": return "Puxar alavanca"
		"switch": return "Virar interruptor"
		"button": return "Pressionar botão"
		"dial": return "Girar mostrador"
		"valve": return "Girar válvula"
		"pressure_plate": return "Pisar"
		"candle": return "Acender/Apagar"
		"mirror": return "Rotacionar espelho"
		"book": return "Mover livro"
		"statue": return "Rotacionar estátua"
		_: return "Interagir"

func _unhandled_input(event: InputEvent) -> void:
	if not player_near or not InputManager.is_action_just_pressed("interact") or interaction_cooldown > 0:
		return

	if solved:
		return

	if requires_item != "" and not InventoryManager.has_item(requires_item):
		AudioManager.play_sfx("mechanism_locked", 0.5)
		UIManager.show_hint("Falta o item necessário: %s" % InventoryManager.get_item_display_name(requires_item), 3.0, "danger")
		return

	_interact()

	interaction_cooldown = 0.3

func _interact() -> void:
	# Tocar som específico do mecanismo
	var sound = _get_interaction_sound()
	AudioManager.play_sfx(sound, 0.7)

	# Animar mudança de estado
	var prev_state = state

	match mechanism_type:
		"lever", "switch", "button", "pressure_plate", "candle":
			# Binário: 0 ou 1
			state = 1 - state
		"dial", "valve", "mirror", "statue":
			# Múltiplos estados
			state = (state + 1) % max_states
		"book":
			# Livro pode ter 3 posições
			state = (state + 1) % 3
		_:
			state = (state + 1) % max_states

	# Atualizar visual
	sprite.play("state_%d" % state)

	# Emitir sinal
	emit_signal("state_changed", state)

	# Verificar se resolveu o puzzle
	if puzzle_id != "":
		_check_puzzle_solution()

	# Feedback visual
	_play_feedback_animation()

func _get_interaction_sound() -> String:
	match mechanism_type:
		"lever": return "lever_pull"
		"switch": return "switch_flip"
		"button": return "button_press"
		"dial": return "dial_turn"
		"valve": return "valve_turn"
		"pressure_plate": return "plate_press"
		"candle": return "candle_light"
		"mirror": return "mirror_rotate"
		"book": return "book_move"
		"statue": return "statue_rotate"
		_: return "mechanism_click"

func _check_puzzle_solution() -> void:
	# O PuzzleManager verifica se todos os mecanismos do puzzle estão no estado correto
	var solved_state = PuzzleManager.check_mechanism_state(puzzle_id, mechanism_id, state)
	if solved_state:
		_solve_mechanism()

func _solve_mechanism() -> void:
	solved = true
	AudioManager.play_sfx("puzzle_mechanism_solve", 1.0)

	# Visual de resolvido
	sprite.play("solved")

	emit_signal("mechanism_solved")

	UIManager.show_notification("Mecanismo ativado!", 3.0, "success")

	_update_prompt()

func _play_feedback_animation() -> void:
	# Pequeno shake ou pulse
	var tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2(1.1, 1.1), 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "scale", Vector2(1.0, 1.0), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func force_state(new_state: int) -> void:
	state = clamp(new_state, 0, max_states - 1)
	sprite.play("state_%d" % state)
	_update_prompt()

	# Verificar puzzle
	if puzzle_id != "":
		_check_puzzle_solution()

func reset() -> void:
	state = 0
	solved = false
	sprite.play("state_0")
	_update_prompt()

func save_state() -> Dictionary:
	return {
		"mechanism_id": mechanism_id,
		"state": state,
		"solved": solved
	}

func load_state(data: Dictionary) -> void:
	state = data.get("state", 0)
	solved = data.get("solved", false)
	sprite.play("state_%d" % state)
	if solved:
		sprite.play("solved")
	_update_prompt()