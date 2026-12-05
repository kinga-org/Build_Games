class_name Duel
extends RefCounted
## Résolution d'un tacle : le porteur garde le ballon avec une chance liée à son dribble.

## Un tacleur dont la direction (vue du porteur) fait un cosinus sous ce seuil avec le regard
## du porteur est dans son dos (au-delà de 120°) : il ne peut pas tacler.
const BEHIND_COS := -0.5


static func tackle_succeeds(carrier: PlayerStats, roll: float) -> bool:
	return roll >= carrier.dribble_keep_chance()


## Vrai si le tacleur arrive de devant ou du côté du porteur, faux s'il est dans son dos.
static func can_tackle_from(carrier_pos: Vector3, carrier_facing: Vector3, tackler_pos: Vector3) -> bool:
	var f := Vector2(carrier_facing.x, carrier_facing.z)
	var d := Vector2(tackler_pos.x - carrier_pos.x, tackler_pos.z - carrier_pos.z)
	if f.length_squared() < 1e-6 or d.length_squared() < 1e-6:
		return true
	return f.normalized().dot(d.normalized()) >= BEHIND_COS
