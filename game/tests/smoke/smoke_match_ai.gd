extends SceneTree
## Smoke : matchs complets IA contre IA.
## A : terrain à lignes, au temps (2 × 10 s). B : terrain à murs, premier à 1 but.

const MATCH := preload("res://scenes/match.tscn")

var _scenarios := [
	{"name": "A", "field": MatchConfig.FieldType.LINES, "mode": MatchConfig.EndMode.TIME, "limit": 60.0},
	{"name": "B", "field": MatchConfig.FieldType.WALLS, "mode": MatchConfig.EndMode.GOALS, "limit": 300.0},
]
var _index := -1
var _match: MatchScene
var _t := 0.0
var _lost := 0.0
var _touches := 0
var _saw_halftime := false
var _finished := false


func _initialize() -> void:
	seed(1234)


func _start_next() -> bool:
	if _match != null:
		_match.queue_free()
	_index += 1
	if _index >= _scenarios.size():
		print("SMOKE PASS")
		quit(0)
		return true
	var s: Dictionary = _scenarios[_index]
	var c := MatchConfig.new()
	c.field_type = s["field"]
	c.end_mode = s["mode"]
	c.half_duration_sec = 10.0
	c.goals_to_win = 1
	_match = MATCH.instantiate()
	_match.config = c
	_match.human_controlled = false
	root.add_child(_match)
	_match.rules.phase_changed.connect(_on_phase)
	_match.ball.possession_changed.connect(func(_c: Node3D) -> void: _touches += 1)
	_t = 0.0
	_lost = 0.0
	_touches = 0
	_saw_halftime = false
	_finished = false
	return false


func _on_phase(p: int) -> void:
	if p == MatchRules.Phase.HALFTIME:
		_saw_halftime = true
	elif p == MatchRules.Phase.FINISHED:
		_finished = true


func _fail(msg: String) -> bool:
	print("SMOKE FAIL %s : %s" % [_scenarios[_index]["name"], msg])
	quit(1)
	return true


func _physics_process(delta: float) -> bool:
	if _match == null:
		return _start_next()
	var s: Dictionary = _scenarios[_index]
	_t += delta
	if not _match.bounds.contains(_match.ball.global_position, 3.0):
		_lost += delta
		if _lost > 1.0:
			return _fail("ballon perdu hors du terrain en %s" % _match.ball.global_position)
	else:
		_lost = 0.0
	if _finished:
		if s["mode"] == MatchConfig.EndMode.TIME:
			if not _saw_halftime:
				return _fail("pas de mi-temps")
			if _touches < 20:
				return _fail("seulement %d changements de possession" % _touches)
		print("scénario %s fini en %.1f s, score %s, %d touches" % [s["name"], _t, _match.rules.score, _touches])
		return _start_next()
	if _t > s["limit"]:
		return _fail("pas fini après %.0f s (score %s, phase %d)" % [_t, _match.rules.score, _match.rules.phase])
	return false
