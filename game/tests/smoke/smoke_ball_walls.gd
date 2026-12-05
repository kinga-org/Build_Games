extends SceneTree
## Smoke : des tirs à plat à 40 m/s contre les murs ne doivent jamais traverser.
## Marge 1,2 m : la cage (filet à 1 m derrière la ligne) est hors des limites du terrain.

const SHOT_SPEED := 40.0
const SHOT_TIME := 1.0
const MARGIN := 1.2

var _ball: Ball
var _bounds: FieldBounds
var _dirs: Array[Vector3] = [
	Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(-1, 0, 1),
	Vector3(1, 0, -1), Vector3(-1, 0, -1), Vector3(-2, 0, 1),
]
var _shot := -1
var _t := 0.0
var _settle := 0
var _max_dist := 0.0


func _initialize() -> void:
	var config := MatchConfig.new()
	config.field_type = MatchConfig.FieldType.WALLS
	_bounds = FieldBounds.new(config)
	var world := Node3D.new()
	root.add_child(world)
	FieldBuilder.build(world, config)
	_ball = load("res://scenes/ball.tscn").instantiate()
	world.add_child(_ball)


func _physics_process(delta: float) -> bool:
	if _settle < 5:
		_settle += 1
		return false
	if _shot >= 0 and not _bounds.contains(_ball.global_position, MARGIN):
		print("SMOKE FAIL tir %d : ballon sorti en %s" % [_shot, _ball.global_position])
		quit(1)
		return true
	if _shot >= 0:
		_max_dist = maxf(_max_dist, Vector2(_ball.global_position.x, _ball.global_position.z).length())
	_t += delta
	if _shot < 0 or _t >= SHOT_TIME:
		if _shot >= 0 and _max_dist < 8.0:
			print("SMOKE FAIL tir %d : le ballon n'a pas voyagé (max %.2f m)" % [_shot, _max_dist])
			quit(1)
			return true
		_max_dist = 0.0
		_shot += 1
		_t = 0.0
		if _shot >= _dirs.size():
			print("SMOKE PASS")
			quit(0)
			return true
		_ball.drop_at(Vector3(0, FieldBounds.BALL_RADIUS, 0))
		_ball.kick(_dirs[_shot].normalized() * SHOT_SPEED, null, 0)
	return false
