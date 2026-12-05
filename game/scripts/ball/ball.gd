class_name Ball
extends RigidBody3D
## Ballon arcade : collé au pied du porteur (gel cinématique), libre sinon.

signal possession_changed(carrier: Node3D)

const RADIUS := 0.11
const CARRY_DISTANCE := 0.55
const KICK_BLOCK_TIME := 0.25

## Porteur actuel (un Footballer, qui expose `facing: Vector3`), ou null.
var carrier: Node3D = null
var last_touch_team: int = -1
## Si défini (terrain à murs), le ballon porté reste à l'intérieur du terrain.
var carry_bounds: FieldBounds = null

var _blocked: Node3D = null
var _block_time := 0.0
# Téléportation / vitesse à appliquer au prochain pas physique (fiable même juste après un dégel).
var _pending_pos: Variant = null
var _pending_vel: Variant = null


func _ready() -> void:
	continuous_cd = true
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	collision_layer = 4
	collision_mask = 1


func _physics_process(delta: float) -> void:
	_block_time = maxf(_block_time - delta, 0.0)
	if carrier != null:
		var facing: Vector3 = carrier.get("facing")
		var p := carrier.global_position + facing * CARRY_DISTANCE + Vector3(0, RADIUS, 0)
		global_position = carry_bounds.clamp_inside(p) if carry_bounds != null else p


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _pending_pos != null:
		var t := state.transform
		t.origin = _pending_pos
		state.transform = t
		_pending_pos = null
	if _pending_vel != null:
		state.linear_velocity = _pending_vel
		state.angular_velocity = Vector3.ZERO
		_pending_vel = null


func take(by: Node3D, team: int) -> void:
	var changed := carrier != by
	carrier = by
	last_touch_team = team
	freeze = true
	_pending_pos = null
	_pending_vel = null
	if changed:
		possession_changed.emit(by)


func kick(velocity: Vector3, by: Node3D, team: int) -> void:
	var had_carrier := carrier != null
	carrier = null
	freeze = false
	linear_velocity = velocity
	_pending_vel = velocity
	last_touch_team = team
	_blocked = by
	_block_time = KICK_BLOCK_TIME
	if had_carrier:
		possession_changed.emit(null)


func drop_at(pos: Vector3) -> void:
	var had_carrier := carrier != null
	carrier = null
	freeze = false
	if is_inside_tree():
		global_position = pos
	_pending_pos = pos
	_pending_vel = Vector3.ZERO
	_blocked = null
	_block_time = 0.0
	if had_carrier:
		possession_changed.emit(null)


func can_be_taken_by(f: Node3D) -> bool:
	if carrier != null:
		return false
	return not (f == _blocked and _block_time > 0.0)
