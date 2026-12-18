extends Control

@onready var background: ColorRect = %Vignette
@onready var background_image: Sprite2D = %Background
@onready var vignette: ColorRect = %Vignette
@onready var title: Label = %TitleContainer/GameTitle
@onready var new_game_btn: Button = %BtnNewGame
@onready var continue_btn: Button = %BtnContinue
@onready var settings_btn: Button = %BtnSettings
@onready var credits_btn: Button = %BtnCredits
@onready var quit_btn: Button = %BtnQuit
@onready var music_player: AudioStreamPlayer = %AtmospherePlayer

func _ready() -> void:
	_setup_signals()
	_check_continue_availability()
	_start_menu()

func _setup_signals() -> void:
	new_game_btn.pressed.connect(_on_new_game_pressed)
	continue_btn.pressed.connect(_on_continue_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	credits_btn.pressed.connect(_on_credits_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)

	if vignette.material:
		var tween = vignette.create_tween()
		tween.set_loops()
		tween.tween_method(Callable(self, "_update_vignette").bind(vignette), 0.0, 100.0, 50.0)

func _start_menu() -> void:
	AudioManager.instance.play_music("menu", 2.0)

	# Animação de entrada
	modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Animar título
	title.scale = Vector2(0.8, 0.8)
	var title_tween = title.create_tween()
	title_tween.tween_property(title, "scale", Vector2(1.0, 1.0), 1.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	# Animar botões sequencialmente
	var buttons = [
		new_game_btn,
		continue_btn,
		settings_btn,
		credits_btn,
		quit_btn
	]

	for i in range(buttons.size()):
		var btn = buttons[i]
		btn.scale = Vector2(0.8, 0.8)
		btn.modulate = Color(1, 1, 1, 0)
		var btn_tween = btn.create_tween()
		btn_tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.5).set_delay(i * 0.1 + 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		btn_tween.tween_property(btn, "modulate:a", 1.0, 0.5).set_delay(i * 0.1 + 0.5)

func _check_continue_availability() -> void:
	var has_save = false
	for i in range(1, 4):
		if SaveManager.instance.has_save_slot(i):
			has_save = true
			break
	continue_btn.disabled = not has_save
	continue_btn.modulate = Color(1, 1, 1, 1.0 if has_save else 0.4)

func _update_vignette(material: ShaderMaterial, value: float) -> void:
	if material:
		material.set_shader_parameter("time", value)

func _on_new_game_pressed() -> void:
	AudioManager.instance.play_sfx("ui_click", 0.8)
	GameManager.instance.new_game()
	hide_menu()

func _on_continue_pressed() -> void:
	AudioManager.instance.play_sfx("ui_click", 0.8)
	# Carregar o slot mais recente
	var latest_slot = SaveManager.instance.get_latest_slot()
	if latest_slot > 0:
		SaveManager.instance.load_game(latest_slot)
	hide_menu()

func _on_settings_pressed() -> void:
	AudioManager.instance.play_sfx("ui_click", 0.8)
	UIManager.instance.show_settings()
	# Não esconder o menu, settings é overlay

func _on_credits_pressed() -> void:
	AudioManager.instance.play_sfx("ui_click", 0.8)
	SceneManager.instance.change_scene("res://scenes/credits.tscn", "fade", 1.5)
	hide_menu()

func _on_quit_pressed() -> void:
	AudioManager.instance.play_sfx("ui_click", 0.8)
	get_tree().quit()

func hide_menu() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_on_hide_finished.bind())

func _on_hide_finished() -> void:
	visible = false

func show_menu() -> void:
	visible = true
	_check_continue_availability()
	_start_menu()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		# No menu principal, ESC não faz nada (ou poderia mostrar confirmação de sair)
		pass