class_name TacticsContext
extends RefCounted
## Ce qu'une équipe voit du match, en repère local : l'équipe attaque toujours +X et son but
## est en x = -half_length. Construit par MatchScene, lu par TeamTactics.

enum Phase { ATTACK, DEFEND, LOOSE }

## Vitesse au-dessus de laquelle un ballon touché en dernier par l'équipe est une passe en vol.
const PASS_IN_FLIGHT_SPEED := 3.0

var half_length: float
var half_width: float
var phase: Phase = Phase.LOOSE
var ball: Vector3
var ball_velocity := Vector3.ZERO
var carrier: Vector3
## Index du porteur dans `mates` (ATTACK seulement), sinon -1.
var carrier_index := -1
var mates: Array[Vector3] = []
var lines: Array[int] = []
var sides: Array[int] = []
## Positions de base (non décalées), en repère local.
var bases: Array[Vector3] = []
## Faux pour le joueur humain.
var ai: Array[bool] = []
var opponents: Array[Vector3] = []
## Cible de chaque coéquipier à la décision précédente (Vector3.INF si aucune), repère local.
var prev_targets: Array[Vector3] = []
## Secondes depuis la perte du ballon (DEFEND).
var since_loss := 0.0


## Passe du repère monde au repère local de l'équipe ; la même fonction fait le retour.
static func to_local(p: Vector3, team: int) -> Vector3:
	return p if team == 0 else Vector3(-p.x, p.y, -p.z)


static func phase_for(team: int, carrier_team: int, last_touch_team: int, ball_speed: float) -> Phase:
	if carrier_team == team:
		return Phase.ATTACK
	if carrier_team == 1 - team:
		return Phase.DEFEND
	if last_touch_team == team and ball_speed > PASS_IN_FLIGHT_SPEED:
		return Phase.ATTACK
	return Phase.LOOSE


## Début du chrono « depuis la perte du ballon » quand le porteur change.
## Il ne repart que si le ballon change d'équipe, pas à chaque passe.
static func loss_clock_start(prev_start: float, prev_team: int, new_team: int, now: float) -> float:
	return prev_start if new_team == prev_team else now
