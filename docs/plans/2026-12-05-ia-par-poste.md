# IA par poste — Plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Les 9 joueurs IA se comportent selon leur poste (défenseur, milieu, attaquant) dans une formation stockée en données (2-2-1 par défaut), et les coéquipiers se démarquent pour l'humain.

**Architecture:** La formation devient une donnée (`Formation` : liste de postes + positions de base, préréglages « 2-2-1 » et « 2-1-2 »). Toute la tactique est en logique pure dans un repère **local à l'équipe** (l'équipe attaque toujours +X, son but est en x = −half_length) : `PassTargeting.lane_open`, `Marking`, `SupportSpots`, puis `TeamTactics` qui calcule un ordre (cible + sprint) pour chaque joueur de l'équipe à partir d'un `TacticsContext`. `MatchScene` construit le contexte et met en cache les ordres de l'équipe pour la frame physique ; `AIController` (hors ballon) ne fait qu'exécuter son ordre. Les décisions avec ballon (`_decide_with_ball`) ne changent pas.

**Tech Stack:** Godot 4.7.2, GDScript typé, lanceur de tests maison (`scripts/test.sh`), smokes headless (`scripts/smoke.sh`).

**Spec:** `docs/specs/2026-12-05-ia-par-poste-design.md` (parent : `docs/specs/2026-12-05-baolim-pokotany-design.md` §7 et §9)

## Global Constraints

