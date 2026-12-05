extends Node3D
## Terrain d'essai : le joueur humain, un coéquipier immobile et le ballon, sans IA.

const FOOTBALLER := preload("res://scenes/footballer.tscn")
const BALL := preload("res://scenes/ball.tscn")


func _ready() -> void:
	var config := MatchConfig.new()
	FieldBuilder.build(self, config)
	var ball: Ball = BALL.instantiate()
	add_child(ball)
	ball.position = Vector3(-3, FieldBounds.BALL_RADIUS, 0)
	var human := _spawn(Vector3(-6, 0.02, 0), ball)
	var mate := _spawn(Vector3(4, 0.02, -4), ball)
	var cam := MatchCamera.new()
	cam.target = human
	add_child(cam)
	var ctrl := HumanController.new()
	ctrl.camera = cam
	ctrl.teammates = [mate]
	human.add_child(ctrl)


func _spawn(pos: Vector3, ball: Ball) -> Footballer:
	var f: Footballer = FOOTBALLER.instantiate()
	f.team = 0
	f.ball = ball
	f.position = pos
	add_child(f)
	return f


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
