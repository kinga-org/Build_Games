extends SceneTree
## Smoke : un tir dans le but est détecté et le filet retient le ballon.

var _ball: Ball
var _bounds: FieldBounds
var _prev := Vector3.ZERO
var _t := 0.0
var _goal := -1
var _started := false


func _initialize() -> void:
	var config := MatchConfig.new()
	config.field_type = MatchConfig.FieldType.LINES
	_bounds = FieldBounds.new(config)
	var world := Node3D.new()
	root.add_child(world)
	FieldBuilder.build(world, config)
	_ball = load("res://scenes/ball.tscn").instantiate()
	world.add_child(_ball)


func _physics_process(delta: float) -> bool:
	if not _started:
		_started = true
		_ball.drop_at(Vector3(15, FieldBounds.BALL_RADIUS, 0))
		_ball.kick(Vector3(15, 0, 0), null, 0)
		_prev = _ball.global_position
		return false
	var pos := _ball.global_position
	if _goal < 0:
		_goal = _bounds.goal_scored_by(_prev, pos)
	_prev = pos
	if pos.x >= 21.5:
		print("SMOKE FAIL : le ballon traverse le filet (%s)" % pos)
		quit(1)
		return true
	_t += delta
	if _t >= 2.0:
		if _goal == 0:
			print("SMOKE PASS")
			quit(0)
		else:
			print("SMOKE FAIL : but non détecté (goal=%d, pos=%s)" % [_goal, pos])
			quit(1)
		return true
	return false
