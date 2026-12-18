extends Control

@onready var sanity_bar: ProgressBar = %SanityBar
@onready var sanity_label: Label = %SanityLabel
@onready var sanity_icon: TextureRect = %SanityIcon
@onready var flashlight_battery: ProgressBar = %FlashlightBattery
@onready var flashlight_icon: TextureRect = %FlashlightIcon
@onready var interaction_prompt: Label = %InteractionPrompt
@onready var prompt_bg: Panel = %PromptBg
@onready var current_objective: Label = %CurrentObjective
@onready var objective_container: VBoxContainer = %ObjectiveContainer
@onready var inventory_hint: Label = %InventoryHint
@onready var effects_container: CanvasLayer = %EffectsContainer
@onready var vignette_effect: ColorRect = %VignetteEffect
@onready var chromatic_effect: ShaderMaterial = %ChromaticEffect

var active_effects: Dictionary = {}
var vignette_tween: Tween = null
var chromatic_tween: Tween = null
var shake_tween: Tween = null

func _ready() -> void:
	_setup_hud()
	_hide_prompt()

func _setup_hud() -> void:
	# Inicializar valores
	sanity_bar.value = 100
	sanity_bar.max_value = 100
	flashlight_battery.value = 100
	flashlight_battery.max_value = 100

	# Conectar sinais do GameManager
	GameManager.sanity_changed.connect(_on_sanity_changed)
	GameManager.game_state_changed.connect(_on_game_state_changed)

	# Esconder elementos iniciais
	interaction_prompt.visible = false
	prompt_bg.visible = false

func _on_sanity_changed(value: float) -> void:
	sanity_bar.value = value
	sanity_label.text = "%d%%" % value

	# Mudar cor baseada na sanidade
	if value > 70:
		sanity_bar.tint_progress = Color(0.2, 0.8, 0.3)
		sanity_icon.modulate = Color(0.2, 0.8, 0.3)
	elif value > 40:
		sanity_bar.tint_progress = Color(0.9, 0.7, 0.2)
		sanity_icon.modulate = Color(0.9, 0.7, 0.2)
	elif value > 15:
		sanity_bar.tint_progress = Color(0.9, 0.4, 0.2)
		sanity_icon.modulate = Color(0.9, 0.4, 0.2)
		_start_low_sanity_effects()
	else:
		sanity_bar.tint_progress = Color(0.9, 0.1, 0.1)
		sanity_icon.modulate = Color(0.9, 0.1, 0.1)
		_start_critical_sanity_effects()

	# Animar barra
	sanity_bar.create_tween().tween_property(sanity_bar, "scale", Vector2(1.1, 1.1), 0.1).tween_property(sanity_bar, "scale", Vector2(1, 1), 0.1)

func _on_game_state_changed(state) -> void:
	match state:
		GameManager.GameState.PLAYING:
			show()
		GameManager.GameState.PAUSED:
			hide()
		GameManager.GameState.DOCUMENT_READING,
		GameManager.GameState.INVENTORY_OPEN:
			set_process(false)
		_:
			set_process(true)

func update_sanity(value: float) -> void:
	_on_sanity_changed(value)

func update_flashlight_battery(value: float) -> void:
	flashlight_battery.value = value
	if value > 50:
		flashlight_battery.tint_progress = Color(0.3, 0.9, 1)
		flashlight_icon.modulate = Color(0.3, 0.9, 1)
	elif value > 20:
		flashlight_battery.tint_progress = Color(0.9, 0.8, 0.2)
		flashlight_icon.modulate = Color(0.9, 0.8, 0.2)
	else:
		flashlight_battery.tint_progress = Color(0.9, 0.3, 0.2)
		flashlight_icon.modulate = Color(0.9, 0.3, 0.2)

func set_interaction_prompt(text: String, show: bool) -> void:
	if show and text != "":
		interaction_prompt.text = "[E] %s" % text
		interaction_prompt.visible = true
		prompt_bg.visible = true

		# Animação de entrada
		prompt_bg.modulate = Color(1, 1, 1, 0)
		interaction_prompt.modulate = Color(1, 1, 1, 0)
		var tween = prompt_bg.create_tween()
		tween.tween_property(prompt_bg, "modulate:a", 0.9, 0.2)
		tween.tween_property(interaction_prompt, "modulate:a", 1.0, 0.2)
	else:
		_hide_prompt()

func _hide_prompt() -> var tween = prompt_bg.create_tween()
	tween.tween_property(prompt_bg, "modulate:a", 0.0, 0.15)
	tween.tween_property(interaction_prompt, "modulate:a", 0.0, 0.15)
	tween.finished.connect(_prompt_hidden.bind())

func _prompt_hidden() -> void:
	prompt_bg.visible = false
	interaction_prompt.visible = false

func update_objective(objective_data: Dictionary) -> void:
	if objective_data.is_empty():
		current_objective.text = ""
		objective_container.visible = false
		return

	objective_container.visible = true
	var title = objective_data.get("title", "Objetivo")
	var desc = objective_data.get("description", "")
	current_objective.text = "%s\n%s" % [title, desc]

