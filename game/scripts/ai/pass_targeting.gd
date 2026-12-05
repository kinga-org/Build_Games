class_name PassTargeting
extends RefCounted
## Choix de la cible d'une passe, vitesse et anticipation. Tout est calculé à plat (XZ).

## Distance minimale entre un adversaire et la trajectoire pour qu'une passe soit « libre ».
const LANE_CLEARANCE := 1.2


## Indice du meilleur receveur dans le cône de visée, ou -1.
## Score = angle (degrés) + distance × 0,5 ; le plus petit gagne.
static func pick_target(from: Vector3, aim_dir: Vector3, candidates: Array[Vector3],
		max_angle_deg: float = 40.0, max_dist: float = 30.0) -> int:
	var aim := Vector2(aim_dir.x, aim_dir.z)
	if aim.is_zero_approx():
		return -1
	aim = aim.normalized()
	var best := -1
	var best_score := INF
	for i in candidates.size():
		var to := Vector2(candidates[i].x - from.x, candidates[i].z - from.z)
		var dist := to.length()
		if dist < 0.01 or dist > max_dist:
			continue
		var angle := rad_to_deg(absf(aim.angle_to(to)))
		if angle > max_angle_deg:
			continue
		var score := angle + dist * 0.5
		if score < best_score:
			best_score = score
			best = i
	return best


static func pass_speed(dist: float) -> float:
	return clampf(8.0 + dist * 0.6, 8.0, 20.0)


## Point où envoyer le ballon pour qu'il arrive sur un receveur en mouvement.
static func lead_position(from: Vector3, target_pos: Vector3, target_vel: Vector3, ball_speed: float) -> Vector3:
	var dist := Vector2(target_pos.x - from.x, target_pos.z - from.z).length()
	return target_pos + target_vel * (dist / ball_speed)


## Vrai si aucun adversaire n'est à moins de `clearance` du segment from → to (à plat).
static func lane_open(from: Vector3, to: Vector3, opponents: Array[Vector3],
		clearance: float = LANE_CLEARANCE) -> bool:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	for o in opponents:
		var p := Vector2(o.x, o.z)
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < clearance:
			return false
	return true
