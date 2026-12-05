class_name HumanController
extends Node
## Traduit clavier + souris en actions du Footballer parent.

@export var camera: MatchCamera

var teammates: Array[Footballer] = []
var opponents: Array[Footballer] = []
var enabled := true
var charge := ShotCharge.new()
var pass_target: Footballer

var _marker: MeshInstance3D

@onready var player: Footballer = get_parent()


func _ready() -> void:
	player.set_human(true)
	_marker = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.7
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = m
	_marker.mesh = torus
	_marker.scale = Vector3(1, 0.05, 1)
	_marker.visible = false
	player.add_sibling.call_deferred(_marker)


func _physics_process(delta: float) -> void:
	if not enabled or camera == null:
		player.drive(Vector3.ZERO, false, delta)
		charge.cancel()
		_marker.visible = false
		return
	var aim := camera.aim_direction()
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var right := Vector3(-aim.z, 0.0, aim.x)
	player.drive(right * input.x - aim * input.y, Input.is_action_pressed("sprint"), delta)
	player.try_pickup()

	var had := player.has_ball()
	if charge.is_charging() and not had:
		charge.cancel()
	pass_target = _pick_pass_target(aim) if had else null
	_marker.visible = pass_target != null
	if pass_target != null:
		_marker.global_position = pass_target.global_position + Vector3(0, 0.04, 0)

	if Input.is_action_just_pressed("primary"):
		if had:
			if pass_target != null:
				player.pass_to(pass_target)
			else:
				player.pass_dir(aim)
		else:
			player.try_tackle()
	if had and Input.is_action_just_pressed("shoot"):
		charge.begin()
	charge.update(delta)
	if Input.is_action_just_released("shoot"):
		var c := charge.release()
		if c >= 0.0 and player.has_ball():
			player.shoot(aim, c)
	if Input.is_action_just_pressed("dribble") and player.has_ball():
		player.dribble_burst()
	if Input.is_action_just_pressed("request_pass") and not player.has_ball():
		player.request_pass()


func _pick_pass_target(aim: Vector3) -> Footballer:
	var positions: Array[Vector3] = []
	for t in teammates:
		positions.append(t.global_position)
	var i := PassTargeting.pick_target(player.global_position, aim, positions)
	return teammates[i] if i >= 0 else null
