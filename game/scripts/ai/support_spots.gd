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
## Bonus pour garder le point visé à la décision précédente (évite les allers-retours).
const STICKY_BONUS := 1.5
## Distance au porteur dans laquelle l'ancien point de soutien reste valable.
const STICKY_MIN := 4.0
const STICKY_MAX := 10.5


## Point de soutien près du porteur, avec ligne de passe libre, plutôt vers l'avant et de son côté.
## `prev` : point visé à la décision précédente (Vector3.INF si aucun), gardé s'il reste bon.
static func support(carrier: Vector3, me: Vector3, side: int, opponents: Array[Vector3],
		taken: Array[Vector3], half_length: float, half_width: float, prev: Vector3 = Vector3.INF) -> Vector3:
	var best := Vector3.ZERO
	var best_score := -INF
	var candidates: Array[Vector3] = []
	for r in SUPPORT_RADII:
		for a in SUPPORT_ANGLES_DEG:
			var rad := deg_to_rad(a)
			candidates.append(Vector3(carrier.x + cos(rad) * r, 0.0, carrier.z + sin(rad) * r))
	if prev.is_finite():
		var d := Vector2(prev.x - carrier.x, prev.z - carrier.z).length()
		if d >= STICKY_MIN and d <= STICKY_MAX:
			candidates.append(Vector3(prev.x, 0.0, prev.z))
	for spot in candidates:
		if not _inside(spot, half_length, half_width) or _near_taken(spot, taken) \
				or not PassTargeting.lane_open(carrier, spot, opponents):
			continue
		var score := (spot.x - carrier.x) * 0.15 + minf(_nearest(spot, opponents), 6.0) * 0.5 \
				- me.distance_to(spot) * 0.1
		if side != 0 and signf(spot.z - carrier.z) == float(side):
			score += 1.0
		if prev.is_finite() and spot.distance_to(prev) < 0.01:
			score += STICKY_BONUS
		if score > best_score:
			best_score = score
			best = spot
	if best_score == -INF:
		# Toutes les lignes sont coupées (porteur serré) : on garde l'ancien point s'il est encore proche.
		if candidates.size() > SUPPORT_RADII.size() * SUPPORT_ANGLES_DEG.size():
			return candidates[-1]
		return _clamp_inside(carrier + Vector3(-4.0, 0.0, side * 4.0), half_length, half_width)
	return best


## Espace libre dans le dernier tiers, loin des défenseurs adverses, de préférence avec ligne libre.
## Évite les points déjà pris par un coéquipier ; garde `prev` s'il reste bon.
static func space(carrier: Vector3, me: Vector3, opponents: Array[Vector3], taken: Array[Vector3],
		half_length: float, half_width: float, prev: Vector3 = Vector3.INF) -> Vector3:
	var candidates: Array[Vector3] = []
	for fx in SPACE_X:
		for fz in SPACE_Z:
			candidates.append(Vector3(fx * half_length, 0.0, fz * half_width))
	if prev.is_finite() and prev.x >= SPACE_X[0] * half_length - 0.001:
		candidates.append(Vector3(prev.x, 0.0, prev.z))
	var best := candidates[0]
	var best_score := -INF
	for spot in candidates:
		var score := minf(_nearest(spot, opponents), 8.0) - me.distance_to(spot) * 0.05
		if PassTargeting.lane_open(carrier, spot, opponents):
			score += 3.0
		if prev.is_finite() and spot.distance_to(prev) < 0.01:
			score += STICKY_BONUS
		if _near_taken(spot, taken):
			score -= 100.0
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
