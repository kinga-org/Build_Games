class_name FieldBuilder
extends RefCounted
## Construit le terrain en formes simples : sol, lignes, cages, murs (si terrain à murs),
## lumière et environnement. Couches : terrain = 1, joueurs = 2, ballon = 3.

const DIRT := Color("#9b6a3c")
const DIRT_OUTSIDE := Color("#6e4a2a")
const LINE := Color(0.95, 0.95, 0.9)
const WALL := Color("#b9a58a")
const NET := Color(0.92, 0.92, 0.92, 0.55)
const LINE_WIDTH := 0.1
const WALL_HEIGHT := 1.5
const WALL_THICKNESS := 0.3
const NET_DEPTH := 1.0
const POST := 0.1


static func build(parent: Node3D, config: MatchConfig) -> void:
	var hl := config.field_length / 2.0
	var hw := config.field_width / 2.0
	_environment(parent)
	# Sol : grande dalle sombre + surface de jeu plus claire.
	_box(parent, Vector3(config.field_length + 30, 1.0, config.field_width + 30), Vector3(0, -0.5, 0), DIRT_OUTSIDE, true)
	_mesh_box(parent, Vector3(config.field_length + 2, 0.01, config.field_width + 2), Vector3(0, 0.002, 0), DIRT)
	_lines(parent, config, hl, hw)
	for side in [1.0, -1.0]:
		_goal(parent, config, side, hl)
	if config.field_type == MatchConfig.FieldType.WALLS:
		_walls(parent, config, hl, hw)


static func _environment(parent: Node3D) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.shadow_enabled = true
	parent.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#8fc3e8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)


static func _lines(parent: Node3D, config: MatchConfig, hl: float, hw: float) -> void:
	var y := 0.01
	for s in [1.0, -1.0]:
		_mesh_box(parent, Vector3(config.field_length, 0.01, LINE_WIDTH), Vector3(0, y, s * hw), LINE)
		_mesh_box(parent, Vector3(LINE_WIDTH, 0.01, config.field_width), Vector3(s * hl, y, 0), LINE)
	_mesh_box(parent, Vector3(LINE_WIDTH, 0.01, config.field_width), Vector3(0, y, 0), LINE)
	var circle := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.9
	torus.outer_radius = 3.0
	torus.material = _material(LINE)
	circle.mesh = torus
	circle.scale = Vector3(1, 0.02, 1)
	circle.position = Vector3(0, y, 0)
	parent.add_child(circle)


static func _goal(parent: Node3D, config: MatchConfig, side: float, hl: float) -> void:
	var gw := config.goal_width
	var gh := config.goal_height
	var white := Color.WHITE
	for s in [1.0, -1.0]:
		_box(parent, Vector3(POST, gh, POST), Vector3(side * hl, gh / 2.0, s * (gw / 2.0 + POST / 2.0)), white, false)
		_box(parent, Vector3(NET_DEPTH, gh, 0.05), Vector3(side * (hl + NET_DEPTH / 2.0), gh / 2.0, s * (gw / 2.0 + POST)), NET, false)
	_box(parent, Vector3(POST, POST, gw + 2 * POST), Vector3(side * hl, gh + POST / 2.0, 0), white, false)
	_box(parent, Vector3(0.05, gh, gw + 2 * POST), Vector3(side * (hl + NET_DEPTH), gh / 2.0, 0), NET, false)
	_box(parent, Vector3(NET_DEPTH, 0.05, gw + 2 * POST), Vector3(side * (hl + NET_DEPTH / 2.0), gh, 0), NET, false)


static func _walls(parent: Node3D, config: MatchConfig, hl: float, hw: float) -> void:
	var t := WALL_THICKNESS
	for s in [1.0, -1.0]:
		_box(parent, Vector3(config.field_length + 2 * t, WALL_HEIGHT, t), Vector3(0, WALL_HEIGHT / 2.0, s * (hw + t / 2.0)), WALL, false)
	var gap := config.goal_width / 2.0 + POST
	var seg := hw + t - gap
	for side in [1.0, -1.0]:
		for s in [1.0, -1.0]:
			_box(parent, Vector3(t, WALL_HEIGHT, seg), Vector3(side * (hl + t / 2.0), WALL_HEIGHT / 2.0, s * (gap + seg / 2.0)), WALL, false)


## Boîte statique visible avec collision sur la couche 1.
static func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, invisible_top: bool) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _material(color)
	mesh.mesh = bm
	if invisible_top:
		mesh.position.y = -0.002
	body.add_child(mesh)
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.4
	pm.friction = 0.8
	body.physics_material_override = pm
	parent.add_child(body)
	return body


static func _mesh_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _material(color)
	mesh.mesh = bm
	mesh.position = pos
	parent.add_child(mesh)


static func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
