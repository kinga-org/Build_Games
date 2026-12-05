extends SceneTree
## Smoke avec un joueur humain (entrées simulées) :
## 1. figé pendant l'engagement ; 2. dribbler contre un mur (terrain à murs) n'est pas une sortie ;
## 3. l'écran de fin affiche le score final en mode « premier à X ».

const MATCH := preload("res://scenes/match.tscn")

var _m: MatchScene
var _step := 0
var _t := 0.0
var _start := Vector3.ZERO
var _against_wall := 0.0
var _setup := false


func _initialize() -> void:
	seed(5)
	_new_match(MatchConfig.EndMode.TIME)


func _new_match(mode: MatchConfig.EndMode) -> void:
	if _m != null:
		_m.queue_free()
	var c := MatchConfig.new()
	c.field_type = MatchConfig.FieldType.WALLS
	c.end_mode = mode
	c.goals_to_win = 1
	_m = MATCH.instantiate()
	_m.config = c
	root.add_child(_m)


func _fail(msg: String) -> bool:
	Input.action_release("move_forward")
	print("SMOKE FAIL " + msg)
	quit(1)
	return true


func _physics_process(delta: float) -> bool:
	_t += delta
	match _step:
		0:  # 1. engagement : le joueur ne doit pas bouger
			if _t < 0.05:
				_start = _m.human.global_position
				Input.action_press("move_forward")
			elif _t >= 1.0:
				Input.action_release("move_forward")
				if _m.rules.phase != MatchRules.Phase.KICKOFF:
					return _fail("phase inattendue %d" % _m.rules.phase)
				var moved := _m.human.global_position.distance_to(_start)
				if moved > 0.1:
					return _fail("le joueur bouge pendant l'engagement (%.2f m)" % moved)
				_next(1)
		1:  # 2. dribble contre le mur latéral
			if _m.rules.phase != MatchRules.Phase.PLAYING and not _setup:
				_t = 0.0
				return false
			if not _setup:
				_setup = true
				_m.human.global_position = Vector3(0, 0.02, 8.5)
				_m.human.facing = Vector3(0, 0, 1)
				_m.ball.take(_m.human, 0)
				_m.camera.yaw = PI
				Input.action_press("move_forward")
				return false
			if _m.ball.carrier == _m.human:
				if _m.bounds.out_kind(_m.ball.global_position) != FieldBounds.Out.NONE:
					return _fail("ballon porté compté dehors en %s" % _m.ball.global_position)
				if _m.human.global_position.z > 9.5:
					_against_wall += delta
			if _t >= 1.5:
				Input.action_release("move_forward")
				if _against_wall < 0.3:
					return _fail("scénario non atteint (%.2f s contre le mur)" % _against_wall)
				_new_match(MatchConfig.EndMode.GOALS)
				_next(2)
		2:  # 3. but de la victoire puis écran de fin
			if _m.rules.phase == MatchRules.Phase.PLAYING and _t < 100.0:
				_m.ball.drop_at(Vector3(18.5, FieldBounds.BALL_RADIUS, 0))
				_m.ball.kick(Vector3(12, 0, 0), null, 0)
				_t = 100.0
			if _m.rules.phase == MatchRules.Phase.FINISHED:
				var shown: String = _m.get_node("HUD").get("_final_score").text
				if shown != "1 - 0":
					return _fail("écran de fin affiche '%s' au lieu de '1 - 0'" % shown)
				print("SMOKE PASS")
				quit(0)
				return true
			if _t > 110.0:
				return _fail("pas de but marqué")
	return false


func _next(step: int) -> void:
	_step = step
	_t = 0.0
