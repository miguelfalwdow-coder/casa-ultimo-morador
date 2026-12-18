extends Control

@onready var btn_resume: Button = %CenterContainer/VBox/BtnResume
@onready var btn_save: Button = %CenterContainer/VBox/BtnSave
@onready var btn_load: Button = %CenterContainer/VBox/BtnLoad
@onready var btn_settings: Button = %CenterContainer/VBox/BtnSettings
@onready var btn_main_menu: Button = %CenterContainer/VBox/BtnMainMenu
@onready var btn_quit: Button = %CenterContainer/VBox/BtnQuit

func _ready() -> void:
	_setup_signals()
	visible = false

func _setup_signals() -> void:
	btn_resume.pressed.connect(_on_resume)
	btn_save.pressed.connect(_on_save)
	btn_load.pressed.connect(_on_load)
	btn_settings.pressed.connect(_on_settings)
	btn_main_menu.pressed.connect(_on_main_menu)
	btn_quit.pressed.connect(_on_quit)

func _on_resume() -> void:
	UIManager.toggle_pause_menu()

func _on_save() -> void:
	UIManager.show_save_load(true)

func _on_load() -> void:
	UIManager.show_save_load(false)

func _on_settings() -> void:
	UIManager.show_settings()

func _on_main_menu() -> void:
	var confirm = ConfirmationDialog.new()
	confirm.title = "Confirmar"
	confirm.text = "Voltar ao menu principal? Progresso não salvo será perdido."
	confirm.confirmed.connect(_confirm_main_menu.bind())
	add_child(confirm)
	confirm.popup_centered()

func _confirm_main_menu() -> void:
	UIManager.toggle_pause_menu()
	SceneManager.go_to_main_menu()
	GameManager.reset_game()

func _on_quit() -> void:
	var confirm = ConfirmationDialog.new()
	confirm.title = "Sair do Jogo"
	confirm.text = "Tem certeza que deseja sair? Progresso não salvo será perdido."
	confirm.confirmed.connect(_confirm_quit.bind())
	add_child(confirm)
	confirm.popup_centered()

func _confirm_quit() -> void:
	GameManager.quit_game()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		UIManager.toggle_pause_menu()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		if visible:
			get_tree().paused = true
			GameManager.set_state(GameManager.GameState.PAUSED)
		else:
			get_tree().paused = false
			GameManager.set_state(GameManager.GameState.PLAYING)
