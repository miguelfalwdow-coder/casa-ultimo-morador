extends Control

@onready var background: ColorRect = %Background
@onready var vignette: ColorRect = %Vignette
@onready var master_volume: HSlider = %CenterContainer/VBox/AudioSection/MasterVolume/Slider
@onready var music_volume: HSlider = %CenterContainer/VBox/AudioSection/MusicVolume/Slider
@onready var sfx_volume: HSlider = %CenterContainer/VBox/AudioSection/SfxVolume/Slider
@onready var ambient_volume: HSlider = %CenterContainer/VBox/AudioSection/AmbientVolume/Slider
@onready var fullscreen_check: CheckButton = %CenterContainer/VBox/VideoSection/Fullscreen/CheckButton
@onready var vsync_check: CheckButton = %CenterContainer/VBox/VideoSection/Vsync/CheckButton
@onready var sanity_effects_check: CheckButton = %CenterContainer/VBox/GameplaySection/SanityEffects/CheckButton
@onready var jumpscares_check: CheckButton = %CenterContainer/VBox/GameplaySection/JumpScares/CheckButton
@onready var autosave_check: CheckButton = %CenterContainer/VBox/GameplaySection/AutoSave/CheckButton
@onready var vibration_check: CheckButton = %CenterContainer/VBox/GameplaySection/Vibration/CheckButton
@onready var joystick_size: HSlider = %CenterContainer/VBox/ControlsSection/JoystickSize/Slider
@onready var joystick_opacity: HSlider = %CenterContainer/VBox/ControlsSection/JoystickOpacity/Slider
@onready var back_btn: Button = %CenterContainer/VBox/Buttons/BackBtn
@onready var defaults_btn: Button = %CenterContainer/VBox/Buttons/DefaultsBtn

func _ready() -> void:
	_load_settings()
	_setup_signals()
	visible = false

func _setup_signals() -> void:
	master_volume.value_changed.connect(_on_master_volume_changed)
	music_volume.value_changed.connect(_on_music_volume_changed)
	sfx_volume.value_changed.connect(_on_sfx_volume_changed)
	ambient_volume.value_changed.connect(_on_ambient_volume_changed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	vsync_check.toggled.connect(_on_vsync_toggled)
	sanity_effects_check.toggled.connect(_on_sanity_effects_toggled)
	jumpscares_check.toggled.connect(_on_jumpscares_toggled)
	autosave_check.toggled.connect(_on_autosave_toggled)
	vibration_check.toggled.connect(_on_vibration_toggled)
	joystick_size.value_changed.connect(_on_joystick_size_changed)
	joystick_opacity.value_changed.connect(_on_joystick_opacity_changed)
	back_btn.pressed.connect(_on_back_pressed)
	defaults_btn.pressed.connect(_on_defaults_pressed)

	if vignette.material:
		var tween = vignette.create_tween()
		tween.set_loops()
		tween.tween_method(callable(self, "_update_vignette").bind(vignette), 0.0, 100.0, 50.0)

func _load_settings() -> var:
	var config = ConfigFile.new()
	var err = config.load("user://settings.cfg")

	if err == OK:
		master_volume.value = config.get_value("audio", "master_volume", 0.8)
		music_volume.value = config.get_value("audio", "music_volume", 0.7)
		sfx_volume.value = config.get_value("audio", "sfx_volume", 0.8)
		ambient_volume.value = config.get_value("audio", "ambient_volume", 0.6)
		fullscreen_check.button_pressed = config.get_value("video", "fullscreen", true)
		vsync_check.button_pressed = config.get_value("video", "vsync", true)
		sanity_effects_check.button_pressed = config.get_value("gameplay", "sanity_effects", true)
		jumpscares_check.button_pressed = config.get_value("gameplay", "jumpscares", true)
		autosave_check.button_pressed = config.get_value("gameplay", "autosave", true)
		vibration_check.button_pressed = config.get_value("gameplay", "vibration", true)
		joystick_size.value = config.get_value("controls", "joystick_size", 1.0)
		joystick_opacity.value = config.get_value("controls", "joystick_opacity", 0.7)
	else:
		_reset_to_defaults()

	_apply_all_settings()

func _save_settings() -> void:
	var config = ConfigFile.new()
	config.set_value("audio", "master_volume", master_volume.value)
	config.set_value("audio", "music_volume", music_volume.value)
	config.set_value("audio", "sfx_volume", sfx_volume.value)
	config.set_value("audio", "ambient_volume", ambient_volume.value)
	config.set_value("video", "fullscreen", fullscreen_check.button_pressed)
	config.set_value("video", "vsync", vsync_check.button_pressed)
	config.set_value("gameplay", "sanity_effects", sanity_effects_check.button_pressed)
	config.set_value("gameplay", "jumpscares", jumpscares_check.button_pressed)
	config.set_value("gameplay", "autosave", autosave_check.button_pressed)
	config.set_value("gameplay", "vibration", vibration_check.button_pressed)
	config.set_value("controls", "joystick_size", joystick_size.value)
	config.set_value("controls", "joystick_opacity", joystick_opacity.value)
	config.save("user://settings.cfg")

func _apply_all_settings() -> void:
	AudioManager.set_master_volume(master_volume.value)
	AudioManager.set_bus_volume("Music", music_volume.value)
	AudioManager.set_bus_volume("SFX", sfx_volume.value)
	AudioManager.set_bus_volume("Ambient", ambient_volume.value)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_check.button_pressed else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_check.button_pressed else DisplayServer.VSYNC_DISABLED)
	GameManager.set_sanity_effects_enabled(sanity_effects_check.button_pressed)
	GameManager.set_jumpscares_enabled(jumpscares_check.button_pressed)
	GameManager.set_autosave_enabled(autosave_check.button_pressed)
	GameManager.set_vibration_enabled(vibration_check.button_pressed)
	InputManager.set_joystick_size(joystick_size.value)
	InputManager.set_joystick_opacity(joystick_opacity.value)

