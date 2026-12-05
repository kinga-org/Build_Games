extends CanvasLayer
## HUD du match : score, chrono, endurance, messages, aides de lisibilité, pause, écran de fin.

const MESSAGE_TIME := 2.0
const EDGE_MARGIN := 28.0

var _match: MatchScene
var _score: Label
var _clock: Label
var _message: Label
var _message_time := 0.0
var _stamina: ProgressBar
var _overlay: Control
var _pause_panel: Control
var _end_panel: Control
var _result: Label
var _final_score: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_bind.call_deferred()


func _bind() -> void:
	_match = get_parent() as MatchScene
	_match.score_changed.connect(func(_s: Array[int]) -> void: _update_score())
	_match.message.connect(_show_message)
	_match.match_finished.connect(_on_finished)
	_stamina.visible = _match.human != null
	_update_score()
	# Le premier engagement est annoncé avant que le HUD soit branché.
	if _match.rules.phase == MatchRules.Phase.KICKOFF:
		_show_message("MSG_KICKOFF")


func _process(delta: float) -> void:
	if _match == null or _match.rules == null:
		return
	if _match.config.end_mode == MatchConfig.EndMode.TIME:
		_clock.text = "%d · %s" % [_match.rules.half, UIFormat.clock(_match.rules.display_time())]
	else:
		_clock.text = tr("HUD_FIRST_TO") % _match.config.goals_to_win
	if _match.human != null:
		_stamina.value = _match.human.stamina.ratio() * 100.0
	if _message_time > 0.0:
		_message_time -= delta
		_message.visible = _message_time > 0.0
	_overlay.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not _end_panel.visible:
		_set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	_pause_panel.visible = paused
	if paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif _match.camera != null:
		_match.camera.capture_mouse()


func _update_score() -> void:
	_score.text = "%d - %d" % [_match.rules.score[0], _match.rules.score[1]]


func _show_message(key: String) -> void:
	_message.text = tr(key)
	_message.visible = true
	_message_time = MESSAGE_TIME


func _on_finished(winner: int) -> void:
	# La fin peut être déclenchée par le but décisif, avant que score_changed soit émis.
	_update_score()
	_result.text = tr("RESULT_DRAW") if winner < 0 else (tr("RESULT_WIN") if winner == 0 else tr("RESULT_LOSS"))
	_final_score.text = _score.text
	_end_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _draw_overlay() -> void:
	if _match == null or _match.human == null or _match.camera == null or _match.camera.camera == null:
		return
	var cam := _match.camera.camera
	var rect := _overlay.get_rect().grow(-EDGE_MARGIN)
	var center := rect.get_center()
	# Flèches vers les coéquipiers hors champ.
	for mate in _match.teammates_of(_match.human):
		var world := mate.global_position + Vector3(0, 1.0, 0)
		var behind := cam.is_position_behind(world)
		var p := cam.unproject_position(world)
		if not behind and rect.has_point(p):
			continue
		var dir := (p - center).normalized()
		if behind:
			dir = -dir
		var edge := _clamp_to_rect(center, dir, rect)
		_arrow(edge, dir, Footballer.TEAM_COLORS[0].lightened(0.3), 14.0)
	# Indicateur de direction du but adverse, en haut au centre.
	var aim := _match.camera.aim_direction()
	var to_goal := _match.attack_goal_center(_match.human.team) - _match.human.global_position
	to_goal.y = 0.0
	var angle := aim.signed_angle_to(to_goal.normalized(), Vector3.UP)
	var up := Vector2(0, -1).rotated(-angle)
	_arrow(Vector2(_overlay.size.x / 2.0, 140.0), up, Color.WHITE, 16.0)


func _arrow(at: Vector2, dir: Vector2, color: Color, size: float) -> void:
	var side := Vector2(-dir.y, dir.x)
	var tip := at + dir * size
	_overlay.draw_colored_polygon(PackedVector2Array([tip, at - dir * size * 0.6 + side * size * 0.7,
			at - dir * size * 0.6 - side * size * 0.7]), color)


func _clamp_to_rect(from: Vector2, dir: Vector2, rect: Rect2) -> Vector2:
	var tx := INF
	var ty := INF
	if absf(dir.x) > 0.001:
		tx = ((rect.end.x if dir.x > 0 else rect.position.x) - from.x) / dir.x
	if absf(dir.y) > 0.001:
		ty = ((rect.end.y if dir.y > 0 else rect.position.y) - from.y) / dir.y
	return from + dir * minf(tx, ty)


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	root.add_child(_overlay)

	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.position = Vector2(-150, 10)
	top.custom_minimum_size = Vector2(300, 0)
	root.add_child(top)
	_score = _label(40)
	top.add_child(_score)
	_clock = _label(22)
	top.add_child(_clock)

	_stamina = ProgressBar.new()
	_stamina.show_percentage = false
	_stamina.custom_minimum_size = Vector2(220, 18)
	_stamina.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_stamina.position = Vector2(24, -42)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#3ecf6b")
	_stamina.add_theme_stylebox_override("fill", fill)
	root.add_child(_stamina)

	_message = _label(64)
	_message.set_anchors_preset(Control.PRESET_CENTER)
	_message.position = Vector2(-300, -120)
	_message.custom_minimum_size = Vector2(600, 0)
	_message.visible = false
	root.add_child(_message)

	_pause_panel = _panel(root, tr("UI_PAUSE"), [
		[tr("UI_RESUME"), func() -> void: _set_paused(false)],
		[tr("UI_MENU"), func() -> void: get_node("/root/Game").go_to_menu()],
	])
	var end := _panel(root, "", [
		[tr("UI_REPLAY"), func() -> void: get_node("/root/Game").start_match(_match.config)],
		[tr("UI_MENU"), func() -> void: get_node("/root/Game").go_to_menu()],
	])
	_end_panel = end
	_result = end.get_meta("title")
	_final_score = _label(36)
	_result.add_sibling(_final_score)


func _panel(parent: Control, title: String, buttons: Array) -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.visible = false
	parent.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var t := _label(44)
	t.text = title
	box.add_child(t)
	center.set_meta("title", t)
	for b in buttons:
		var button := Button.new()
		button.text = b[0]
		button.custom_minimum_size = Vector2(320, 52)
		button.add_theme_font_size_override("font_size", 24)
		button.pressed.connect(b[1])
		box.add_child(button)
	return center


func _label(size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l
