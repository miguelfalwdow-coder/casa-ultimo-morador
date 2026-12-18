extends Control

@onready var background: ColorRect = %Background
@onready var vignette: ColorRect = %Vignette
@onready var star_field: TextureRect = %CenterContainer/Panel/Content/TelescopeView/StarField
@onready var crosshair: TextureRect = %CenterContainer/Panel/Content/TelescopeView/Crosshair
@onready var target_constellation: TextureRect = %CenterContainer/Panel/Content/TelescopeView/TargetConstellation
@onready var ra_value: Label = %CenterContainer/Panel/Content/Coordinates/RA/Value
@onready var dec_value: Label = %CenterContainer/Panel/Content/Coordinates/Dec/Value
@onready var left_btn: Button = %CenterContainer/Panel/Content/Controls/LeftBtn
@onready var right_btn: Button = %CenterContainer/Panel/Content/Controls/RightBtn
@onready var up_btn: Button = %CenterContainer/Panel/Content/Controls/UpBtn
@onready var down_btn: Button = %CenterContainer/Panel/Content/Controls/DownBtn
@onready var fine_btn: Button = %CenterContainer/Panel/Content/Controls/FineBtn
@onready var align_btn: Button = %CenterContainer/Panel/Content/Controls/AlignBtn
@onready var clue_display: RichTextLabel = %CenterContainer/Panel/Content/ClueDisplay
@onready var close_btn: Button = %CenterContainer/Panel/Content/Buttons/CloseBtn

var current_ra: float = 0.0  # 0-24 hours
var current_dec: float = 0.0  # -90 to +90 degrees
var target_ra: float = 5.5   # Ex: 5h 30m (Orion)
var target_dec: float = -5.5  # Ex: -5° 30'
var fine_mode: bool = false
var puzzle_solved: bool = false
var puzzle_id: String = ""
var alignment_threshold: float = 0.1  # Graus de tolerância
var starfield_offset: Vector2 = Vector2(0, 0)

func _ready() -> void:
	_setup_signals()
	visible = false

func _setup_signals() -> void:
	left_btn.pressed.connect(_on_left_pressed)
	right_btn.pressed.connect(_on_right_pressed)
	up_btn.pressed.connect(_on_up_pressed)
	down_btn.pressed.connect(_on_down_pressed)
	fine_btn.pressed.connect(_on_fine_toggled)
	align_btn.pressed.connect(_on_align_pressed)
	close_btn.pressed.connect(_on_close_pressed)

	if vignette.material:
		var tween = vignette.create_tween()
		tween.set_loops()
		tween.tween_method(callable(self, "_update_vignette").bind(vignette), 0.0, 100.0, 50.0)

func _update_vignette(material: ShaderMaterial, value: float) -> void:
	if material:
		material.set_shader_parameter("time", value)

func setup_puzzle(puzzle_id_param: String, target_ra_param: float, target_dec_param: float) -> void:
	puzzle_id = puzzle_id_param
	target_ra = target_ra_param
	target_dec = target_dec_param
	current_ra = 0.0
	current_dec = 0.0
	fine_mode = false
	puzzle_solved = false

	_update_display()
	_update_crosshair_position()
	_update_target_position()

	visible = true
	_animate_in()

	# Mostrar pista se tiver documento
	if GameManager.has_read_document("telescope_notes"):
		clue_display.text = "[center][color=#aaaaff]Coordenadas do caderno de Elias:[/color][/center]\n[center][i]RA: 05h 32m | Dec: -05° 27'[/i][/center]\n[center][color=#88ff88]Procurar a constelação de Órion[/color][/center]"
		clue_display.visible = true
	else:
		clue_display.visible = false

func _animate_in() -> void:
	modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var panel = %CenterContainer/Panel
	panel.scale = Vector2(0.95, 0.95)
	var panel_tween = panel.create_tween()
	panel_tween.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	AudioManager.play_sfx("puzzle_open", 0.6)

	# Animação de estrelas piscando
	_animate_stars()

