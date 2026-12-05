# Prototype de match 5v5 — Plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Un match de Baolim-pokotany 5v5 jouable en formes simples (capsules), contrôle direct d'un perso au clavier + souris, IA pour les 9 autres joueurs, deux modes de fin et deux types de terrain.

**Architecture:** Projet Godot 4 dans `game/`. Toute la logique de règles, de terrain, de stats et de décision IA vit dans des classes pures (`RefCounted` / `Resource`, sans nœuds) testées par un petit lanceur de tests maison en mode headless. Les nœuds (`Ball`, `Footballer`, contrôleurs, `MatchScene`, UI) restent minces et s'appuient sur ces classes. Les comportements physiques sont vérifiés par des scripts « smoke » headless.

**Tech Stack:** Godot 4.7.2 (`/Applications/Godot.app/Contents/MacOS/Godot`), GDScript typé, physique 3D par défaut du projet, traductions CSV de Godot, git.

**Spec:** `docs/specs/2026-12-05-baolim-pokotany-design.md` (section 7 = cette étape)

## Global Constraints

- Godot **4.7.2**, GDScript uniquement, typage statique partout (`var x: float`, signatures typées).
- Projet Godot dans `game/` ; documents dans `docs/`.
- Aucun addon ni téléchargement : lanceur de tests maison.
- Formes simples seulement : aucun modèle Tripo, aucune texture importée.
- 5 contre 5, **sans gardien**. Cages 5v5 : **2,5 m × 1,0 m** (réglable). Terrain **40 m × 20 m** (réglable).
- Modes de fin : **au temps** (2 mi-temps, durée réglable, défaut **3 min**, officiel **15 min**) ou **premier à X buts** (X réglable, défaut **3**).
- Terrains : **murs** (le ballon rebondit) ou **lignes** (le ballon sort → remise en jeu automatique).
- Pas de fautes, cartons, hors-jeu. Pas de changement de côté à la mi-temps.
- Sensation **arcade** : ballon collé au pied du porteur, passes/tirs assistés, les stats modifient vraiment les résultats.
- Entrée : **clavier + souris**. Toutes les actions passent par l'InputMap, avec touches **physiques** (marche en AZERTY et QWERTY) pour pouvoir ajouter la manette plus tard.
- Tout texte affiché passe par `tr("CLE")` ; langue **fr** dans `game/i18n/strings.csv`.
- Repère : terrain centré sur l'origine, longueur sur X (−20…+20), largeur sur Z (−10…+10), Y vers le haut. L'équipe 0 (équipe du joueur) attaque vers +X ; l'équipe 1 attaque vers −X.
- Ballon : rayon **0,11 m**.
- Godot en ligne de commande : `GODOT=/Applications/Godot.app/Contents/MacOS/Godot`.

## Review Focus

