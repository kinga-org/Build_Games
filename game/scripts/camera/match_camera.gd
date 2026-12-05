class_name MatchCamera
extends Node3D
## Caméra 3e personne derrière le joueur, pilotée à la souris. Deux vues : proche et haute.

enum View { CLOSE, HIGH }

const SENSITIVITY := 0.003
const PITCH_MIN := deg_to_rad(-60.0)
const PITCH_MAX := deg_to_rad(-5.0)
const SETTINGS := {
	View.CLOSE: {"length": 4.5, "pitch": deg_to_rad(-15.0), "height": 1.6},
	View.HIGH: {"length": 11.0, "pitch": deg_to_rad(-40.0), "height": 1.0},
}

@export var target: Node3D

var view: View = View.CLOSE
var yaw := -PI / 2.0  # regarde vers +X (attaque de l'équipe 0)
var pitch: float = SETTINGS[View.CLOSE]["pitch"]
var camera: Camera3D

var _arm: SpringArm3D


func _ready() -> void:
	_arm = SpringArm3D.new()
	_arm.collision_mask = 1
	_arm.margin = 0.2
	_arm.spring_length = SETTINGS[view]["length"]
	add_child(_arm)
	camera = Camera3D.new()
	camera.fov = 70.0
	_arm.add_child(camera)
	camera.current = true
	capture_mouse()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * SENSITIVITY
		pitch = clampf(pitch - event.relative.y * SENSITIVITY, PITCH_MIN, PITCH_MAX)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED \
			and not get_tree().paused:
		capture_mouse()
	elif event.is_action_pressed("camera_toggle"):
		toggle_view()


func _process(delta: float) -> void:
	if target == null:
		return
	var s: Dictionary = SETTINGS[view]
	global_position = target.global_position + Vector3(0, s["height"], 0)
	rotation = Vector3(pitch, yaw, 0)
	_arm.spring_length = lerpf(_arm.spring_length, s["length"], minf(delta * 6.0, 1.0))


func toggle_view() -> void:
	view = View.HIGH if view == View.CLOSE else View.CLOSE
	pitch = SETTINGS[view]["pitch"]


## Direction de visée à plat (vers l'avant de la caméra).
func aim_direction() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


func capture_mouse() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
