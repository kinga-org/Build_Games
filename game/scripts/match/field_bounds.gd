class_name FieldBounds
extends RefCounted
## Géométrie pure du terrain : buts, sorties, remises en jeu. Terrain centré sur l'origine,
## longueur sur X, largeur sur Z. L'équipe 0 marque en +X, l'équipe 1 en -X.

enum Out { NONE, SIDELINE, END_LINE }

const BALL_RADIUS := 0.11

var half_length: float
var half_width: float
var _half_goal_width: float
var _goal_height: float


func _init(config: MatchConfig) -> void:
	half_length = config.field_length / 2.0
	half_width = config.field_width / 2.0
	_half_goal_width = config.goal_width / 2.0
	_goal_height = config.goal_height


## Renvoie l'équipe qui marque (0 ou 1) si le ballon vient de franchir entièrement une ligne
## de but entre les poteaux et sous la barre (il ne l'avait pas entièrement franchie à la frame
## précédente). Sinon -1.
func goal_scored_by(prev_pos: Vector3, pos: Vector3) -> int:
	if not _in_goal_mouth(pos):
		return -1
	if pos.x - BALL_RADIUS > half_length and prev_pos.x - BALL_RADIUS <= half_length:
		return 0
	if pos.x + BALL_RADIUS < -half_length and prev_pos.x + BALL_RADIUS >= -half_length:
		return 1
	return -1


## Sortie : ballon entièrement au-delà d'une ligne. Le ballon dans la cage n'est pas une sortie.
func out_kind(pos: Vector3) -> Out:
	if absf(pos.x) - BALL_RADIUS > half_length and not _in_goal_mouth(pos):
		return Out.END_LINE
	if absf(pos.z) - BALL_RADIUS > half_width:
		return Out.SIDELINE
	return Out.NONE


func restart_position(pos: Vector3, kind: Out) -> Vector3:
	match kind:
		Out.SIDELINE:
			return Vector3(clampf(pos.x, -half_length + 1.0, half_length - 1.0), BALL_RADIUS,
					signf(pos.z) * (half_width - 0.5))
		Out.END_LINE:
			return Vector3(signf(pos.x) * (half_length - 2.0), BALL_RADIUS,
					clampf(pos.z, -half_width + 1.0, half_width - 1.0))
	return pos


## Ramène le ballon à l'intérieur des lignes (sauf dans la bouche du but).
func clamp_inside(pos: Vector3) -> Vector3:
	var out := pos
	out.z = clampf(pos.z, -half_width + BALL_RADIUS, half_width - BALL_RADIUS)
	if not _in_goal_mouth(out):
		out.x = clampf(pos.x, -half_length + BALL_RADIUS, half_length - BALL_RADIUS)
	return out


func contains(pos: Vector3, margin: float) -> bool:
	return absf(pos.x) <= half_length + margin and absf(pos.z) <= half_width + margin


func _in_goal_mouth(pos: Vector3) -> bool:
	return absf(pos.z) < _half_goal_width and pos.y < _goal_height
