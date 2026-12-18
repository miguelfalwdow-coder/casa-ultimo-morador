extends Node

class_name InputManager

static var instance: InputManager

# Configurações de input
var touch_deadzone: float = 20.0
var joystick_radius: float = 80.0
var joystick_sensitivity: float = 1.0

# Estado do joystick virtual
var _joystick_active: bool = false
var _joystick_id: int = -1
var _joystick_center: Vector2 = Vector2.ZERO
var _joystick_current: Vector2 = Vector2.ZERO
var _joystick_direction: Vector2 = Vector2.ZERO

# Estado dos botões virtuais
var _interact_pressed: bool = false
var _run_pressed: bool = false
var _inventory_pressed: bool = false
var _pause_pressed: bool = false

# Referências UI
var _virtual_joystick: Control
var _interact_button: TextureButton
var _run_button: TextureButton
var _inventory_button: TextureButton
var _pause_button: TextureButton

# Sinais
signal joystick_moved(direction: Vector2)
signal interact_pressed
signal interact_released
signal run_toggled(pressed: bool)
signal inventory_toggled
signal pause_toggled

func _ready() -> void:
	instance = self
	_setup_virtual_controls()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func _setup_virtual_controls() -> void:
	# Este método será chamado pela UI para registrar os controles virtuais
	pass

func register_virtual_controls(joystick: Control, interact_btn: TextureButton, run_btn: TextureButton, inventory_btn: TextureButton, pause_btn: TextureButton) -> void:
	_virtual_joystick = joystick
	_interact_button = interact_btn
	_run_button = run_btn
	_inventory_button = inventory_btn
	_pause_button = pause_btn

	# Conectar sinais dos botões
	if _interact_button:
		_interact_button.pressed.connect(_on_interact_pressed)
		_interact_button.released.connect(_on_interact_released)
	if _run_button:
		_run_button.toggled.connect(_on_run_toggled)
	if _inventory_button:
		_inventory_button.pressed.connect(_on_inventory_pressed)
	if _pause_button:
		_pause_button.pressed.connect(_on_pause_pressed)

	# Touch events no joystick
	if _virtual_joystick:
		_virtual_joystick.gui_input.connect(_on_joystick_gui_input)

## Processamento de Input
func _unhandled_input(event: InputEvent) -> void:
	if GameManager.instance.current_state == GameManager.instance.GameState.MAIN_MENU:
		_handle_menu_input(event)
		return

	if GameManager.instance.current_state in [GameManager.instance.GameState.GAME_OVER, GameManager.instance.GameState.ENDING]:
		_handle_ui_only_input(event)
		return

	# Input de movimento (teclado)
	_handle_keyboard_movement(event)

	# Input de ações
	_handle_action_inputs(event)

	# Touch screen (se não usar joystick virtual)
	if event is InputEventScreenTouch and not _joystick_active:
		_handle_touch_movement(event)

	# Mouse (para debug/editor)
	if event is InputEventMouseButton:
		_handle_mouse_input(event)

func _handle_menu_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_UP, KEY_W: _navigate_menu(-1)
			KEY_DOWN, KEY_S: _navigate_menu(1)
			KEY_ENTER, KEY_SPACE, KEY_KP_ENTER: _confirm_menu_selection()
			KEY_ESCAPE: _back_menu()

func _handle_ui_only_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if GameManager.instance.current_state == GameManager.instance.GameState.GAME_OVER:
			SceneManager.instance.retry_from_checkpoint()
		elif GameManager.instance.current_state == GameManager.instance.GameState.ENDING:
			SceneManager.instance.return_to_main_menu()

func _handle_keyboard_movement(event: InputEvent) -> void:
	if event is InputEventKey:
		var direction = Vector2.ZERO
		match event.keycode:
			KEY_W, KEY_UP: direction.y = -1
			KEY_S, KEY_DOWN: direction.y = 1
			KEY_A, KEY_LEFT: direction.x = -1
			KEY_D, KEY_RIGHT: direction.x = 1
			KEY_Q: direction = Vector2(-1, -1)
			KEY_E: direction = Vector2(1, -1)
			KEY_Z: direction = Vector2(-1, 1)
			KEY_C: direction = Vector2(1, 1)

		if direction != Vector2.ZERO:
			direction = direction.normalized()
			_set_keyboard_direction(direction, event.pressed)

func _set_keyboard_direction(direction: Vector2, pressed: bool) -> void:
	# Para movimento em 8 direções com teclado
	# Implementação simplificada - o Player lida com a combinação
	pass

