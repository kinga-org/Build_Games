class_name Formation
extends RefCounted
## Rôles et positions des 5 joueurs de champ. Fractions données pour l'équipe 0 (attaque +X) ;
## l'équipe 1 inverse X et Z.

enum Role { DEF_LEFT, DEF_RIGHT, MID, FWD_LEFT, FWD_RIGHT }

const BASE := {
	Role.DEF_LEFT: Vector2(-0.6, -0.4),
	Role.DEF_RIGHT: Vector2(-0.6, 0.4),
	Role.MID: Vector2(-0.2, 0.0),
	Role.FWD_LEFT: Vector2(0.3, -0.35),
	Role.FWD_RIGHT: Vector2(0.3, 0.35),
}


static func base_position(role: Role, team: int, half_length: float, half_width: float) -> Vector3:
	var f: Vector2 = BASE[role]
	var side := 1.0 if team == 0 else -1.0
	return Vector3(f.x * half_length * side, 0.0, f.y * half_width * side)


## Position de base décalée vers le ballon, gardée à 1 m des bords.
static func home_position(role: Role, team: int, ball_pos: Vector3, half_length: float, half_width: float) -> Vector3:
	var p := base_position(role, team, half_length, half_width)
	p.x = clampf(p.x + ball_pos.x * 0.4, -half_length + 1.0, half_length - 1.0)
	p.z = clampf(p.z + ball_pos.z * 0.3, -half_width + 1.0, half_width - 1.0)
	return p


## Position à l'engagement : la position de base, ramenée dans son propre camp.
static func kickoff_position(role: Role, team: int, half_length: float, half_width: float) -> Vector3:
	var p := base_position(role, team, half_length, half_width)
	p.x = minf(p.x, -1.0) if team == 0 else maxf(p.x, 1.0)
	return p
