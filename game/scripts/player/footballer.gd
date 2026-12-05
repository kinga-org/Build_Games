class_name Footballer
extends CharacterBody3D
## Un joueur sur le terrain. Ne lit aucune entrée : un contrôleur (humain ou IA) l'appelle.

signal pass_requested(by: Footballer)

const TEAM_COLORS: Array[Color] = [Color("#2f6fd6"), Color("#d63a2f")]
const GRAVITY := 20.0
const CARRY_MULT := 0.9
const PICKUP_RANGE := 0.8
const PICKUP_MAX_HEIGHT := 1.0
const FREE_PASS_SPEED := 14.0
const TACKLE_RANGE := 1.5
const TACKLE_COOLDOWN := 0.7
const STUN_TIME := 0.5
const DRIBBLE_TIME := 0.4
const DRIBBLE_COOLDOWN := 1.5
const DRIBBLE_COST := 15.0
const DRIBBLE_MULT := 1.4
const SHOT_LIFT_MIN := 0.02
const SHOT_LIFT_MAX := 0.12

@export var team: int = 0
## Index du poste dans la formation de l'équipe.
@export var slot: int = 0
@export var line: Formation.Line = Formation.Line.MID
@export var stats: PlayerStats

var is_human := false
var ball: Ball
var facing := Vector3(1, 0, 0)
var stamina: Stamina
var stun_time := 0.0
var tackle_cooldown := 0.0
var is_sprinting := false

var _dribble_time := 0.0
var _dribble_cooldown := 0.0
var _visual: Node3D


func _ready() -> void:
	if stats == null:
		stats = PlayerStats.new()
	stamina = Stamina.new(stats.stamina_max())
	facing = Vector3(1, 0, 0) if team == 0 else Vector3(-1, 0, 0)
	collision_layer = 2
	collision_mask = 3
	_build_visual()


func _physics_process(delta: float) -> void:
	stun_time = maxf(stun_time - delta, 0.0)
	tackle_cooldown = maxf(tackle_cooldown - delta, 0.0)
	_dribble_time = maxf(_dribble_time - delta, 0.0)
	_dribble_cooldown = maxf(_dribble_cooldown - delta, 0.0)


func _process(_delta: float) -> void:
	if _visual != null:
		_visual.rotation.y = atan2(facing.x, facing.z)


func has_ball() -> bool:
	return ball != null and ball.carrier == self


func drive(dir: Vector3, sprint: bool, delta: float) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if stun_time > 0.0:
		flat = Vector3.ZERO
	if flat.length() > 1.0:
		flat = flat.normalized()
	var moving := flat.length() > 0.1
	is_sprinting = stamina.update(delta, sprint and moving)
	var speed := stats.sprint_speed() if is_sprinting else stats.run_speed()
	if has_ball():
		speed *= CARRY_MULT
	if _dribble_time > 0.0:
		speed *= DRIBBLE_MULT
	velocity.x = flat.x * speed
	velocity.z = flat.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	move_and_slide()
	if moving:
		facing = flat.normalized()


func try_pickup() -> void:
	if ball == null or stun_time > 0.0 or not ball.can_be_taken_by(self):
		return
	var to := ball.global_position - global_position
	if ball.global_position.y > PICKUP_MAX_HEIGHT:
		return
	if Vector2(to.x, to.z).length() < PICKUP_RANGE:
		ball.take(self, team)


func pass_to(target: Footballer) -> void:
	if not has_ball():
		return
	var from := global_position
	var dist := Vector2(target.global_position.x - from.x, target.global_position.z - from.z).length()
	var speed := PassTargeting.pass_speed(dist)
	var aim := PassTargeting.lead_position(from, target.global_position, target.velocity, speed) - from
	_kick_flat(aim, speed, stats.pass_error_deg(), 0.0)


func pass_dir(dir: Vector3) -> void:
	if has_ball():
		_kick_flat(dir, FREE_PASS_SPEED, stats.pass_error_deg(), 0.0)


func shoot(dir: Vector3, charge: float) -> void:
	if not has_ball():
		return
	var speed := stats.shot_speed(charge)
	_kick_flat(dir, speed, stats.pass_error_deg() * 0.8, lerpf(SHOT_LIFT_MIN, SHOT_LIFT_MAX, charge) * speed)


func try_tackle() -> void:
	if ball == null or has_ball() or tackle_cooldown > 0.0 or stun_time > 0.0:
		return
	var c := ball.carrier as Footballer
	if c == null or c.team == team:
		return
	if global_position.distance_to(c.global_position) > TACKLE_RANGE:
		return
	if not Duel.can_tackle_from(c.global_position, c.facing, global_position):
		return
	tackle_cooldown = TACKLE_COOLDOWN
	if Duel.tackle_succeeds(c.stats, randf()):
		ball.take(self, team)
		c.tackle_cooldown = TACKLE_COOLDOWN
	else:
		stun_time = STUN_TIME


func dribble_burst() -> void:
	if _dribble_cooldown > 0.0 or not stamina.spend(DRIBBLE_COST):
		return
	_dribble_time = DRIBBLE_TIME
	_dribble_cooldown = DRIBBLE_COOLDOWN


func request_pass() -> void:
	pass_requested.emit(self)


func set_human(value: bool) -> void:
	is_human = value
	var ring := get_node_or_null("HumanRing")
	if ring != null:
		ring.visible = value


func _kick_flat(dir: Vector3, speed: float, error_deg: float, lift: float) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.is_zero_approx():
		flat = facing
	flat = flat.normalized().rotated(Vector3.UP, deg_to_rad(randf_range(-error_deg, error_deg)))
	facing = flat
	ball.kick(flat * speed + Vector3.UP * lift, self, team)


func _build_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	capsule.material = _mat(TEAM_COLORS[team])
	body.mesh = capsule
	body.position.y = 0.9
	_visual.add_child(body)
	var nose := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.18, 0.18, 0.3)
	box.material = _mat(Color(0.95, 0.85, 0.6))
	nose.mesh = box
	nose.position = Vector3(0, 1.5, 0.35)
	_visual.add_child(nose)
	var ring := MeshInstance3D.new()
	ring.name = "HumanRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.5
	torus.outer_radius = 0.62
	torus.material = _mat(Color("#ffd400"))
	ring.mesh = torus
	ring.scale = Vector3(1, 0.05, 1)
	ring.position.y = 0.03
	ring.visible = is_human
	add_child(ring)


static func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m