1. **Tir très puissant contre un mur** (terrain à murs) : le ballon doit rebondir et rester sur le terrain, jamais traverser le mur. → smoke `smoke_ball_walls` (Task 6).
2. **Ballon qui passe par-dessus le mur** (terrain à murs, tir levé) : il doit être remis en jeu comme une sortie, et pas se perdre hors du terrain. → test `test_out_kind_independent_of_field_type` (Task 3) + vérif « ballon jamais perdu » du smoke `smoke_match_ai` (Task 8).
3. **But marqué à la dernière frame d'une mi-temps** : le but compte s'il est franchi avant le sifflet. Aucun but n'est compté après la fin. → ordre fixé dans `MatchScene._physics_process` (but vérifié **avant** `rules.tick`) + test `test_goal_ignored_when_finished` (Task 2).
4. **Charge de tir commencée puis ballon perdu** (tacle pendant qu'on charge) : la charge s'annule, et aucun tir ne part au relâchement. → test `test_cancel_resets` (Task 4) + étape du `HumanController` (Task 7).
5. **Passe sans coéquipier dans la direction visée** : la passe part tout droit dans la direction visée, et pas vers un joueur au hasard derrière. → test `test_no_candidate_in_cone_returns_minus_one` (Task 5) + étape du `HumanController` (Task 7).

---

## Structure des fichiers

```
.gitignore                          # .godot/, *.tmp
scripts/test.sh                     # import + tests unitaires
scripts/smoke.sh                    # import + un smoke headless par nom
game/project.godot                  # réglages, InputMap, autoload, traductions
game/i18n/strings.csv               # keys,fr
game/scripts/game.gd                # autoload Game : config en attente, navigation
game/scripts/match/match_config.gd  # MatchConfig (Resource)
game/scripts/match/match_rules.gd   # MatchRules : phases, score, chrono
game/scripts/match/field_bounds.gd  # FieldBounds : buts, sorties, remises en jeu
game/scripts/match/field_builder.gd # FieldBuilder : construit sol, lignes, cages, murs
game/scripts/match/match_scene.gd   # MatchScene : orchestre le match
game/scripts/player/player_stats.gd # PlayerStats (Resource) : stats → valeurs physiques
game/scripts/player/stamina.gd      # Stamina
game/scripts/player/shot_charge.gd  # ShotCharge
game/scripts/player/duel.gd         # Duel : résolution des tacles
game/scripts/player/footballer.gd   # Footballer (CharacterBody3D)
game/scripts/player/human_controller.gd
game/scripts/ai/pass_targeting.gd   # PassTargeting : choix de cible, vitesse, anticipation
game/scripts/ai/formation.gd        # Formation : rôles et positions
game/scripts/ai/ai_decision.gd      # AIDecision : choix du porteur, plus proche du ballon
game/scripts/ai/ai_controller.gd
game/scripts/ball/ball.gd           # Ball (RigidBody3D)
game/scripts/camera/match_camera.gd # MatchCamera
game/scripts/ui/ui_format.gd        # UIFormat : format du chrono
game/scripts/ui/pre_match.gd, hud.gd
game/scenes/ball.tscn, footballer.tscn, match.tscn
game/scenes/dev/playground.tscn     # terrain + perso + ballon, sans IA (Task 7)
game/scenes/ui/pre_match.tscn, hud.tscn
game/tests/test_case.gd             # base : assert_eq / assert_true / assert_near
game/tests/run_tests.gd             # lanceur (SceneTree)
game/tests/unit/test_*.gd
game/tests/smoke/smoke_*.gd
```

---

### Task 1: Projet Godot, git, lanceur de tests, InputMap, traductions

**Files:**
- Create: `.gitignore`, `scripts/test.sh`, `scripts/smoke.sh`, `game/project.godot`, `game/i18n/strings.csv`, `game/scripts/game.gd`, `game/tests/test_case.gd`, `game/tests/run_tests.gd`, `game/tests/unit/test_sanity.gd`

**Interfaces:**
- Produces: `TestCase` (`extends RefCounted`, `class_name TestCase`) avec `assert_eq(actual, expected, msg := "")`, `assert_true(cond: bool, msg := "")`, `assert_near(actual: float, expected: float, eps := 0.001, msg := "")`, `assert_vec_near(actual: Vector3, expected: Vector3, eps := 0.001, msg := "")`, `var failures: Array[String]`.
- Produces: `scripts/test.sh [filtre]` (code de sortie 0 = tout passe), `scripts/smoke.sh <nom>` (lance `res://tests/smoke/<nom>.gd`).
- Produces: autoload `Game` (`game/scripts/game.gd`) avec `var pending_config: MatchConfig`, `func start_match(config: MatchConfig) -> void` (stocke + change vers `res://scenes/match.tscn`), `func go_to_menu() -> void` (change vers `res://scenes/ui/pre_match.tscn`). `MatchConfig` arrive à la Task 2 : jusque-là, typer `pending_config` en `Resource`, puis resserrer à la Task 2.
- Produces: actions InputMap (touches **physiques**) : `move_forward` W, `move_back` S, `move_left` A, `move_right` D, `sprint` Shift, `primary` clic gauche (passe avec ballon / tacle sans ballon), `shoot` clic droit, `dribble` Espace, `request_pass` E, `camera_toggle` C, `pause` Échap.

- [ ] **Step 1: `git init` à la racine `/Users/ramasama/Personal/Dev/Build_Games`, `.gitignore` avec `.godot/` et `*.tmp`.**

- [ ] **Step 2: Créer `game/project.godot`** : nom « Baolim-pokotany (prototype) », fenêtre 1280×720, stretch `canvas_items`, physique 60 ticks/s, autoload `Game`, InputMap ci-dessus, traductions `res://i18n/strings.fr.translation`, locale `fr`. Scène principale : laisser vide jusqu'à la Task 9.

- [ ] **Step 3: Créer `game/i18n/strings.csv`** (en-tête `keys,fr`) avec les clés utilisées en Task 9 :
`UI_TITLE` « Baolim-pokotany », `UI_PLAY` « Jouer », `UI_END_MODE` « Fin du match », `UI_MODE_TIME` « Au temps », `UI_MODE_GOALS` « Premier à X buts », `UI_DURATION` « Durée d'une mi-temps », `UI_MINUTES` « %d min », `UI_GOALS_TARGET` « Buts pour gagner », `UI_FIELD` « Terrain », `UI_FIELD_WALLS` « Avec murs », `UI_FIELD_LINES` « Avec lignes », `HUD_FIRST_TO` « Premier à %d », `MSG_KICKOFF` « Engagement ! », `MSG_GOAL` « BUT ! », `MSG_HALFTIME` « Mi-temps », `MSG_FULLTIME` « Fin du match », `RESULT_WIN` « Victoire ! », `RESULT_LOSS` « Défaite », `RESULT_DRAW` « Match nul », `UI_REPLAY` « Rejouer », `UI_MENU` « Menu », `UI_RESUME` « Reprendre », `UI_PAUSE` « Pause ».

- [ ] **Step 4: Écrire `test_case.gd` et `run_tests.gd`.** Le lanceur `extends SceneTree` : dans `_initialize()`, il liste `res://tests/unit/test_*.gd` et garde ceux qui contiennent le filtre (premier argument de `OS.get_cmdline_user_args()`, optionnel). Il instancie chaque fichier et appelle chaque méthode `test_*`. Il affiche `PASS <fichier>::<méthode>` ou `FAIL ... : <message>`, puis le résumé `N passed, M failed`, et termine avec `quit(1 if M > 0 else 0)`.

- [ ] **Step 5: Écrire `scripts/test.sh`** (exécutable) :
```sh
#!/bin/sh
set -e
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
cd "$(dirname "$0")/../game"
"$GODOT" --headless --import >/dev/null 2>&1 || true
"$GODOT" --headless -s res://tests/run_tests.gd -- "$@"
```
`scripts/smoke.sh` : identique, mais la dernière ligne lance `"$GODOT" --headless --fixed-fps 60 -s "res://tests/smoke/$1.gd"`.

- [ ] **Step 6: Écrire le test qui échoue `game/tests/unit/test_sanity.gd`**
```gdscript
extends TestCase
func test_runner_reports_failure():
	assert_eq(1 + 1, 3, "doit échouer volontairement")
func test_translation_loaded():
	TranslationServer.set_locale("fr")
	assert_eq(TranslationServer.translate(&"UI_PLAY"), "Jouer")
```

- [ ] **Step 7: Lancer `scripts/test.sh`.** Attendu : `test_runner_reports_failure` en FAIL, `test_translation_loaded` en PASS, code de sortie 1.

- [ ] **Step 8: Supprimer `test_runner_reports_failure`, relancer `scripts/test.sh`.** Attendu : `1 passed, 0 failed`, code de sortie 0.

- [ ] **Step 9: Commit** — `git add -A && git commit -m "chore: projet Godot, lanceur de tests, InputMap, traductions fr"`

---

### Task 2: MatchConfig + MatchRules

**Files:**
- Create: `game/scripts/match/match_config.gd`, `game/scripts/match/match_rules.gd`
- Modify: `game/scripts/game.gd` (typer `pending_config: MatchConfig`)
- Test: `game/tests/unit/test_match_rules.gd`

**Interfaces:**
- Produces: `class_name MatchConfig extends Resource`
  - `enum EndMode { TIME, GOALS }`, `enum FieldType { WALLS, LINES }`
  - `@export` : `end_mode := EndMode.TIME`, `half_duration_sec := 180.0`, `goals_to_win := 3`, `field_type := FieldType.WALLS`, `field_length := 40.0`, `field_width := 20.0`, `goal_width := 2.5`, `goal_height := 1.0`, `players_per_team := 5`
  - `static func from_choices(end_mode: EndMode, minutes: int, goals: int, field_type: FieldType) -> MatchConfig`
- Produces: `class_name MatchRules extends RefCounted`
  - `enum Phase { KICKOFF, PLAYING, HALFTIME, FINISHED }`
  - `signal phase_changed(phase: Phase)`, `signal goal_scored(team: int)`
  - `var phase: Phase`, `var half: int`, `var score: Array[int]`, `var kickoff_team: int`, `var time_left: float`, `var elapsed: float`
  - `func _init(config: MatchConfig, first_kickoff_team: int = 0)`
  - `func start_play() -> void` (KICKOFF → PLAYING ; sinon rien)
  - `func tick(delta: float) -> void` (seulement en PLAYING)
  - `func start_second_half() -> void` (HALFTIME → KICKOFF)
  - `func register_goal(team: int) -> void` (seulement en PLAYING)
  - `func winner() -> int` (−1 si nul ou pas fini)
  - `func display_time() -> float` (`time_left` en TIME, `elapsed` en GOALS)

- [ ] **Step 1: Écrire les tests qui échouent** (`extends TestCase`, helper local `_rules(mode, goals := 3) -> MatchRules` avec `half_duration_sec = 180.0`) :
```gdscript
func test_time_mode_starts_in_kickoff():
	var r := _rules(MatchConfig.EndMode.TIME)
	assert_eq(r.phase, MatchRules.Phase.KICKOFF); assert_eq(r.half, 1)
	assert_near(r.time_left, 180.0); assert_eq(r.score[0], 0); assert_eq(r.score[1], 0)
	assert_eq(r.kickoff_team, 0)
func test_tick_ignored_outside_playing():
	var r := _rules(MatchConfig.EndMode.TIME); r.tick(10.0)
	assert_near(r.time_left, 180.0)
func test_first_half_ends_at_zero():
	var r := _rules(MatchConfig.EndMode.TIME); r.start_play()
	r.tick(179.9); assert_eq(r.phase, MatchRules.Phase.PLAYING)
	r.tick(0.2); assert_eq(r.phase, MatchRules.Phase.HALFTIME)
	assert_near(r.time_left, 0.0); assert_eq(r.kickoff_team, 1)
func test_second_half_then_finished():
	# after HALFTIME: start_second_half → KICKOFF, half 2, time_left 180 ; start_play ; tick(180.1) → FINISHED
func test_goal_scores_and_gives_kickoff_to_conceding_team():
	# start_play ; register_goal(0) → score [1,0], phase KICKOFF, kickoff_team 1
func test_goal_ignored_when_not_playing():
	# en KICKOFF : register_goal(0) → score [0,0]
func test_goal_ignored_when_finished():
	# match fini (TIME) : register_goal(1) → score inchangé, phase FINISHED
func test_goals_mode_finishes_at_target():
	# GOALS, goals=3 : trois fois (start_play ; register_goal(1)) → FINISHED, winner() == 1
func test_goals_mode_has_no_clock_end():
	# GOALS : start_play ; tick(10000.0) → PLAYING, display_time() ≈ 10000.0
func test_draw_in_time_mode():
	# 1-1 puis fin des deux mi-temps → FINISHED, winner() == -1
func test_winner_is_minus_one_before_finish():
	# start_play ; register_goal(0) → winner() == -1
func test_from_choices_converts_minutes():
	var c := MatchConfig.from_choices(MatchConfig.EndMode.TIME, 15, 5, MatchConfig.FieldType.LINES)
	assert_near(c.half_duration_sec, 900.0); assert_eq(c.goals_to_win, 5)
	assert_eq(c.field_type, MatchConfig.FieldType.LINES)
```
- [ ] **Step 2: `scripts/test.sh test_match_rules`** → FAIL (classes absentes).
- [ ] **Step 3: Implémenter `MatchConfig` et `MatchRules`.** `phase_changed` est émis à chaque changement de phase. À la mi-temps, `kickoff_team` = l'équipe qui n'a **pas** engagé la première mi-temps. En mode GOALS, une seule « mi-temps » sans fin de temps.
- [ ] **Step 4: `scripts/test.sh`** → tout PASS.
- [ ] **Step 5: Commit** — `feat: règles de match (temps / premier à X buts)`

---

### Task 3: FieldBounds

**Files:**
- Create: `game/scripts/match/field_bounds.gd`
- Test: `game/tests/unit/test_field_bounds.gd`

**Interfaces:**
- Consumes: `MatchConfig` (Task 2).
- Produces: `class_name FieldBounds extends RefCounted`
  - `enum Out { NONE, SIDELINE, END_LINE }`, `const BALL_RADIUS := 0.11`
  - `func _init(config: MatchConfig)`, `var half_length: float`, `var half_width: float`
  - `func goal_scored_by(prev_pos: Vector3, pos: Vector3) -> int` : 0 si le ballon franchit entièrement x = +half_length, −1 sinon (1 pour x = −half_length). Il faut, entre les poteaux et sous la barre, partir de l'intérieur (`prev.x` ≤ ligne) et finir entièrement dehors (`x - r` > ligne).
  - `func out_kind(pos: Vector3) -> Out` : ballon entièrement dehors. Hors de la bouche du but sur la ligne de but → END_LINE. Aucune dépendance au type de terrain.
  - `func restart_position(pos: Vector3, kind: Out) -> Vector3` : SIDELINE → `(x clampé à ±(half_length−1), r, sign(z)·(half_width−0.5))` ; END_LINE → `(sign(x)·(half_length−2), r, z clampé à ±(half_width−1))`
  - `func contains(pos: Vector3, margin: float) -> bool` : |x| ≤ half_length+margin et |z| ≤ half_width+margin

- [ ] **Step 1: Écrire les tests qui échouent** (config par défaut : 40×20, cage 2,5×1,0 ; r = 0.11) :
```gdscript
func test_goal_team0_crossing_positive_end_between_posts():
	assert_eq(_b().goal_scored_by(Vector3(19.9, 0.11, 0), Vector3(20.2, 0.11, 0)), 0)
func test_goal_team1_crossing_negative_end():
	assert_eq(_b().goal_scored_by(Vector3(-19.9, 0.11, 0), Vector3(-20.2, 0.11, 0)), 1)
func test_no_goal_wide_of_post():      # z = 1.3 → -1
func test_no_goal_over_crossbar():     # y = 1.2 → -1
func test_no_goal_not_fully_across():  # pos.x = 20.05 → -1
func test_no_goal_from_behind():       # prev (20.6,…) pos (20.2,…) → -1 ; prev (20.5) pos (20.6) → -1
func test_out_kind_inside():           # (0, 0.11, 0) → NONE
func test_out_sideline():              # (5, 0.11, 10.2) → SIDELINE ; (5, 0.11, 10.05) → NONE
func test_out_end_line_outside_goal(): # (20.2, 0.11, 5) → END_LINE
func test_out_kind_independent_of_field_type():
	# même position (5, 2.5, 10.4) → SIDELINE avec config WALLS et avec config LINES
func test_restart_sideline():
	assert_vec_near(_b().restart_position(Vector3(5, 0.5, 10.8), FieldBounds.Out.SIDELINE), Vector3(5, 0.11, 9.5))
func test_restart_end_line():
	assert_vec_near(_b().restart_position(Vector3(20.5, 0.11, 7), FieldBounds.Out.END_LINE), Vector3(18, 0.11, 7))
func test_restart_end_line_clamps_z():
	assert_vec_near(_b().restart_position(Vector3(20.5, 0.11, 12), FieldBounds.Out.END_LINE), Vector3(18, 0.11, 9))
func test_contains_with_margin():      # (21, 0, 0) : contains(…, 0.5) faux, contains(…, 3.0) vrai
```
- [ ] **Step 2: `scripts/test.sh test_field_bounds`** → FAIL.
- [ ] **Step 3: Implémenter `FieldBounds`.**
- [ ] **Step 4: `scripts/test.sh`** → tout PASS.
- [ ] **Step 5: Commit** — `feat: limites du terrain, détection de but et de sortie`

---

### Task 4: PlayerStats, Stamina, ShotCharge, Duel

**Files:**
- Create: `game/scripts/player/player_stats.gd`, `stamina.gd`, `shot_charge.gd`, `duel.gd`
- Test: `game/tests/unit/test_player_stats.gd`, `test_stamina.gd`, `test_shot_charge.gd`, `test_duel.gd`

**Interfaces:**
- Produces: `class_name PlayerStats extends Resource` — `@export var speed := 50, shooting := 50, passing := 50, dribbling := 50, stamina := 50` (ints 0–100) ; `t = stat / 100.0` :
  - `run_speed() -> float` = lerp(5.0, 7.0, t_speed)
  - `sprint_speed() -> float` = run_speed() × 1.35
  - `shot_speed(charge: float) -> float` = lerp(8.0, lerp(18.0, 28.0, t_shooting), charge)
  - `pass_error_deg() -> float` = lerp(8.0, 1.0, t_passing)
  - `dribble_keep_chance() -> float` = lerp(0.3, 0.7, t_dribbling)
  - `stamina_max() -> float` = lerp(60.0, 120.0, t_stamina)
- Produces: `class_name Stamina extends RefCounted` — `const DRAIN_PER_SEC := 20.0`, `const RECOVER_PER_SEC := 12.0`, `const UNLOCK_RATIO := 0.25` ; `func _init(max_value: float)` ; `var current: float` ; `func update(delta: float, wants_sprint: bool) -> bool` (renvoie si le sprint est autorisé cette frame). Une fois à 0, le sprint est bloqué jusqu'à `current ≥ max × UNLOCK_RATIO`. On récupère dès qu'on ne sprinte pas effectivement. `func ratio() -> float`.
- Produces: `class_name ShotCharge extends RefCounted` — `const FULL_TIME := 1.0` ; `begin()`, `update(delta: float)`, `release() -> float` (0–1, ou −1.0 si pas en charge), `cancel()`, `is_charging() -> bool`, `value() -> float`.
- Produces: `class_name Duel extends RefCounted` — `static func tackle_succeeds(carrier: PlayerStats, roll: float) -> bool` = `roll >= carrier.dribble_keep_chance()`.

- [ ] **Step 1: Écrire les tests qui échouent :**
```gdscript
# test_player_stats.gd (stats par défaut = 50 sauf mention)
func test_run_speed_range():     # speed 0 → 5.0 ; 50 → 6.0 ; 100 → 7.0
func test_sprint_speed():        # défaut → 8.1
func test_shot_speed():          # charge 0 → 8.0 ; charge 1 → 23.0 ; charge 0.5 → 15.5 ; shooting 100, charge 1 → 28.0
func test_pass_error():          # passing 0 → 8.0 ; 50 → 4.5 ; 100 → 1.0
func test_dribble_keep():        # 50 → 0.5 ; 100 → 0.7
func test_stamina_max():         # 50 → 90.0
# test_stamina.gd (max 90)
func test_sprint_drains():       # update(1.0, true) → true, current 70
func test_exhaustion_locks_sprint():
	# vider jusqu'à 0 → update renvoie false ; update(1.0, true) → false et current = 12 (récupère)
	# continuer jusqu'à current ≥ 22.5 → update(…, true) redevient true
func test_recover_capped():      # update(1.0, true) puis update(10.0, false) → current 90
func test_ratio():               # current 45 → 0.5
# test_shot_charge.gd
func test_charge_grows_and_caps():  # begin ; update(0.5) → value 0.5 ; update(1.0) → 1.0
func test_release_returns_value():  # begin ; update(0.3) ; release() ≈ 0.3 ; is_charging() faux
func test_release_without_begin():  # release() == -1.0
func test_cancel_resets():          # begin ; update(0.6) ; cancel() → is_charging faux, value 0, release() == -1.0
# test_duel.gd
func test_tackle_threshold():    # dribbling 50 : roll 0.49 → false ; 0.5 → true ; dribbling 100 : roll 0.69 → false
```
- [ ] **Step 2: `scripts/test.sh test_`** → FAIL sur les 4 nouveaux fichiers.
- [ ] **Step 3: Implémenter les 4 classes.**
- [ ] **Step 4: `scripts/test.sh`** → tout PASS.
- [ ] **Step 5: Commit** — `feat: stats joueur, endurance, charge de tir, duels`

---

### Task 5: PassTargeting, Formation, AIDecision

**Files:**
- Create: `game/scripts/ai/pass_targeting.gd`, `formation.gd`, `ai_decision.gd`
- Test: `game/tests/unit/test_pass_targeting.gd`, `test_formation.gd`, `test_ai_decision.gd`

**Interfaces:**
- Produces: `class_name PassTargeting extends RefCounted`
  - `static func pick_target(from: Vector3, aim_dir: Vector3, candidates: Array[Vector3], max_angle_deg: float = 40.0, max_dist: float = 30.0) -> int`. Tout est aplati sur XZ. Parmi les candidats dans le cône et la distance, on prend le score minimal `angle_deg + dist × 0.5`. Renvoie −1 si aucun.
  - `static func pass_speed(dist: float) -> float` = clamp(8.0 + dist × 0.6, 8.0, 20.0)
  - `static func lead_position(from: Vector3, target_pos: Vector3, target_vel: Vector3, ball_speed: float) -> Vector3` = target_pos + target_vel × (distance_xz / ball_speed)
- Produces: `class_name Formation extends RefCounted`
  - `enum Role { DEF_LEFT, DEF_RIGHT, MID, FWD_LEFT, FWD_RIGHT }`
  - `const BASE := { DEF_LEFT: Vector2(-0.6, -0.4), DEF_RIGHT: Vector2(-0.6, 0.4), MID: Vector2(-0.2, 0.0), FWD_LEFT: Vector2(0.3, -0.35), FWD_RIGHT: Vector2(0.3, 0.35) }` (fractions x de half_length, z de half_width, pour l'équipe 0 ; l'équipe 1 inverse x **et** z)
  - `static func base_position(role: Role, team: int, half_length: float, half_width: float) -> Vector3`
  - `static func home_position(role: Role, team: int, ball_pos: Vector3, half_length: float, half_width: float) -> Vector3` = base + (ball.x × 0.4, 0, ball.z × 0.3), clampé à ±(half_length−1) / ±(half_width−1)
  - `static func kickoff_position(role: Role, team: int, half_length: float, half_width: float) -> Vector3` = base, x clampé dans son camp (équipe 0 : x ≤ −1 ; équipe 1 : x ≥ 1)
- Produces: `class_name AIDecision extends RefCounted`
  - `enum Action { SHOOT, PASS_TO_HUMAN, PASS, DRIBBLE }`
  - `const SHOOT_DIST := 12.0`, `const PRESSURE_DIST := 2.5`, `const HUMAN_PASS_CHANCE := 0.6`
  - `static func carrier_action(dist_to_goal: float, pressure_dist: float, open_teammate: bool, human_open: bool, roll: float) -> Action`. Ordre : dist ≤ SHOOT_DIST → SHOOT ; human_open et roll < HUMAN_PASS_CHANCE → PASS_TO_HUMAN ; pressure < PRESSURE_DIST et open_teammate → PASS ; sinon DRIBBLE.
  - `static func closest_index(positions: Array[Vector3], point: Vector3) -> int` (−1 si vide)

- [ ] **Step 1: Écrire les tests qui échouent :**
```gdscript
# test_pass_targeting.gd
func test_picks_best_in_cone():
	var c: Array[Vector3] = [Vector3(10,0,1), Vector3(5,0,5), Vector3(-5,0,0)]
	assert_eq(PassTargeting.pick_target(Vector3.ZERO, Vector3(1,0,0), c), 0)
func test_no_candidate_in_cone_returns_minus_one():   # [(0,0,10)] → -1
func test_beyond_max_dist():                          # [(35,0,0)] → -1
func test_prefers_closer_at_same_angle():             # [(20,0,0),(8,0,0)] → 1
func test_ignores_vertical_aim():                     # aim (1,0.5,0), [(10,0,0)] → 0
func test_pass_speed():                               # 0 → 8.0 ; 5 → 11.0 ; 30 → 20.0
func test_lead_position():
	assert_vec_near(PassTargeting.lead_position(Vector3.ZERO, Vector3(10,0,0), Vector3(0,0,2), 10.0), Vector3(10,0,2))
# test_formation.gd (half_length 20, half_width 10)
func test_base_team0():          # MID → (-4,0,0) ; FWD_LEFT → (6,0,-3.5)
func test_base_team1_mirrored(): # MID → (4,0,0) ; FWD_LEFT → (-6,0,3.5)
func test_home_shifts_with_ball():  # MID équipe 0, ballon (10,0,5) → (0,0,1.5)
func test_home_clamped():           # DEF_LEFT équipe 0, ballon (-20,0,-10) → (-19,0,-7)
func test_kickoff_own_half():       # FWD_LEFT équipe 0 → (-1,0,-3.5) ; équipe 1 → (1,0,3.5)
# test_ai_decision.gd
func test_shoot_when_close():       # (10, 5, true, false, 0.9) → SHOOT ; (12, …) → SHOOT
func test_pass_to_human_first():    # (20, 2.0, true, true, 0.5) → PASS_TO_HUMAN
func test_pass_under_pressure():    # (20, 2.0, true, false, 0.9) → PASS
func test_dribble_otherwise():      # (20, 2.0, false, false, 0.9) → DRIBBLE ; (20, 5, true, true, 0.7) → DRIBBLE
func test_closest_index():          # [(5,0,0),(1,0,0),(3,0,0)] vers ZERO → 1 ; [] → -1
```
- [ ] **Step 2: `scripts/test.sh test_`** → FAIL sur les 3 nouveaux fichiers.
- [ ] **Step 3: Implémenter les 3 classes.**
- [ ] **Step 4: `scripts/test.sh`** → tout PASS.
- [ ] **Step 5: Commit** — `feat: ciblage des passes, formation, décisions IA`

---

### Task 6: Terrain physique et ballon

**Files:**
- Create: `game/scripts/match/field_builder.gd`, `game/scripts/ball/ball.gd`, `game/scenes/ball.tscn`
- Test: `game/tests/smoke/smoke_ball_walls.gd`, `game/tests/smoke/smoke_ball_goal.gd`

**Interfaces:**
- Consumes: `MatchConfig`, `FieldBounds`.
- Produces: `class_name FieldBuilder extends RefCounted` — `static func build(parent: Node3D, config: MatchConfig) -> void`. Il crée : le sol (StaticBody3D, couleur terre `#9b6a3c`), les lignes blanches (meshes plats), deux cages (poteaux + barre + filet arrière et latéraux en StaticBody3D, profondeur 1,0 m) et une lumière directionnelle. Si `WALLS` : des murs de 1,5 m de haut autour du terrain, avec une ouverture à la bouche de chaque but. Couches de collision : terrain = 1, joueurs = 2, ballon = 3. Le ballon touche seulement la couche 1 (il traverse les joueurs, choix arcade).
- Produces: `class_name Ball extends RigidBody3D` (scène `ball.tscn`, sphère r = 0.11, masse 0.43, `continuous_cd = true`, matériau rebond 0.5 / friction 0.6, `linear_damp = 0.6`)
  - `signal possession_changed(carrier: Node3D)` (null = libre)
  - `var carrier: Node3D` (un `Footballer` à partir de la Task 7), `var last_touch_team: int = -1`
  - `func take(by: Node3D, team: int) -> void` : gel cinématique. Ensuite, chaque frame physique, le ballon se place à `by.global_position + by.facing × 0.55 + (0, r, 0)` (`by` expose `facing: Vector3`).
  - `func kick(velocity: Vector3, by: Node3D, team: int) -> void` : libère, applique la vitesse, `last_touch_team = team`, et interdit à `by` de reprendre le ballon pendant 0,25 s.
  - `func drop_at(pos: Vector3) -> void` : libère, vitesse nulle, position.
  - `func can_be_taken_by(f: Node3D) -> bool`

- [ ] **Step 1: Écrire `smoke_ball_walls.gd`** (SceneTree). Il construit un terrain `WALLS` et place le ballon au centre. Il le relance 6 fois à 40 m/s, à plat (y = 0) : vers +X, +Z, les 4 diagonales et un coin. Chaque tir dure 1 s de simulation. Vérification à chaque frame : `FieldBounds.contains(ball.global_position, 0.3)`. Affiche `SMOKE PASS` et `quit(0)`, ou `SMOKE FAIL <position>` et `quit(1)`.
- [ ] **Step 2: Écrire `smoke_ball_goal.gd`.** Terrain `LINES`, ballon en (15, 0.11, 0), vitesse (15, 0, 0). Attendu : `goal_scored_by(prev, pos) == 0` dans les 2 s, et `x` reste < 21,5 (le filet retient le ballon).
- [ ] **Step 3: `scripts/smoke.sh smoke_ball_walls`** → échoue (classes absentes).
- [ ] **Step 4: Implémenter `FieldBuilder`, `Ball`, `ball.tscn`.**
- [ ] **Step 5: `scripts/smoke.sh smoke_ball_walls` et `scripts/smoke.sh smoke_ball_goal`** → `SMOKE PASS` pour les deux. `scripts/test.sh` → tout PASS.
- [ ] **Step 6: Commit** — `feat: terrain physique (murs/lignes), cages, ballon`

---

### Task 7: Footballer, HumanController, MatchCamera, playground

**Files:**
- Create: `game/scripts/player/footballer.gd`, `game/scenes/footballer.tscn`, `game/scripts/player/human_controller.gd`, `game/scripts/camera/match_camera.gd`, `game/scenes/dev/playground.tscn`
- Test: `game/tests/smoke/smoke_footballer.gd`

**Interfaces:**
- Consumes: `PlayerStats`, `Stamina`, `ShotCharge`, `Duel`, `PassTargeting`, `Formation.Role`, `Ball`, `FieldBuilder`.
- Produces: `class_name Footballer extends CharacterBody3D` (scène : capsule r 0,35 h 1,8, origine aux pieds, couche 2 ; mesh capsule coloré par équipe — équipe 0 bleu `#2f6fd6`, équipe 1 rouge `#d63a2f` ; petit « nez » qui montre `facing` ; anneau jaune au sol si `is_human`)
  - `signal pass_requested(by: Footballer)`
  - `@export var team: int`, `@export var role: Formation.Role`, `@export var stats: PlayerStats`
  - `var is_human := false`, `var ball: Ball`, `var facing := Vector3(1, 0, 0)`, `var stamina: Stamina`
  - `func has_ball() -> bool`
  - `func drive(dir: Vector3, sprint: bool, delta: float) -> void` : vitesse XZ = `run_speed` ou `sprint_speed` (si `stamina.update` l'autorise), × 0.9 si porteur, × 1.4 pendant un dribble. Gravité, `move_and_slide`. `facing` suit `dir` non nul. Bloqué pendant `stun_time`.
  - `func try_pickup() -> void` : si `ball.can_be_taken_by(self)` et distance XZ < 0,8 m → `ball.take(self, team)`.
  - `func pass_to(target: Footballer) -> void` : vise `lead_position`, vitesse `pass_speed`, avec une déviation aléatoire de ±`pass_error_deg`.
  - `func pass_dir(dir: Vector3) -> void` : passe libre à 14 m/s.
  - `func shoot(dir: Vector3, charge: float) -> void` : vitesse `shot_speed(charge)`, levée verticale = lerp(0.05, 0.25, charge) × vitesse, déviation ±`pass_error_deg × 0.8`.
  - `func try_tackle() -> void` : si le porteur est un adversaire à < 1,5 m et que le cooldown (1 s) est à zéro, appelle `Duel.tackle_succeeds(porteur.stats, randf())`. Succès → `ball.take(self, team)`. Échec → `stun_time = 0.5`.
  - `func dribble_burst() -> void` : 0,4 s à × 1,4, cooldown 1,5 s, coûte 15 d'endurance.
  - `func request_pass() -> void` : émet `pass_requested`.
- Produces: `class_name MatchCamera extends Node3D` (SpringArm3D + Camera3D) — `@export var target: Node3D` ; souris : yaw et pitch (sensibilité 0,003, pitch entre −60° et −5°) ; `enum View { CLOSE, HIGH }` : CLOSE = bras 4,5 m, pitch par défaut −15° ; HIGH = bras 11 m, pitch −40° ; `func toggle_view() -> void` ; `func aim_direction() -> Vector3` (avant horizontal unitaire).
- Produces: `class_name HumanController extends Node` (enfant du Footballer humain) — `@export var camera: MatchCamera` ; `var teammates: Array[Footballer]` ; `var opponents: Array[Footballer]`.

- [ ] **Step 1: Écrire `smoke_footballer.gd`** (terrain WALLS, un Footballer en (0,0,0), stats par défaut, ballon en (5,0.11,5)) :
  - `drive(Vector3(1,0,0), false, dt)` pendant 1 s → déplacement x ≈ 6,0 ± 0,4
  - même chose avec sprint → ≈ 8,1 ± 0,5
  - ballon posé à 0,5 m devant, `try_pickup()` → `has_ball()` vrai
  - `shoot(Vector3(1,0,0), 1.0)` → vitesse horizontale du ballon juste après ≈ 23 ± 1,5 ; `try_pickup()` dans les 0,2 s suivantes → `has_ball()` reste faux
  - un adversaire porteur à 1 m, `try_tackle()` avec `seed(1)` → soit le tackler a le ballon, soit `stun_time > 0` (jamais aucun des deux)

  `SMOKE PASS` / `SMOKE FAIL <raison>`.
- [ ] **Step 2: `scripts/smoke.sh smoke_footballer`** → échoue.
- [ ] **Step 3: Implémenter `Footballer` + `footballer.tscn`.**
- [ ] **Step 4: `scripts/smoke.sh smoke_footballer`** → `SMOKE PASS`.
- [ ] **Step 5: Implémenter `MatchCamera`** (souris capturée ; `camera_toggle` appelle `toggle_view`).
- [ ] **Step 6: Implémenter `HumanController`.** Chaque frame physique :
  - Déplacement : direction des actions `move_*` tournée selon le yaw de la caméra → `drive`. Ensuite `try_pickup`.
  - `primary` avec ballon : `pick_target` sur les positions des coéquipiers, selon `camera.aim_direction()`. Cible trouvée → `pass_to`, sinon `pass_dir(aim)` (Review Focus 5).
  - `primary` sans ballon : `try_tackle`.
  - `shoot` pressé avec ballon : `charge.begin()`. Relâché : `var c := charge.release()` ; si c ≥ 0 et toujours porteur → `shoot(aim, c)`.
  - Ballon perdu pendant la charge → `charge.cancel()` (Review Focus 4).
  - `dribble` → `dribble_burst` ; `request_pass` → `request_pass`.
  - Pendant qu'il a le ballon : afficher un anneau blanc sous la cible de passe actuelle.
- [ ] **Step 7: Créer `playground.tscn`** : terrain WALLS, perso humain (équipe 0), un coéquipier immobile, ballon, caméra. Lancer `"$GODOT" --path game res://scenes/dev/playground.tscn` et vérifier à la main : déplacement ZQSD/WASD selon la caméra, sprint, prise de balle, passe au coéquipier, tir chargé, bascule de caméra C. `scripts/test.sh` → tout PASS.
- [ ] **Step 8: Commit** — `feat: joueur contrôlable, caméra 3e personne, terrain d'essai`

---

### Task 8: IA et déroulé du match

**Files:**
- Create: `game/scripts/ai/ai_controller.gd`, `game/scripts/match/match_scene.gd`, `game/scenes/match.tscn`
- Test: `game/tests/smoke/smoke_match_ai.gd`

**Interfaces:**
- Consumes: tout ce qui précède.
- Produces: `class_name MatchScene extends Node3D`
  - `var config: MatchConfig` (si null au `_ready` : `Game.pending_config`, sinon `MatchConfig.new()`), `@export var human_controlled := true`
  - `var rules: MatchRules`, `var bounds: FieldBounds`, `var ball: Ball`, `var players: Array[Footballer]`, `var human: Footballer` (null si `human_controlled` est faux)
  - `signal score_changed(score: Array[int])`, `signal message(key: String)` (clé de traduction), `signal match_finished(winner: int)`
  - `func teammates_of(f: Footballer) -> Array[Footballer]`, `func opponents_of(f: Footballer) -> Array[Footballer]`, `func attack_goal_center(team: int) -> Vector3`
- Produces: `class_name AIController extends Node` (enfant de chaque bot) — `var match_scene: MatchScene`.

- [ ] **Step 1: Écrire `smoke_match_ai.gd`** (`seed(1234)`, `human_controlled = false`, scène instanciée et ajoutée à la racine) :
  - Scénario A : LINES, TIME, `half_duration_sec = 10.0`. Attendus :
    - `FINISHED` atteint en moins de 40 s simulées ;
    - `HALFTIME` vu passer ;
    - au moins 20 `possession_changed` ;
    - le ballon n'est jamais hors de `bounds.contains(pos, 3.0)` plus de 1 s d'affilée (Review Focus 2).
  - Scénario B : WALLS, GOALS, `goals_to_win = 1`. Attendu : `FINISHED` en moins de 300 s simulées (l'IA sait marquer), même vérification « ballon jamais perdu ».

  `SMOKE PASS` / `SMOKE FAIL <raison>`.
- [ ] **Step 2: `scripts/smoke.sh smoke_match_ai`** → échoue.
- [ ] **Step 3: Implémenter `MatchScene` + `match.tscn`.**
  - `_ready` : `FieldBuilder.build`, ballon, 5 joueurs par équipe avec les rôles de `Formation.Role`. L'humain est l'équipe 0, rôle `FWD_LEFT`, avec `HumanController` + `MatchCamera`. Les autres ont un `AIController`. Si pas d'humain, le `FWD_LEFT` de l'équipe 0 est aussi un bot. Puis `_reset_kickoff()`.
  - `_reset_kickoff()` : tous les joueurs à `kickoff_position`, ballon au centre. Le joueur de l'équipe qui engage le plus proche du centre reçoit le ballon (l'humain s'il est de cette équipe). Message `MSG_KICKOFF`, puis `rules.start_play()` après 1,5 s.
  - `_physics_process` en PLAYING, **dans cet ordre** :
    1. `goal_scored_by(prev, pos)` → `register_goal`, message `MSG_GOAL`, pause 2 s, puis `_reset_kickoff()` si le match n'est pas fini ;
    2. `out_kind` ≠ NONE (**les deux types de terrain**) → `drop_at(restart_position)`, puis le joueur le plus proche de l'équipe qui n'a **pas** touché en dernier reçoit le ballon ;
    3. `rules.tick(delta)`.
  - HALFTIME → message `MSG_HALFTIME`, pause 2 s, `start_second_half()`, `_reset_kickoff()`. FINISHED → message `MSG_FULLTIME` et `match_finished(winner)`. Les joueurs sont figés hors PLAYING.
- [ ] **Step 4: Implémenter `AIController`.** Les décisions sont prises toutes les 0,15 s (décalage initial aléatoire). Le déplacement se fait chaque frame via `drive` puis `try_pickup`.
  - **Porteur :**
    - Si l'humain a demandé la passe depuis moins de 1,5 s et est coéquipier → `pass_to(humain)`.
    - Sinon `AIDecision.carrier_action(...)` :
      - `human_open` = humain coéquipier à < 25 m, sans adversaire à < 3 m de lui ;
      - `open_teammate` = `pick_target` vers le but adverse ≠ −1 ;
      - `pressure_dist` = distance à l'adversaire le plus proche.
    - SHOOT → `shoot` vers le centre du but adverse ± `goal_width × 0.35` en z, charge entre 0,7 et 1,0. PASS / PASS_TO_HUMAN → `pass_to`. DRIBBLE → avancer vers le but adverse en s'écartant de l'adversaire le plus proche ; `dribble_burst` si pressure < 2 m.
  - **Mon équipe a le ballon :** aller à `home_position`.
  - **Sinon :** si je suis le plus proche de mon équipe (`closest_index`), courir vers `ballon + vitesse × 0.3`. À < 1,5 m du porteur adverse, `try_tackle` avec une probabilité de 0,35 par décision. Sinon aller à `home_position`.
  - Les bots ne sprintent que pour le pressing et la course au ballon.
- [ ] **Step 5: `scripts/smoke.sh smoke_match_ai`** → `SMOKE PASS`. Les autres smokes et `scripts/test.sh` → PASS.
- [ ] **Step 6: Commit** — `feat: IA des joueurs et déroulé complet du match`

---

### Task 9: Écran d'avant-match, HUD, fin de match, pause

**Files:**
- Create: `game/scripts/ui/ui_format.gd`, `game/scripts/ui/pre_match.gd`, `game/scenes/ui/pre_match.tscn`, `game/scripts/ui/hud.gd`, `game/scenes/ui/hud.tscn`
- Modify: `game/scenes/match.tscn` (ajoute le HUD), `game/project.godot` (scène principale = `res://scenes/ui/pre_match.tscn`)
- Test: `game/tests/unit/test_ui_format.gd`

**Interfaces:**
- Consumes: `MatchConfig.from_choices`, signaux de `MatchScene`, `Game.start_match` / `Game.go_to_menu`.
- Produces: `class_name UIFormat extends RefCounted` — `static func clock(seconds: float) -> String` (arrondi au supérieur, `m:ss`).

- [ ] **Step 1: Écrire les tests qui échouent** :
```gdscript
func test_clock():  # 179.4 → "3:00" ; 59.0 → "0:59" ; 0.0 → "0:00" ; 900.0 → "15:00"
```
- [ ] **Step 2: `scripts/test.sh test_ui_format`** → FAIL. **Step 3:** implémenter `UIFormat`. **Step 4:** → PASS.
- [ ] **Step 5: Construire `pre_match.tscn`.**
  - Titre `UI_TITLE`.
  - Choix « Fin du match » (`UI_MODE_TIME` / `UI_MODE_GOALS`).
  - « Durée d'une mi-temps » : 3 / 5 / 15 min, visible seulement en mode temps.
  - « Buts pour gagner » : 3 / 5 / 7, visible seulement en mode buts.
  - « Terrain » (`UI_FIELD_WALLS` / `UI_FIELD_LINES`).
  - Bouton `UI_PLAY` → `Game.start_match(MatchConfig.from_choices(...))`. Souris visible.
- [ ] **Step 6: Construire `hud.tscn`.**
  - En haut : score « 0 - 0 », puis le chrono `UIFormat.clock(rules.display_time())` en mode temps, ou `tr("HUD_FIRST_TO") % goals_to_win` en mode buts.
  - En bas à gauche : jauge d'endurance de l'humain.
  - Aides de lisibilité (spec §7) : une flèche au bord de l'écran pour chaque coéquipier hors champ (`Camera3D.is_position_behind` / `unproject_position`), et un petit indicateur en haut qui montre la direction du but adverse par rapport à `camera.aim_direction()`.
  - Au centre : message (`tr(key)`, caché après 2 s).
  - Écran de fin : `RESULT_WIN` / `RESULT_LOSS` / `RESULT_DRAW` vu de l'équipe 0, le score, et les boutons `UI_REPLAY` (`Game.start_match` avec la même config) et `UI_MENU`.
  - Pause sur `pause` : `get_tree().paused`, souris libérée, panneau `UI_PAUSE` avec `UI_RESUME` / `UI_MENU`. Le HUD tourne en `PROCESS_MODE_ALWAYS`. Un clic dans le jeu recapture la souris.
- [ ] **Step 7: Vérifier le démarrage sans erreur** : `"$GODOT" --headless --path game --quit-after 300 2>&1 | grep -E "ERROR|SCRIPT ERROR"` → aucune ligne. `scripts/test.sh` et les 4 smokes → PASS.
- [ ] **Step 8: Commit** — `feat: menu d'avant-match, HUD, fin de match, pause`

---

### Task 10: Session de test avec l'auteur

**Files:**
- Modify: `docs/specs/2026-12-05-baolim-pokotany-design.md` (ajoute une section « Retours playtest — étape 1 »)

- [ ] **Step 1: Lancer le jeu pour l'auteur** : `"$GODOT" --path game`.
- [ ] **Step 2: Lui demander de jouer au moins 3 matchs** : un au temps, un « premier à X », sur les deux terrains, avec les deux vues de caméra.
- [ ] **Step 3: Noter ses retours mot pour mot** dans la nouvelle section du design : ce qui est fun, ce qui ne l'est pas, la vue de caméra préférée, et les réglages à changer (vitesses, puissance, IA). Ne rien corriger dans cette tâche.
- [ ] **Step 4: Commit** — `docs: retours du premier playtest`