func _animate_stars() -> void:
	if not visible:
		return
	var tween = star_field.create_tween()
	tween.set_loops()
	tween.tween_property(star_field, "modulate:r", 0.8, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(star_field, "modulate:r", 1.0, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _update_display() -> void:
	var ra_h = int(current_ra)
	var ra_m = int((current_ra - ra_h) * 60)
	var ra_s = int(((current_ra - ra_h) * 60 - ra_m) * 60)
	ra_value.text = "%02dh %02dm %02ds" % [ra_h, ra_m, ra_s]

	var dec_sign = "+" if current_dec >= 0 else "-"
	var dec_abs = abs(current_dec)
	var dec_d = int(dec_abs)
	var dec_m = int((dec_abs - dec_d) * 60)
	var dec_s = int(((dec_abs - dec_d) * 60 - dec_m) * 60)
	dec_value.text = "%s%02d° %02d' %02d\"" % [dec_sign, dec_d, dec_m, dec_s]

	# Atualizar cor se próximo do alvo
	var diff = _calculate_difference()
	if diff < alignment_threshold * 2:
		ra_value.font_color = Color(0.5, 1, 0.5, 1)
		dec_value.font_color = Color(0.5, 1, 0.5, 1)
	elif diff < alignment_threshold * 5:
		ra_value.font_color = Color(1, 0.9, 0.4, 1)
		dec_value.font_color = Color(1, 0.9, 0.4, 1)
	else:
		ra_value.font_color = Color(0.9, 0.85, 0.9, 1)
		dec_value.font_color = Color(0.9, 0.85, 0.9, 1)

func _calculate_difference() -> float:
	var ra_diff = abs(current_ra - target_ra)
	if ra_diff > 12:
		ra_diff = 24 - ra_diff
	var dec_diff = abs(current_dec - target_dec)
	return sqrt(ra_diff * ra_diff * 15 * 15 + dec_diff * dec_diff)  # Converter RA para graus (1h = 15°)

func _update_crosshair_position() -> void:
	# Converter coordenadas para posição na tela
	var viewport_size = %CenterContainer/Panel/Content/TelescopeView.get_size()
	var center = viewport_size / 2

	# Mapear RA (0-24) e Dec (-90 a 90) para posição
	# RA: 0h = esquerda, 12h = centro, 24h = direita
	# Dec: +90 = topo, 0 = centro, -90 = fundo
	var ra_normalized = current_ra / 24.0
	var dec_normalized = (current_dec + 90.0) / 180.0

	var x = center.x + (ra_normalized - 0.5) * viewport_size.x * 0.8
	var y = center.y + (0.5 - dec_normalized) * viewport_size.y * 0.8

	crosshair.position = Vector2(x, y) - crosshair.size / 2

func _update_target_position() -> void:
	var viewport_size = %CenterContainer/Panel/Content/TelescopeView.get_size()
	var center = viewport_size / 2

	var ra_normalized = target_ra / 24.0
	var dec_normalized = (target_dec + 90.0) / 180.0

	var x = center.x + (ra_normalized - 0.5) * viewport_size.x * 0.8
	var y = center.y + (0.5 - dec_normalized) * viewport_size.y * 0.8

	target_constellation.position = Vector2(x, y) - target_constellation.size / 2

func _on_left_pressed() -> void:
	AudioManager.play_sfx("telescope_move", 0.5)
	var step = fine_mode ? 0.01 : 0.1
	current_ra -= step
	if current_ra < 0:
		current_ra += 24
	_update_display()
	_update_crosshair_position()

func _on_right_pressed() -> void:
	AudioManager.play_sfx("telescope_move", 0.5)
	var step = fine_mode ? 0.01 : 0.1
	current_ra += step
	if current_ra >= 24:
		current_ra -= 24
	_update_display()
	_update_crosshair_position()

func _on_up_pressed() -> void:
	AudioManager.play_sfx("telescope_move", 0.5)
	var step = fine_mode ? 0.1 : 1.0
	current_dec += step
	if current_dec > 90:
		current_dec = 90
	_update_display()
	_update_crosshair_position()

func _on_down_pressed() -> void:
	AudioManager.play_sfx("telescope_move", 0.5)
	var step = fine_mode ? 0.1 : 1.0
	current_dec -= step
	if current_dec < -90:
		current_dec = -90
	_update_display()
	_update_crosshair_position()

func _on_fine_toggled() -> void:
	fine_mode = !fine_mode
	fine_btn.text = "FINO" if fine_mode else "GROSSO"
	fine_btn.custom_styles.normal.border_color = Color(0.6, 0.6, 0.7, 1) if fine_mode else Color(0.4, 0.4, 0.5, 0.7)
	AudioManager.play_sfx("ui_click", 0.5)

func _on_align_pressed() -> void:
	var diff = _calculate_difference()
	if diff <= alignment_threshold:
		_solve_puzzle()
	else:
		AudioManager.play_sfx("puzzle_fail", 0.7)
		# Feedback visual de erro
		var tween = align_btn.create_tween()
		tween.tween_property(align_btn, "modulate", Color(1, 0.3, 0.3, 1), 0.1)
		tween.tween_property(align_btn, "modulate", Color(1, 1, 1, 1), 0.1)
		tween.set_loops(3)

		UIManager.show_hint("Coordenadas não alinhadas. Ajuste RA e DEC.", 3.0, "puzzle")

func _solve_puzzle() -> void:
	puzzle_solved = true
	AudioManager.play_sfx("puzzle_solve", 1.0)

	# Efeito visual
	var panel = %CenterContainer/Panel
	var tween = panel.create_tween()
	tween.tween_property(panel, "modulate", Color(0.3, 1, 0.3, 1), 0.2)
	tween.tween_property(panel, "modulate", Color(1, 1, 1, 1), 0.2)
	tween.set_loops(3)

	# Mostrar constelação alinhada
	target_constellation.modulate = Color(1, 1, 1, 1)
	crosshair.modulate = Color(0.5, 1, 0.5, 1)

	clue_display.text = "[center][color=#66ff66][bb]ALINHAMENTO PERFEITO![/bb][/color][/center]\n[center]A constelação de Órion se alinha... Uma luz revela um compartimento oculto.[/center]"
	clue_display.visible = true

	if puzzle_id != "":
		PuzzleManager.solve_puzzle(puzzle_id)

	var close_tween = create_tween()
	close_tween.set_delay(4.0)
	close_tween.tween_callback(_on_close_pressed.bind())

func _on_close_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	hide_puzzle()

func hide_puzzle() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_on_hide_finished.bind())

func _on_hide_finished() -> void:
	visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			_on_close_pressed()
		elif event.keycode == KEY_LEFT:
			_on_left_pressed()
		elif event.keycode == KEY_RIGHT:
			_on_right_pressed()
		elif event.keycode == KEY_UP:
			_on_up_pressed()
		elif event.keycode == KEY_DOWN:
			_on_down_pressed()
		elif event.keycode == KEY_F:
			_on_fine_toggled()
		elif event.keycode == KEY_SPACE:
			_on_align_pressed()