class_name SupportSpots
extends RefCounted
## Points où se démarquer, en repère local (l'équipe attaque +X).

## Distance minimale aux bords pour un point choisi.
const EDGE_MARGIN := 1.5
## Deux coéquipiers ne visent pas des points à moins de TAKEN_RADIUS m l'un de l'autre.
const TAKEN_RADIUS := 4.0
const SUPPORT_RADII: Array[float] = [6.0, 9.0]
const SUPPORT_ANGLES_DEG: Array[float] = [-120.0, -90.0, -60.0, -30.0, 0.0, 30.0, 60.0, 90.0, 120.0]
const SPACE_X: Array[float] = [0.45, 0.6, 0.75]
const SPACE_Z: Array[float] = [-0.6, -0.3, 0.0, 0.3, 0.6]


## Point de soutien près du porteur, avec ligne de passe libre, plutôt vers l'avant et de son côté.
static func support(carrier: Vector3, me: Vector3, side: int, opponents: Array[Vector3],
		taken: Array[Vector3], half_length: float, half_width: float) -> Vector3:
	var best := Vector3.ZERO
	var best_score := -INF
	for r in SUPPORT_RADII:
		for a in SUPPORT_ANGLES_DEG:
			var rad := deg_to_rad(a)
			var spot := carrier + Vector3(cos(rad), 0.0, sin(rad)) * r
			spot.y = 0.0
			if not _inside(spot, half_length, half_width) or _near_taken(spot, taken) \
					or not PassTargeting.lane_open(carrier, spot, opponents):
				continue
			var score := (spot.x - carrier.x) * 0.15 + minf(_nearest(spot, opponents), 6.0) * 0.5 \
					- me.distance_to(spot) * 0.1
			if side != 0 and signf(spot.z - carrier.z) == float(side):
				score += 1.0
			if score > best_score:
				best_score = score
				best = spot
	if best_score == -INF:
		return _clamp_inside(carrier + Vector3(-4.0, 0.0, side * 4.0), half_length, half_width)
	return best


## Espace libre dans le dernier tiers, loin des défenseurs adverses, de préférence avec ligne libre.
static func space(carrier: Vector3, me: Vector3, opponents: Array[Vector3],
		half_length: float, half_width: float) -> Vector3:
	var best := Vector3.ZERO
	var best_score := -INF
	for fx in SPACE_X:
		for fz in SPACE_Z:
			var spot := Vector3(fx * half_length, 0.0, fz * half_width)
			var score := minf(_nearest(spot, opponents), 8.0) - me.distance_to(spot) * 0.05
			if PassTargeting.lane_open(carrier, spot, opponents):
				score += 3.0
			if score > best_score:
				best_score = score
				best = spot
	return best


static func _nearest(p: Vector3, others: Array[Vector3]) -> float:
	var d := INF
	for o in others:
		d = minf(d, Vector2(o.x - p.x, o.z - p.z).length())
	return d


static func _near_taken(p: Vector3, taken: Array[Vector3]) -> bool:
	for t in taken:
		if Vector2(t.x - p.x, t.z - p.z).length() < TAKEN_RADIUS:
			return true
	return false


static func _inside(p: Vector3, half_length: float, half_width: float) -> bool:
	return absf(p.x) <= half_length - EDGE_MARGIN and absf(p.z) <= half_width - EDGE_MARGIN


static func _clamp_inside(p: Vector3, half_length: float, half_width: float) -> Vector3:
	return Vector3(clampf(p.x, -half_length + EDGE_MARGIN, half_length - EDGE_MARGIN), 0.0,
			clampf(p.z, -half_width + EDGE_MARGIN, half_width - EDGE_MARGIN))
