# IA révision 2 — Plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Fin de la mêlée : défense en zone (un presseur qui tacle, un couvreur à 6 m, le reste tient sa zone) et porteur IA qui sert les appels de balle.

**Architecture:** Changements dans la logique pure existante (`TeamTactics`, `AIDecision`) + `AIController` qui ne tacle que sur ordre. Smoke `smoke_match_roles` étendu avec les mesures de forme.

**Spec:** `docs/specs/2026-12-05-ia-par-poste-design.md` (section « Révision 2 »).

## Global Constraints
- Mêmes contraintes que `docs/plans/2026-12-05-ia-par-poste.md`.
- Seuils (IA contre IA, graine 42, 2 × 60 s) : joueurs à < 5 m du ballon ≤ **2,2** ; possession moyenne ≥ **2 s** ; joueurs en mouvement courant vers le ballon ≤ **30 %**.

## Review Focus
1. Le presseur change d'une frame à l'autre : deux joueurs ne doivent pas tacler le même porteur. → `test_only_presser_tackles`.
2. L'IA ne doit pas passer à un coéquipier marqué de près ni à travers un adversaire. → `test_choose_pass_skips_marked_and_blocked`.
3. Porteur serré sans aucune passe possible : il dribble (pas de passe dans un adversaire). → `test_dribble_when_no_open_pass`.
4. L'humain démarqué en profondeur reçoit le ballon. → `test_choose_pass_prefers_human_run`.
5. Ballon libre et ballon en vol : toujours un seul joueur dessus par équipe. → tests existants.

---

### Task 1: Smoke de forme (RED)
- Modify: `game/tests/smoke/smoke_match_roles.gd` — R2 passe à 2 × 60 s ; ajoute les mesures : moyenne des joueurs non porteurs à < 5 m du ballon, durée moyenne de possession (temps de jeu / changements d'équipe porteuse), part des joueurs en mouvement (> 3 m/s) qui courent vers le ballon (cos > 0,8). Échec si au-delà des seuils. Seuil de buts : ≤ 18 (ancienne IA 2 × 60 s : 18 et 19).
- Run `scripts/smoke.sh smoke_match_roles` — Expected: FAIL sur la mêlée.
- Commit.

### Task 2: Défense en zone
- `TeamTactics.Order` + `var tackle: bool` (vrai pour le presseur en DEFEND seulement). `COVER_DIST := 6.0`. Supprimer le contre-pressing (constantes, `since_loss`, `loss_clock_start`, suivi de possession dans `MatchScene`). Milieux : marquage seulement si l'adversaire a x < −HL/3.
- Tests (`test_team_tactics.gd`) : `test_only_presser_tackles` (un seul ordre `tackle`), `test_defend_at_most_two_near_ball` (porteur (2,0,0), soutiens adverses (−3,0,±4), attaquant adverse (−8,0,1) : au plus 2 cibles à < 5 m du porteur), `test_cover_stays_six_meters_back`, `test_striker_holds_after_loss` (remplace `test_counter_press_then_hold`), suppression de `test_loss_clock_restarts_only_on_team_change`.
- `AIController` : tacle seulement si son ordre a `tackle`.
- Commit.

### Task 3: Porteur qui sert les appels
- `AIDecision.choose_pass(from: Vector3, goal_dir: Vector3, mates: Array[Vector3], opponents: Array[Vector3], prefer: int = -1) -> int` : receveurs à 3–18 m, ligne libre, aucun adversaire à < 1,5 m du receveur ; score = progression·0,3 + min(adversaire le plus proche, 6)·0,5 + 3 si `prefer`. −1 si aucun.
- `AIDecision.carrier_action(..., roll, forward_gain := 0.0)` : SHOOT si ≤ SHOOT_DIST ; PASS_TO_HUMAN si humain ouvert et roll < 0,6 ; PASS si passe possible et (pression < `PASS_PRESSURE` 5,0 ou `forward_gain` > `THROUGH_GAIN` 6,0) ; sinon DRIBBLE.
- Tests : `test_choose_pass_skips_marked_and_blocked`, `test_choose_pass_prefers_human_run`, `test_choose_pass_allows_back_pass`, `test_dribble_when_no_open_pass`, `test_through_pass_without_pressure`.
- `AIController._decide_with_ball` utilise `choose_pass` (humain ouvert = ligne libre et pas marqué ; préféré s'il avance vers le but à > 2 m/s).
- Commit.

### Task 4: Mesure + rendu
- Run tous les tests et smokes — Expected : verts, dont les seuils de forme. Si un seuil n'est pas atteint : diagnostiquer avant tout réglage, et le dire à l'auteur.
- Rendu `--write-movie` ~15 s, regarder 3–4 images.
- Commit.
