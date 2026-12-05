class_name Formation
extends RefCounted
## Formation d'une équipe : une liste de postes (ligne + position de base). C'est une donnée :
## on peut en ajouter sans toucher à l'IA. Fractions données pour l'équipe 0 (attaque +X) ;
## l'équipe 1 inverse X et Z.

enum Line { DEF, MID, FWD }

const DEFAULT := "2-2-1"
const PRESETS := {
	"2-2-1": [
		[Line.DEF, Vector2(-0.65, -0.4)],
		[Line.DEF, Vector2(-0.65, 0.4)],
		[Line.MID, Vector2(-0.25, -0.35)],
		[Line.MID, Vector2(-0.25, 0.35)],
		[Line.FWD, Vector2(0.3, 0.0)],
	],
	"2-1-2": [
		[Line.DEF, Vector2(-0.6, -0.4)],
		[Line.DEF, Vector2(-0.6, 0.4)],
		[Line.MID, Vector2(-0.2, 0.0)],
		[Line.FWD, Vector2(0.3, -0.35)],
		[Line.FWD, Vector2(0.3, 0.35)],
	],
}

var name: String
var lines: Array[int] = []
var bases: Array[Vector2] = []


## Formation préréglée par son nom ; un nom inconnu donne la formation par défaut.
static func preset(preset_name: String) -> Formation:
	var key := preset_name if PRESETS.has(preset_name) else DEFAULT
	var f := Formation.new()
	f.name = key
	for slot: Array in PRESETS[key]:
		f.lines.append(slot[0])
		f.bases.append(slot[1])
	return f


func size() -> int:
	return lines.size()


func line_of(slot: int) -> Line:
	return lines[slot] as Line


## Côté du poste : -1 (z négatif), +1 (z positif) ou 0 (axe).
func side_of(slot: int) -> int:
	var y := bases[slot].y
	if y < -0.1:
		return -1
	if y > 0.1:
		return 1
	return 0


func count(line: Line) -> int:
	return lines.count(line)


## Premier poste de cette ligne, ou -1.
func first_slot(line: Line) -> int:
	return lines.find(line)


func base_position(slot: int, team: int, half_length: float, half_width: float) -> Vector3:
	var f := bases[slot]
	var side := 1.0 if team == 0 else -1.0
	return Vector3(f.x * half_length * side, 0.0, f.y * half_width * side)


## Position de base décalée vers le ballon, gardée à 1 m des bords.
func home_position(slot: int, team: int, ball_pos: Vector3, half_length: float, half_width: float) -> Vector3:
	var p := base_position(slot, team, half_length, half_width)
	p.x = clampf(p.x + ball_pos.x * 0.4, -half_length + 1.0, half_length - 1.0)
	p.z = clampf(p.z + ball_pos.z * 0.3, -half_width + 1.0, half_width - 1.0)
	return p


## Position à l'engagement : la position de base, ramenée dans son propre camp.
func kickoff_position(slot: int, team: int, half_length: float, half_width: float) -> Vector3:
	var p := base_position(slot, team, half_length, half_width)
	p.x = minf(p.x, -1.0) if team == 0 else maxf(p.x, 1.0)
	return p