func _handle_action_inputs(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_E, KEY_SPACE, KEY_ENTER:
				if not _interact_pressed:
					_interact_pressed = true
					interact_pressed.emit()
			KEY_I, KEY_TAB:
				_inventory_pressed = true
				inventory_toggled.emit()
			KEY_ESCAPE:
				_pause_pressed = true
				pause_toggled.emit()
			KEY_SHIFT:
				_run_pressed = true
				run_toggled.emit(true)

	elif event is InputEventKey and not event.pressed:
		match event.keycode:
			KEY_E, KEY_SPACE, KEY_ENTER:
				_interact_pressed = false
				interact_released.emit()
			KEY_I, KEY_TAB:
				_inventory_pressed = false
			KEY_ESCAPE:
				_pause_pressed = false
			KEY_SHIFT:
				_run_pressed = false
				run_toggled.emit(false)

	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			0: # A / Cross
				interact_pressed.emit()
			1: # B / Circle
				run_toggled.emit(true)
			2: # X / Square
				inventory_toggled.emit()
			7: # Start / Options
				pause_toggled.emit()

	elif event is InputEventJoypadButton and not event.pressed:
		match event.button_index:
			0:
				interact_released.emit()
			1:
				run_toggled.emit(false)

func _handle_touch_movement(event: InputEventScreenTouch) -> void:
	# Movimento por toque direto na tela (sem joystick virtual)
	if event.pressed:
		var screen_size = get_viewport().get_visible_rect().size
		var relative_pos = event.position / screen_size

		# Lado esquerdo = movimento, lado direito = interação/câmera
		if relative_pos.x < 0.5:
			# Simular joystick no toque
			_joystick_center = event.position
			_joystick_current = event.position
			_joystick_active = true
			_joystick_id = event.index
		else:
			# Toque no lado direito = interação
			interact_pressed.emit()

	elif not event.pressed and event.index == _joystick_id:
		_joystick_active = false
		_joystick_id = -1
		_joystick_direction = Vector2.ZERO
		joystick_moved.emit(Vector2.ZERO)

func _handle_mouse_input(event: InputEventMouseButton) -> void:
	# Para debug no editor
	if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		interact_pressed.emit()

## Joystick Virtual
func _on_joystick_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_joystick_center = _virtual_joystick.get_global_mouse_position()
			_joystick_current = _joystick_center
			_joystick_active = true
			_joystick_id = event.index
			_update_joystick_visual()
		elif not event.pressed and event.index == _joystick_id:
			_joystick_active = false
			_joystick_id = -1
			_joystick_direction = Vector2.ZERO
			_update_joystick_visual()
			joystick_moved.emit(Vector2.ZERO)

	elif event is InputEventScreenDrag and event.index == _joystick_id:
		_joystick_current = _virtual_joystick.get_global_mouse_position()
		_update_joystick_direction()
		_update_joystick_visual()

func _update_joystick_direction() -> void:
	var delta = _joystick_current - _joystick_center
	var distance = delta.length()

	if distance < touch_deadzone:
		_joystick_direction = Vector2.ZERO
	else:
		var max_distance = joystick_radius
		distance = min(distance, max_distance)
		_joystick_direction = (delta / distance) * (distance / max_distance) * joystick_sensitivity

	joystick_moved.emit(_joystick_direction)

func _update_joystick_visual() -> void:
	if not _virtual_joystick:
		return

	var knob = _virtual_joystick.get_node_or_null("Knob")
	if knob:
		if _joystick_active:
			var offset = _joystick_direction * joystick_radius
			knob.position = offset
			knob.visible = true
		else:
			knob.position = Vector2.ZERO
			knob.visible = false

## Botões Virtuais
func _on_interact_pressed() -> void:
	interact_pressed.emit()

func _on_interact_released() -> void:
	interact_released.emit()

func _on_run_toggled(pressed: bool) -> void:
	_run_pressed = pressed
	run_toggled.emit(pressed)

func _on_inventory_pressed() -> void:
	inventory_toggled.emit()

func _on_pause_pressed() -> void:
	pause_toggled.emit()

## Getters para o Player
func get_joystick_direction() -> Vector2:
	return _joystick_direction

func is_running() -> bool:
	return _run_pressed

func is_interact_pressed() -> bool:
	return _interact_pressed

## Navegação de Menu (para UI)
func _navigate_menu(direction: int) -> void:
	# Implementado pela UI ativa
	pass

func _confirm_menu_selection() -> void:
	pass

func _back_menu() -> void:
	pass

## Configurações
func set_joystick_settings(deadzone: float, radius: float, sensitivity: float) -> void:
	touch_deadzone = deadzone
	joystick_radius = radius
	joystick_sensitivity = sensitivity

func set_virtual_controls_visible(visible: bool) -> void:
	if _virtual_joystick:
		_virtual_joystick.visible = visible
	if _interact_button:
		_interact_button.visible = visible
	if _run_button:
		_run_button.visible = visible
	if _inventory_button:
		_inventory_button.visible = visible
	if _pause_button:
		_pause_button.visible = visible