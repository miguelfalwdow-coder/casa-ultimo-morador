extends Control

@onready var background: ColorRect = %Background
@onready var vignette: ColorRect = %Vignette
@onready var time_label: Label = %CenterContainer/VBox/Stats/TimeAlive
@onready var items_label: Label = %CenterContainer/VBox/Stats/ItemsFound
@onready var docs_label: Label = %CenterContainer/VBox/Stats/DocumentsRead
@onready var retry_btn: Button = %CenterContainer/VBox/Buttons/RetryBtn
@onready var load_btn: Button = %CenterContainer/VBox/Buttons/LoadBtn
@onready var menu_btn: Button = %CenterContainer/VBox/Buttons/MenuBtn

func _ready() -> void:
	_setup_signals()
	visible = false

func _setup_signals() -> void:
	retry_btn.pressed.connect(_on_retry_pressed)
	load_btn.pressed.connect(_on_load_pressed)
	menu_btn.pressed.connect(_on_menu_pressed)

	if vignette.material:
		var tween = vignette.create_tween()
		tween.set_loops()
		tween.tween_method(callable(self, "_update_vignette").bind(vignette), 0.0, 100.0, 50.0)

func _update_vignette(material: ShaderMaterial, value: float) -> void:
	if material:
		material.set_shader_parameter("time", value)

func show_game_over() -> void:
	visible = true
	_update_stats()

	# Animação de entrada dramática
	modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	# Efeito de "pulsar" no título
	var title = %CenterContainer/VBox/Title
	title.scale = Vector2(0.5, 0.5)
	var title_tween = title.create_tween()
	title_tween.tween_property(title, "scale", Vector2(1.1, 1.1), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	title_tween.tween_property(title, "scale", Vector2(1.0, 1.0), 0.3)

	AudioManager.stop_music(0.5)
	AudioManager.play_sfx("game_over", 1.0)

func _update_stats() -> void:
	var playtime = GameManager.get_playtime()
	var hours = int(playtime / 3600)
	var minutes = int((playtime % 3600) / 60)
	var seconds = int(playtime % 60)
	time_label.text = "Tempo de sobrevivência: %02d:%02d:%02d" % [hours, minutes, seconds]

	var items_found = InventoryManager.get_total_items_found()
	items_label.text = "Itens encontrados: %d/20" % items_found

	var docs_read = NarrativeManager.get_documents_read_count()
	docs_label.text = "Documentos lidos: %d/12" % docs_read

func _on_retry_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	GameManager.restart_game()
	hide_game_over()

func _on_load_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	UIManager.show_save_load(true)
	hide_game_over()

func _on_menu_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	GameManager.return_to_main_menu()
	hide_game_over()

func hide_game_over() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_on_hide_finished.bind())

func _on_hide_finished() -> void:
	visible = false

func _unhandled_input(event: InputEvent) -> void:
	# Não permitir fechar com ESC - escolha é obrigatória
	pass