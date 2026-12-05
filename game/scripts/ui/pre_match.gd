extends Control
## Écran d'avant-match : choix du mode de fin, de la durée / du nombre de buts, du terrain.

const MINUTES: Array[int] = [3, 5, 15]
const GOALS: Array[int] = [3, 5, 7]

var _mode: OptionButton
var _duration: OptionButton
var _goals: OptionButton
var _field: OptionButton
var _duration_row: Control
var _goals_row: Control


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#5a3a20")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	var title := Label.new()
	title.text = tr("UI_TITLE")
	title.add_theme_font_size_override("font_size", 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_mode = _option([tr("UI_MODE_TIME"), tr("UI_MODE_GOALS")])
	box.add_child(_row(tr("UI_END_MODE"), _mode))
	var minute_labels: Array[String] = []
	for m in MINUTES:
		minute_labels.append(tr("UI_MINUTES") % m)
	_duration = _option(minute_labels)
	_duration_row = _row(tr("UI_DURATION"), _duration)
	box.add_child(_duration_row)
	var goal_labels: Array[String] = []
	for g in GOALS:
		goal_labels.append(str(g))
	_goals = _option(goal_labels)
	_goals_row = _row(tr("UI_GOALS_TARGET"), _goals)
	box.add_child(_goals_row)
	_field = _option([tr("UI_FIELD_WALLS"), tr("UI_FIELD_LINES")])
	box.add_child(_row(tr("UI_FIELD"), _field))

	var play := Button.new()
	play.text = tr("UI_PLAY")
	play.add_theme_font_size_override("font_size", 32)
	play.custom_minimum_size = Vector2(0, 64)
	play.pressed.connect(_on_play)
	box.add_child(play)

	_mode.item_selected.connect(func(_i: int) -> void: _refresh())
	_refresh()
	play.grab_focus()


func build_config() -> MatchConfig:
	var mode := MatchConfig.EndMode.TIME if _mode.selected == 0 else MatchConfig.EndMode.GOALS
	var field := MatchConfig.FieldType.WALLS if _field.selected == 0 else MatchConfig.FieldType.LINES
	return MatchConfig.from_choices(mode, MINUTES[_duration.selected], GOALS[_goals.selected], field)


func _on_play() -> void:
	get_node("/root/Game").start_match(build_config())


func _refresh() -> void:
	_duration_row.visible = _mode.selected == 0
	_goals_row.visible = _mode.selected == 1


func _option(labels: Array) -> OptionButton:
	var o := OptionButton.new()
	for l in labels:
		o.add_item(l)
	o.custom_minimum_size = Vector2(260, 0)
	o.add_theme_font_size_override("font_size", 22)
	return o


func _row(label_text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(300, 0)
	l.add_theme_font_size_override("font_size", 24)
	row.add_child(l)
	row.add_child(control)
	return row
