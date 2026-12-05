extends SceneTree
## Smoke : déplacement, sprint, prise de balle, tir, blocage après tir, tacle.

const FOOTBALLER := preload("res://scenes/footballer.tscn")
const BALL := preload("res://scenes/ball.tscn")

var _world: Node3D
var _f: Footballer
var _g: Footballer
var _ball: Ball
var _step := 0
var _frames := 0
var _start := Vector3.ZERO


func _initialize() -> void:
	var config := MatchConfig.new()
	_world = Node3D.new()
	root.add_child(_world)
	FieldBuilder.build(_world, config)
	_ball = BALL.instantiate()
	_world.add_child(_ball)
	_f = _spawn(0, Vector3(-5, 0.02, 0))
	_g = _spawn(1, Vector3(5, 0.02, 6))


func _spawn(team: int, pos: Vector3) -> Footballer:
	var f: Footballer = FOOTBALLER.instantiate()
	f.team = team
	f.stats = PlayerStats.new()
	f.ball = _ball
	f.position = pos
	_world.add_child(f)
	return f


func _fail(msg: String) -> bool:
	print("SMOKE FAIL " + msg)
	quit(1)
	return true


func _physics_process(delta: float) -> bool:
	_frames += 1
	match _step:
		0:  # stabilisation
			if _frames >= 10:
				_ball.drop_at(Vector3(5, FieldBounds.BALL_RADIUS, -5))
				_start = _f.global_position
				_next()
		1:  # course 1 s
			_f.drive(Vector3(1, 0, 0), false, delta)
			if _frames >= 60:
				var d := _f.global_position.x - _start.x
				if absf(d - 6.0) > 0.4:
					return _fail("course : %.2f m au lieu de 6,0" % d)
				_start = _f.global_position
				_next()
		2:  # sprint 1 s
			_f.drive(Vector3(1, 0, 0), true, delta)
			if _frames >= 60:
				var d := _f.global_position.x - _start.x
				if absf(d - 8.1) > 0.5:
					return _fail("sprint : %.2f m au lieu de 8,1" % d)
				_ball.drop_at(_f.global_position + Vector3(0.5, FieldBounds.BALL_RADIUS, 0))
				_next()
		3:  # prise de balle
			if _frames >= 3:
				_f.try_pickup()
				if not _f.has_ball():
					return _fail("prise de balle ratée")
				_next()
		4:  # tir chargé à fond + impossible de reprendre aussitôt
			if _frames >= 3:
				_f.shoot(Vector3(1, 0, 0), 1.0)
				_f.try_pickup()
				if _f.has_ball():
					return _fail("le tireur reprend le ballon juste après le tir")
				_next()
		5:
			var v := _ball.linear_velocity
			var h := Vector2(v.x, v.z).length()
			if absf(h - 23.0) > 1.5:
				return _fail("vitesse de tir %.2f au lieu de 23" % h)
			_ball.take(_g, 1)
			_g.facing = Vector3(-1, 0, 0)
			_f.global_position = _g.global_position + Vector3(1, 0, 0)
			_next()
		6:  # tacle par derrière : sans effet (ni ballon, ni recharge, ni étourdissement)
			if _frames >= 3:
				_f.try_tackle()
				if _ball.carrier != _g or _f.tackle_cooldown > 0.0 or _f.stun_time > 0.0:
					return _fail("tacle par derrière accepté")
				_f.global_position = _g.global_position + Vector3(-1, 0, 0)
				_next()
		7:  # tacle de face
			if _frames >= 3:
				seed(1)
				_f.try_tackle()
				var won := _ball.carrier == _f
				var stunned := _f.stun_time > 0.0
				if won == stunned:
					return _fail("tacle : gagné=%s, sonné=%s (exactement un attendu)" % [won, stunned])
				print("SMOKE PASS")
				quit(0)
				return true
	return false


func _next() -> void:
	_step += 1
	_frames = 0