- Godot **4.7.2**, GDScript, typage statique partout. Aucun addon.
- Logique en classes pures (`RefCounted`) testées dans `game/tests/unit/` ; nœuds minces.
- Formation par défaut **2-2-1** pour les deux équipes ; la formation est une **donnée**, pas du code ; un préréglage **2-1-2** existe. Pas de choix de formation dans le menu.
- Ton perso = le poste **attaquant** (premier poste FWD de la formation de l'équipe 0), libre de bouger.
- Les défenseurs ne passent **jamais la ligne médiane** quand ils n'ont pas le ballon (cible x locale ≤ **−0,5**).
- Un seul joueur IA presse le porteur adverse (hors contre-pressing de l'attaquant), un deuxième couvre.
- Quand l'équipe a le ballon, les milieux cherchent un point avec **ligne de passe libre** vers le porteur (humain compris).
- Repère monde inchangé : X = longueur (±20), Z = largeur (±10), équipe 0 attaque +X. Repère local : `local = Vector3(x·s, y, z·s)` avec s = +1 (équipe 0) ou −1 (équipe 1) ; la même fonction sert dans les deux sens.
- Commentaires et textes en français. Aucun `push_warning`/`push_error` dans les chemins normaux (le lanceur compte toute erreur comme échec).
- Tests : `scripts/test.sh [filtre]` ; smokes : `scripts/smoke.sh <nom>` (depuis la racine du dépôt).

## Review Focus

1. **Porteur dans un coin ou contre le mur** : les points de démarquage restent dans le terrain (≥ 1,5 m des bords). → `test_support_spot_inside_field_from_corner` (Task 3).
2. **Passe entre coéquipiers en vol (personne ne porte)** : l'équipe garde sa forme d'attaque au lieu de basculer en « ballon libre » à chaque passe. → `TacticsContext.phase_for` + `test_phase_pass_in_flight_is_attack` (Task 4).
3. **Ton perso redescend en défense ou porte le ballon dans son camp** : les milieux se démarquent quand même autour de lui. → `test_human_carrier_gets_two_open_options` (Task 4) + smoke R1 (Task 5).
4. **Trois attaquants adverses dans notre moitié du même côté** : jamais deux défenseurs sur le même, chacun du bon côté. → `test_never_same_opponent_twice` (Task 2).
5. **Formation différente (2-1-2)** : la tactique ne dépend que des postes, pas du nombre fixe de 2-2-1. → `test_two_one_two_attack_shape` (Task 4).

---

## Structure des fichiers

| Fichier | Rôle |
|---|---|
| `game/scripts/ai/formation.gd` | **Réécrit.** Donnée de formation : postes (`Line`), positions de base, côtés, préréglages. |
| `game/scripts/ai/pass_targeting.gd` | + `lane_open`. |
| `game/scripts/ai/marking.gd` | **Nouveau.** Attribution du marquage des défenseurs. |
| `game/scripts/ai/support_spots.gd` | **Nouveau.** Points de démarquage (milieux) et d'espace (attaquant). |
| `game/scripts/ai/tactics_context.gd` | **Nouveau.** Vue d'une équipe en repère local + phase. |
| `game/scripts/ai/team_tactics.gd` | **Nouveau.** Ordres par poste pour toute l'équipe. |
| `game/scripts/ai/ai_controller.gd` | Hors ballon : exécute l'ordre de `TeamTactics`. |
| `game/scripts/match/match_config.gd` | + `team_formations`. |
| `game/scripts/match/match_scene.gd` | Formations par équipe, humain = attaquant, horloge de possession, `tactics_context`, `team_orders`. |
| `game/scripts/player/footballer.gd` | `role` → `slot: int` + `line: Formation.Line`. |
| `game/tests/unit/test_formation.gd` | Réécrit. |
| `game/tests/unit/test_pass_targeting.gd` | + tests `lane_open`. |
| `game/tests/unit/test_marking.gd`, `test_support_spots.gd`, `test_team_tactics.gd` | Nouveaux. |
| `game/tests/smoke/smoke_match_roles.gd` | Nouveau smoke (R1 options pour l'humain, R2 défenseurs dans leur camp). |

---

### Task 1: Formation en données (2-2-1 par défaut)

**Files:**
- Modify (réécriture): `game/scripts/ai/formation.gd`
- Modify: `game/scripts/player/footballer.gd:24`, `game/scripts/match/match_config.gd`, `game/scripts/match/match_scene.gd:46-57,171`, `game/scripts/ai/ai_controller.gd:57,75`
- Test: `game/tests/unit/test_formation.gd` (réécrit)

**Interfaces:**
- Produces:
  - `Formation` (`RefCounted`) : `enum Line { DEF, MID, FWD }` ; `var name: String` ; `var lines: Array[int]` ; `var bases: Array[Vector2]` (fractions de half_length / half_width, équipe 0).
  - `static func preset(preset_name: String) -> Formation` — `"2-2-1"` et `"2-1-2"` ; tout autre nom → 2-2-1, sans avertissement.
  - `func size() -> int`, `func line_of(slot: int) -> Line`, `func side_of(slot: int) -> int` (−1 si base.y < −0.1, +1 si > 0.1, sinon 0), `func count(line: Line) -> int`, `func first_slot(line: Line) -> int` (−1 si aucun).
  - `func base_position(slot, team, half_length, half_width) -> Vector3`, `func home_position(slot, team, ball_pos, half_length, half_width) -> Vector3`, `func kickoff_position(slot, team, half_length, half_width) -> Vector3` — mêmes règles qu'aujourd'hui (miroir X et Z pour l'équipe 1 ; décalage ballon ×0.4 / ×0.3 ; marge 1 m ; engagement ramené à x ≤ −1 / ≥ 1).
  - `MatchConfig.team_formations: PackedStringArray = ["2-2-1", "2-2-1"]` (exporté).
  - `Footballer.slot: int` (index dans l'équipe) et `Footballer.line: Formation.Line` remplacent `role`.
  - `MatchScene.formations: Array[Formation]` (une par équipe). Humain = `formations[0].first_slot(Line.FWD)` de l'équipe 0.
- Valeurs 2-2-1 (ordre des postes) : DEF (−0.65, −0.4), DEF (−0.65, 0.4), MID (−0.25, −0.35), MID (−0.25, 0.35), FWD (0.3, 0.0).
- Valeurs 2-1-2 : les valeurs actuelles (DEF (−0.6, ∓0.4), MID (−0.2, 0), FWD (0.3, ∓0.35)).

- [ ] **Step 1: Write the failing tests** (remplacent tout `test_formation.gd`, HL = 20, HW = 10)

```gdscript
func test_default_is_two_two_one() -> void:
	var f := Formation.preset("2-2-1")
	assert_eq(f.size(), 5)
	assert_eq(f.count(Formation.Line.DEF), 2)
	assert_eq(f.count(Formation.Line.MID), 2)
	assert_eq(f.count(Formation.Line.FWD), 1)

func test_two_one_two_counts() -> void:
	var f := Formation.preset("2-1-2")
	assert_eq(f.count(Formation.Line.DEF), 2)
	assert_eq(f.count(Formation.Line.MID), 1)
	assert_eq(f.count(Formation.Line.FWD), 2)

func test_unknown_preset_falls_back() -> void:
	assert_eq(Formation.preset("9-9-9").name, "2-2-1")

func test_first_fwd_slot() -> void:
	assert_eq(Formation.preset("2-2-1").first_slot(Formation.Line.FWD), 4)

func test_sides() -> void:
	var f := Formation.preset("2-2-1")
	assert_eq(f.side_of(0), -1)
	assert_eq(f.side_of(3), 1)
	assert_eq(f.side_of(4), 0)

func test_base_team0_and_mirror() -> void:
	var f := Formation.preset("2-2-1")
	assert_vec_near(f.base_position(2, 0, HL, HW), Vector3(-5, 0, -3.5))
	assert_vec_near(f.base_position(2, 1, HL, HW), Vector3(5, 0, 3.5))

func test_home_shifts_with_ball() -> void:
	assert_vec_near(Formation.preset("2-2-1").home_position(4, 0, Vector3(10, 0, 5), HL, HW), Vector3(10, 0, 1.5))

func test_home_clamped() -> void:
	assert_vec_near(Formation.preset("2-2-1").home_position(0, 0, Vector3(-20, 0, -10), HL, HW), Vector3(-19, 0, -7))

func test_kickoff_own_half() -> void:
	var f := Formation.preset("2-2-1")
	assert_vec_near(f.kickoff_position(4, 0, HL, HW), Vector3(-1, 0, 0))
	assert_vec_near(f.kickoff_position(4, 1, HL, HW), Vector3(1, 0, 0))
```

- [ ] **Step 2: Run** `scripts/test.sh test_formation` — Expected: FAIL (`preset` inexistant / erreurs de script comptées en échec).

- [ ] **Step 3: Implement** `Formation` comme ci-dessus ; puis remplacer `role` par `slot`/`line` dans `Footballer`, ajouter `team_formations` à `MatchConfig`, et dans `MatchScene._ready` créer les joueurs `for slot in formations[team].size()` (humain = premier FWD de l'équipe 0), `_reset_kickoff` utilise `formations[f.team].kickoff_position(f.slot, ...)`. Dans `AIController`, les deux appels `Formation.home_position(me.role, ...)` deviennent `match_scene.formations[me.team].home_position(me.slot, ...)` (comportement inchangé à ce stade).

- [ ] **Step 4: Run** `scripts/test.sh` puis les 5 smokes (`smoke_ball_walls`, `smoke_ball_goal`, `smoke_footballer`, `smoke_match_ai`, `smoke_match_human`) — Expected: tous `PASS` / `SMOKE PASS`.

- [ ] **Step 5: Commit** `feat: formations as data, 2-2-1 default, human is the striker`

---

### Task 2: Ligne de passe libre + marquage

**Files:**
- Modify: `game/scripts/ai/pass_targeting.gd`
- Create: `game/scripts/ai/marking.gd`
- Test: `game/tests/unit/test_pass_targeting.gd` (ajouts), `game/tests/unit/test_marking.gd`

**Interfaces:**
- Produces:
  - `PassTargeting.LANE_CLEARANCE := 1.2` ; `static func lane_open(from: Vector3, to: Vector3, opponents: Array[Vector3], clearance: float = LANE_CLEARANCE) -> bool` — faux si un adversaire est à moins de `clearance` du **segment** from→to (distance au segment, Y ignoré).
  - `Marking` (`RefCounted`), repère local : `const CENTRAL_BAND := 2.0` ; `static func assign(defenders: Array[Vector3], sides: Array[int], opponents: Array[Vector3]) -> Array[int]` — un index d'adversaire par défenseur, −1 si aucun. Seuls les adversaires avec x < 0 comptent. Un adversaire est « du côté » d'un défenseur si `side == 0`, ou `sign(z) == side`, ou `|z| < CENTRAL_BAND`. Glouton : adversaires du plus petit x au plus grand ; chacun va au défenseur libre compatible le plus proche. Jamais deux fois le même adversaire.
  - `static func goal_side(opponent: Vector3, own_goal: Vector3, gap: float) -> Vector3` — point à `gap` m de l'adversaire vers `own_goal` (Y = 0).

- [ ] **Step 1: Write the failing tests**

```gdscript
# test_pass_targeting.gd (ajouts)
func test_lane_blocked_by_opponent_on_segment() -> void:
	assert_true(not PassTargeting.lane_open(Vector3.ZERO, Vector3(10, 0, 0), [Vector3(5, 0, 0.5)]))

func test_lane_open_when_opponent_far_from_segment() -> void:
	assert_true(PassTargeting.lane_open(Vector3.ZERO, Vector3(10, 0, 0), [Vector3(5, 0, 3)]))

func test_lane_ignores_opponent_beyond_receiver() -> void:
	assert_true(PassTargeting.lane_open(Vector3.ZERO, Vector3(10, 0, 0), [Vector3(13, 0, 0)]))

# test_marking.gd
func test_each_defender_takes_own_side() -> void:
	var r := Marking.assign([Vector3(-12, 0, -4), Vector3(-12, 0, 4)], [-1, 1],
			[Vector3(-6, 0, 5), Vector3(-7, 0, -5)])
	assert_eq(r, [1, 0])

func test_never_same_opponent_twice() -> void:
	var r := Marking.assign([Vector3(-12, 0, -4), Vector3(-12, 0, 4)], [-1, 1],
			[Vector3(-5, 0, -5), Vector3(-8, 0, -6), Vector3(-9, 0, -3)])
	assert_true(r[0] != r[1] or r[0] == -1)
	assert_eq(r[0], 2)  # le plus avancé côté gauche
	assert_eq(r[1], -1)  # aucun adversaire de son côté ni dans l'axe

func test_central_opponent_goes_to_closest() -> void:
	var r := Marking.assign([Vector3(-12, 0, -4), Vector3(-12, 0, 3)], [-1, 1], [Vector3(-8, 0, 1)])
	assert_eq(r, [-1, 0])

func test_opponents_in_their_half_ignored() -> void:
	assert_eq(Marking.assign([Vector3(-12, 0, -4)], [-1], [Vector3(3, 0, -4)]), [-1])

func test_goal_side_is_between_opponent_and_goal() -> void:
	assert_vec_near(Marking.goal_side(Vector3(-10, 0, 0), Vector3(-20, 0, 0), 1.5), Vector3(-11.5, 0, 0))
```

- [ ] **Step 2: Run** `scripts/test.sh test_pass_targeting` et `scripts/test.sh test_marking` — Expected: FAIL (fonctions absentes).
- [ ] **Step 3: Implement** `lane_open`, `Marking.assign`, `Marking.goal_side`.
- [ ] **Step 4: Run** `scripts/test.sh` — Expected: tout PASS.
- [ ] **Step 5: Commit** `feat: pass lane check and defender marking assignment`

---

### Task 3: Points de démarquage et d'espace

**Files:**
- Create: `game/scripts/ai/support_spots.gd`
- Test: `game/tests/unit/test_support_spots.gd`

**Interfaces:**
- Consumes: `PassTargeting.lane_open` (Task 2).
- Produces (repère local, HL/HW = demi-longueur/largeur) :
  - `SupportSpots.EDGE_MARGIN := 1.5`, `SupportSpots.TAKEN_RADIUS := 4.0`.
  - `static func support(carrier: Vector3, me: Vector3, side: int, opponents: Array[Vector3], taken: Array[Vector3], half_length: float, half_width: float) -> Vector3` — candidats : rayons {6, 9} × angles {−120, −90, −60, −30, 0, 30, 60, 90, 120}° autour de +X. Rejeter : hors terrain (marge `EDGE_MARGIN`), ligne bloquée (`lane_open(carrier, spot, opponents)` faux), à moins de `TAKEN_RADIUS` d'un point de `taken`. Score = `(spot.x − carrier.x)·0.15 + min(dist_adversaire_le_plus_proche, 6)·0.5 + (1 si sign(spot.z − carrier.z) == side et side ≠ 0) − dist(me, spot)·0.1`. Aucun candidat valide → `carrier + Vector3(−4, 0, side·4)` ramené dans le terrain.
  - `static func space(carrier: Vector3, me: Vector3, opponents: Array[Vector3], half_length: float, half_width: float) -> Vector3` — grille x ∈ {0.45, 0.6, 0.75}·HL, z ∈ {−0.6, −0.3, 0, 0.3, 0.6}·HW. Score = `min(dist_adversaire_le_plus_proche, 8) + (3 si lane_open(carrier, spot)) − dist(me, spot)·0.05`.

- [ ] **Step 1: Write the failing tests** (HL = 20, HW = 10)

```gdscript
func test_support_spot_has_open_lane() -> void:
	var opp: Array[Vector3] = [Vector3(4, 0, 0), Vector3(3, 0, -4), Vector3(3, 0, 4)]
	var s := SupportSpots.support(Vector3.ZERO, Vector3(-3, 0, -3), -1, opp, [], HL, HW)
	assert_true(PassTargeting.lane_open(Vector3.ZERO, s, opp))

func test_support_prefers_own_side_and_forward_when_free() -> void:
	var s := SupportSpots.support(Vector3.ZERO, Vector3(0, 0, -5), -1, [], [], HL, HW)
	assert_true(s.z < 0.0)
	assert_true(s.x > 0.0)

func test_support_avoids_taken_spot() -> void:
	var first := SupportSpots.support(Vector3.ZERO, Vector3(0, 0, -5), -1, [], [], HL, HW)
	var second := SupportSpots.support(Vector3.ZERO, Vector3(0, 0, -5), -1, [], [first], HL, HW)
	assert_true(second.distance_to(first) >= SupportSpots.TAKEN_RADIUS)

func test_support_spot_inside_field_from_corner() -> void:
	var s := SupportSpots.support(Vector3(19, 0, 9.5), Vector3(15, 0, 5), 1, [], [], HL, HW)
	assert_true(absf(s.x) <= HL - SupportSpots.EDGE_MARGIN + 0.001)
	assert_true(absf(s.z) <= HW - SupportSpots.EDGE_MARGIN + 0.001)

func test_space_in_final_third_away_from_defenders() -> void:
	var opp: Array[Vector3] = [Vector3(12, 0, -3), Vector3(12, 0, 0), Vector3(15, 0, -6)]
	var s := SupportSpots.space(Vector3(-2, 0, 0), Vector3(6, 0, 0), opp, HL, HW)
	assert_true(s.x >= 0.45 * HL - 0.001)
	assert_true(s.z > 0.0)
```

- [ ] **Step 2: Run** `scripts/test.sh test_support_spots` — Expected: FAIL (classe absente).
- [ ] **Step 3: Implement** `SupportSpots.support` et `SupportSpots.space`.
- [ ] **Step 4: Run** `scripts/test.sh` — Expected: tout PASS.
- [ ] **Step 5: Commit** `feat: support and space spots for off-ball runs`

---

### Task 4: Contexte d'équipe et ordres par poste

**Files:**
- Create: `game/scripts/ai/tactics_context.gd`, `game/scripts/ai/team_tactics.gd`
- Test: `game/tests/unit/test_team_tactics.gd`

**Interfaces:**
- Consumes: `Formation.Line` (Task 1), `Marking` (Task 2), `SupportSpots` (Task 3), `AIDecision.cover_position`.
- Produces:
  - `TacticsContext` (`RefCounted`) : `enum Phase { ATTACK, DEFEND, LOOSE }` ; champs `half_length: float`, `half_width: float`, `phase: Phase`, `ball: Vector3`, `carrier: Vector3`, `carrier_index: int` (index du porteur dans `mates` si ATTACK, sinon −1), `mates: Array[Vector3]`, `lines: Array[int]`, `sides: Array[int]`, `bases: Array[Vector3]` (positions de base locales, non décalées), `ai: Array[bool]` (faux pour l'humain), `opponents: Array[Vector3]`, `since_loss: float`.
  - `static func to_local(p: Vector3, team: int) -> Vector3` (aussi utilisé pour revenir au monde).
  - `static func phase_for(team: int, carrier_team: int, last_touch_team: int, ball_speed: float) -> Phase` — `carrier_team == team` → ATTACK ; `carrier_team == 1 − team` → DEFEND ; personne (`carrier_team == −1`) : `last_touch_team == team` et `ball_speed > 3.0` → ATTACK (passe en vol), sinon LOOSE.
  - `TeamTactics` (`RefCounted`) : `class Order` (`var target: Vector3`, `var sprint: bool`) ; `static func orders(ctx: TacticsContext) -> Array` — un `Order` par entrée de `mates`, `null` pour l'humain et le porteur. Cibles en repère local.
  - Constantes : `DEF_MAX_X := -0.5`, `DEF_GAP_DEFEND := 6.0`, `DEF_GAP_ATTACK := 8.0`, `MARK_GAP := 1.5`, `COVER_DIST := 3.0`, `COUNTER_PRESS_TIME := 3.0`, `COUNTER_PRESS_RANGE := 8.0`. Zones (x local) : DEF [−HL, 0], MID [−0.7·HL, 0.5·HL], FWD [−0.2·HL, HL].
- Règles (`orders`) :
  - **Presseur** (DEFEND et LOOSE) : joueur IA le plus proche du ballon dont la zone contient `ball.x` ; aucun → IA le plus proche. Cible = ballon (+ vitesse ignorée), sprint. **Couvreur** (DEFEND seulement) : IA suivant le plus proche → `AIDecision.cover_position(carrier, own_goal, COVER_DIST)`, sprint.
  - `line_x = clamp(ball.x − gap, −HL + 2, DEF_MAX_X)` avec gap = `DEF_GAP_DEFEND` (DEFEND/LOOSE) ou `DEF_GAP_ATTACK` (ATTACK).
  - **DEFEND** — DEF restants : `Marking.assign` → `goal_side(opp, own_goal, MARK_GAP)` ; sinon `(line_x, base.z)`. MID restants : `(max(ball.x − 3, line_x + 2), ball.z·0.5 + side·0.3·HW)`. FWD restants : si `since_loss < COUNTER_PRESS_TIME` et distance au porteur < `COUNTER_PRESS_RANGE` → porteur, sprint ; sinon `(clamp(ball.x + 8, −0.1·HL, 0.3·HL), base.z)`.
  - **ATTACK** — DEF : `(line_x, clamp(base.z·1.2, −HW + 1.5, HW − 1.5))`. MID : `SupportSpots.support(carrier, me, side, opponents, taken, …)` dans l'ordre des index, chaque point retenu ajouté à `taken`. FWD : `SupportSpots.space(carrier, me, …)`.
  - **LOOSE** — presseur au ballon ; autres : base + (ball.x·0.4, ball.z·0.3), marge 1 m.
  - Toute cible DEF : x ≤ `DEF_MAX_X`. `sprint` = vrai pour presseur/couvreur/contre-pressing, sinon vrai si la cible est à plus de 6 m.
  - `own_goal = Vector3(−HL, 0, 0)`.

- [ ] **Step 1: Write the failing tests** — un helper `_ctx(phase, ball, mates, lines, sides, opponents, ai := [])` dans le fichier de test remplit un `TacticsContext` (HL 20, HW 10, `bases` = positions 2-2-1 de l'équipe 0, `since_loss` = 10, carrier = ball). Tests :

```gdscript
func test_phase_pass_in_flight_is_attack() -> void:
	assert_eq(TacticsContext.phase_for(0, -1, 0, 8.0), TacticsContext.Phase.ATTACK)
	assert_eq(TacticsContext.phase_for(0, -1, 0, 1.0), TacticsContext.Phase.LOOSE)
	assert_eq(TacticsContext.phase_for(1, 0, 0, 0.0), TacticsContext.Phase.DEFEND)

func test_to_local_mirrors_team1() -> void:
	assert_vec_near(TacticsContext.to_local(Vector3(3, 1, -2), 1), Vector3(-3, 1, 2))

func test_defenders_never_cross_halfway() -> void
	# DEFEND puis ATTACK, ballon en (15, 0, 0) : toutes les cibles DEF ont x <= DEF_MAX_X.

func test_single_presser() -> void
	# DEFEND, since_loss 10 : exactement un ordre a sa cible à < 0.5 m du porteur.

func test_presser_comes_from_zone() -> void
	# DEFEND, porteur en (-16, 0, 4) ; MID à 3 m, DEF à 4 m : le presseur est le DEF.

func test_defender_marks_goal_side() -> void
	# DEFEND, adversaire libre en (-8, 0, -5), porteur ailleurs : la cible du DEF gauche a x < -8 et est à <= 1.6 m de l'adversaire.

func test_counter_press_then_hold() -> void
	# DEFEND, FWD à 5 m du porteur : since_loss 1 → cible = porteur ; since_loss 5 → cible x >= -0.1 * HL.

func test_attack_mids_have_open_distinct_lanes() -> void
	# ATTACK, porteur = MID 2 en (0, 0, 0), adversaires (4,0,0), (3,0,-4), (3,0,4) : cible de l'autre MID a lane_open vers le porteur.

func test_human_carrier_gets_two_open_options() -> void
	# ATTACK, porteur = FWD humain (ai faux) en (-8, 0, 2) : les deux MID ont lane_open vers lui et sont à >= TAKEN_RADIUS l'un de l'autre ; l'ordre de l'humain est null.

func test_loose_ball_one_chaser() -> void
	# LOOSE : un seul ordre vise le ballon.

func test_two_one_two_attack_shape() -> void
	# lines [DEF, DEF, MID, FWD, FWD], ATTACK, porteur = DEF 0 : les deux FWD ont x >= 0.45 * HL - 0.001, DEF 1 x <= DEF_MAX_X.
```

Les assertions des tests commentés sont celles écrites en commentaire, avec les constantes nommées ci-dessus.

- [ ] **Step 2: Run** `scripts/test.sh test_team_tactics` — Expected: FAIL (classes absentes).
- [ ] **Step 3: Implement** `TacticsContext` et `TeamTactics.orders` selon les règles ci-dessus.
- [ ] **Step 4: Run** `scripts/test.sh` — Expected: tout PASS.
- [ ] **Step 5: Commit** `feat: role-based team tactics (pure logic)`

---

### Task 5: Branchement dans le match + smoke des rôles

**Files:**
- Create: `game/tests/smoke/smoke_match_roles.gd`
- Modify: `game/scripts/match/match_scene.gd`, `game/scripts/ai/ai_controller.gd`

**Interfaces:**
- Consumes: tout ce qui précède.
- Produces:
  - `MatchScene.match_clock: float` (avance seulement en PLAYING) ; `_possession_since: float` mis à `match_clock` à chaque `ball.possession_changed` avec un porteur non nul.
  - `MatchScene.tactics_context(team: int) -> TacticsContext` (coéquipiers dans l'ordre des `slot`, `ai[i] = players[i] != human`, `since_loss = match_clock − _possession_since` en DEFEND, phase par `phase_for` avec `ball.linear_velocity.length()`).
  - `MatchScene.team_orders(team: int) -> Array` — cache par équipe, recalculé une fois par frame physique (`Engine.get_physics_frames()`).
  - `AIController._decide` hors ballon : `var o = match_scene.team_orders(me.team)[me.slot]` ; si non nul → `_go(TacticsContext.to_local(o.target, me.team), o.sprint)`. La tentative de tacle sur le porteur adverse à portée reste. `_decide_with_ball` inchangé.

- [ ] **Step 1: Write the failing smoke** `smoke_match_roles.gd` (`seed(42)`, terrain à murs, mode TIME) :
  - **R1 — options pour l'humain** : match avec humain (`human_controlled = true`, aucune entrée). Dès la phase PLAYING (l'humain engage et garde le ballon), téléporter l'humain avec le ballon en (6, 0, 0) (comme `_place` + `ball.take`) et désactiver `set_physics_process(false)` sur les `AIController` de l'équipe 1 (ils restent à leur place d'engagement). Après 1,5 s : compter les coéquipiers IA à distance de l'humain dans [3, 12] avec `PassTargeting.lane_open(mate, human, positions_adverses)`. Échec si < 2 : `SMOKE FAIL R1 options=<n>`.
  - **R2 — défenseurs dans leur camp** : match IA contre IA, `half_duration_sec = 30`. À chaque frame en PLAYING, pour chaque équipe dont l'adversaire porte le ballon, chaque DEF qui ne porte pas : violation si `TacticsContext.to_local(pos, team).x > 0.5`. Échec si violations > 1 % des échantillons DEF : `SMOKE FAIL R2 share=<x>`. Afficher aussi le score final.
  - Fin : `SMOKE PASS`.
- [ ] **Step 2: Run** `scripts/smoke.sh smoke_match_roles` — Expected: `SMOKE FAIL R1 options=0` ou `1` (aujourd'hui les milieux restent sur leur base, ligne coupée). Si R1 passe déjà, c'est un constat sur le test : le resserrer (ruling) avant d'implémenter.
- [ ] **Step 3: Implement** `match_clock`, `_possession_since`, `tactics_context`, `team_orders` dans `MatchScene`, et la nouvelle branche hors ballon de `AIController` (supprimer l'ancien code presseur/couvreur/home et les constantes devenues inutiles).
- [ ] **Step 4: Run** `scripts/smoke.sh smoke_match_roles` — Expected: `SMOKE PASS`. Puis `scripts/test.sh` et les 5 autres smokes — Expected: tous verts, dont `smoke_match_ai` C (≤ 35 % de buts rapides).
- [ ] **Step 5: Rendu visuel** : rendre ~10 s IA contre IA avec `--write-movie` (comme pour l'étape 1) et regarder 3–4 images : défenseurs dans leur camp en défense, milieux écartés en attaque. Noter ce qui choque.
- [ ] **Step 6: Commit** `feat: AI follows role-based team tactics`