func apply_effect(effect_name: String, intensity: float) -> void:
	intensity = clamp(intensity, 0.0, 1.0)
	active_effects[effect_name] = intensity

	match effect_name:
		"hunt_vignette":
			_apply_vignette(intensity)
		"chromatic_aberration":
			_apply_chromatic(intensity)
		"screen_shake":
			_apply_shake(intensity)
		"jumpscare_flash":
			_apply_flash(intensity)
		"lights_flicker":
			_apply_flicker(intensity)

func remove_effect(effect_name: String) -> void:
	if active_effects.has(effect_name):
		active_effects.erase(effect_name)

		# Remover efeito visual
		match effect_name:
			"hunt_vignette":
				_remove_vignette()
			"chromatic_aberration":
				_remove_chromatic()
			"screen_shake":
				_remove_shake()

func _apply_vignette(intensity: float) -> void:
	if vignette_tween:
		vignette_tween.kill()

	vignette_tween = vignette_effect.create_tween()
	vignette_effect.color = Color(0, 0, 0, 0)
	vignette_tween.tween_property(vignette_effect, "color:a", intensity * 0.6, 0.5)

func _remove_vignette() -> void:
	if vignette_tween:
		vignette_tween.kill()
	vignette_tween = vignette_effect.create_tween()
	vignette_tween.tween_property(vignette_effect, "color:a", 0.0, 1.0)

func _apply_chromatic(intensity: float) -> void:
	if chromatic_effect:
		chromatic_effect.set_shader_parameter("chromatic", intensity * 10.0)

func _remove_chromatic() -> void:
	if chromatic_effect:
		chromatic_effect.set_shader_parameter("chromatic", 0.0)

func _apply_shake(intensity: float) -> void:
	if shake_tween:
		shake_tween.kill()

	shake_tween = create_tween()
	shake_tween.set_loops(6)
	shake_tween.tween_property(self, "position:x", intensity * 8, 0.05).set_trans(Tween.TRANS_SINE)
	shake_tween.tween_property(self, "position:x", -intensity * 8, 0.05).set_trans(Tween.TRANS_SINE)
	shake_tween.tween_property(self, "position:y", intensity * 5, 0.05).set_trans(Tween.TRANS_SINE)
	shake_tween.tween_property(self, "position:y", -intensity * 5, 0.05).set_trans(Tween.TRANS_SINE)
	shake_tween.finished.connect(_shake_finished.bind())

func _shake_finished() -> void:
	position = Vector2.ZERO

func _remove_shake() -> void:
	if shake_tween:
		shake_tween.kill()
	position = Vector2.ZERO

func _apply_flash(intensity: float) -> void:
	var flash = ColorRect.new()
	flash.color = Color(1, 1, 1, intensity)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.z_index = 100
	effects_container.add_child(flash)

	var tween = flash.create_tween()
	tween.tween_property(flash, "color:a", 0.0, 0.3)
	tween.finished.connect(flash.queue_free.bind())

func _apply_flicker(intensity: float) -> void:
	# Piscar a tela rapidamente
	var flicker_count = int(5 * intensity)
	var tween = create_tween()
	for i in range(flicker_count):
		tween.tween_property(global_light, "color", Color(0.5, 0.5, 0.5, 1), 0.05)
		tween.tween_property(global_light, "color", Color(0.8, 0.75, 0.8, 1), 0.05)

func _start_low_sanity_effects() -> void:
	# Efeitos sutis de sanidade baixa
	if chromatic_effect:
		chromatic_effect.set_shader_parameter("chromatic", 2.0)

func _start_critical_sanity_effects() -> void:
	# Efeitos fortes de sanidade crítica
	if chromatic_effect:
		chromatic_effect.set_shader_parameter("chromatic", 8.0)
	apply_effect("hunt_vignette", 0.5)

	# Pulsação do ícone de sanidade
	var tween = sanity_icon.create_tween()
	tween.set_loops()
	tween.tween_property(sanity_icon, "modulate:a", 0.3, 0.5)
	tween.tween_property(sanity_icon, "modulate:a", 1.0, 0.5)

func show_notification(message: String, type: String = "info") -> void:
	# Criar notificação temporária
	var notif = Label.new()
	notif.text = message
	notif.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notif.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notif.add_theme_font_size_override("font_size", 18)

	var bg = PanelContainer.new()
	bg.add_child(notif)
	bg.set_anchors_preset(PRESET_CENTER_BOTTOM)
	bg.position = Vector2(0, -100)
	bg.add_theme_constant_override("margin_top", 10)
	bg.add_theme_constant_override("margin_bottom", 10)
	bg.add_theme_constant_override("margin_left", 20)
	bg.add_theme_constant_override("margin_right", 20)

	match type:
		"item":
			bg.add_theme_color_override("bg_color", Color(0.2, 0.1, 0.3, 0.9))
		"success":
			bg.add_theme_color_override("bg_color", Color(0.1, 0.3, 0.1, 0.9))
		"secret":
			bg.add_theme_color_override("bg_color", Color(0.3, 0.1, 0.3, 0.9))
		"important":
			bg.add_theme_color_override("bg_color", Color(0.4, 0.1, 0.1, 0.9))
		_:
			bg.add_theme_color_override("bg_color", Color(0.1, 0.1, 0.2, 0.9))

	add_child(bg)

	var tween = bg.create_tween()
	tween.tween_property(bg, "position:y", -150, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(bg.queue_free.bind()).set_delay(3.0)