func _reset_to_defaults() -> void:
	master_volume.value = 0.8
	music_volume.value = 0.7
	sfx_volume.value = 0.8
	ambient_volume.value = 0.6
	fullscreen_check.button_pressed = true
	vsync_check.button_pressed = true
	sanity_effects_check.button_pressed = true
	jumpscares_check.button_pressed = true
	autosave_check.button_pressed = true
	vibration_check.button_pressed = true
	joystick_size.value = 1.0
	joystick_opacity.value = 0.7
	_apply_all_settings()

func _update_vignette(material: ShaderMaterial, value: float) -> void:
	if material:
		material.set_shader_parameter("time", value)

func _on_master_volume_changed(value: float) -> void:
	AudioManager.set_master_volume(value)
	_save_settings()

func _on_music_volume_changed(value: float) -> void:
	AudioManager.set_bus_volume("Music", value)
	_save_settings()

func _on_sfx_volume_changed(value: float) -> void:
	AudioManager.set_bus_volume("SFX", value)
	_save_settings()

func _on_ambient_volume_changed(value: float) -> void:
	AudioManager.set_bus_volume("Ambient", value)
	_save_settings()

func _on_fullscreen_toggled(pressed: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if pressed else DisplayServer.WINDOW_MODE_WINDOWED)
	_save_settings()

func _on_vsync_toggled(pressed: bool) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if pressed else DisplayServer.VSYNC_DISABLED)
	_save_settings()

func _on_sanity_effects_toggled(pressed: bool) -> void:
	GameManager.set_sanity_effects_enabled(pressed)
	_save_settings()

func _on_jumpscares_toggled(pressed: bool) -> void:
	GameManager.set_jumpscares_enabled(pressed)
	_save_settings()

func _on_autosave_toggled(pressed: bool) -> void:
	GameManager.set_autosave_enabled(pressed)
	_save_settings()

func _on_vibration_toggled(pressed: bool) -> void:
	GameManager.set_vibration_enabled(pressed)
	_save_settings()

func _on_joystick_size_changed(value: float) -> void:
	InputManager.set_joystick_size(value)
	_save_settings()

func _on_joystick_opacity_changed(value: float) -> void:
	InputManager.set_joystick_opacity(value)
	_save_settings()

func _on_back_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	_save_settings()
	UIManager.hide_settings()

func _on_defaults_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	_reset_to_defaults()
	_save_settings()

func show_settings() -> void:
	visible = true
	_load_settings()
	modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func hide_settings() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_on_hide_finished.bind())

func _on_hide_finished() -> void:
	visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_on_back_pressed()