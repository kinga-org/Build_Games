extends TestCase

const HL := 20.0
const HW := 10.0
const P := TacticsContext.Phase


## Contexte de test : coéquipiers aux positions de base de la formation (sauf `moved`),
## tous IA, porteur = ballon.
func _ctx(phase: TacticsContext.Phase, ball: Vector3, opponents: Array, moved: Dictionary = {},
		formation: String = "2-2-1") -> TacticsContext:
	var f := Formation.preset(formation)
	var c := TacticsContext.new()
	c.half_length = HL
	c.half_width = HW
	c.phase = phase
	c.ball = ball
	c.carrier = ball
	c.carrier_index = -1
	for i in f.size():
		var base := f.base_position(i, 0, HL, HW)
		c.bases.append(base)
		c.mates.append(moved.get(i, base))
		c.lines.append(f.line_of(i))
		c.sides.append(f.side_of(i))
		c.ai.append(true)
	c.opponents.assign(opponents)
	return c


func _near_count(orders: Array, point: Vector3, dist: float) -> int:
	var n := 0
	for o in orders:
		if o != null and (o as TeamTactics.Order).target.distance_to(point) < dist:
			n += 1
	return n


func _target(orders: Array, i: int) -> Vector3:
	return (orders[i] as TeamTactics.Order).target


func test_phase_pass_in_flight_is_attack() -> void:
	assert_eq(TacticsContext.phase_for(0, -1, 0, 8.0), P.ATTACK)
	assert_eq(TacticsContext.phase_for(0, -1, 0, 1.0), P.LOOSE)
	assert_eq(TacticsContext.phase_for(1, 0, 0, 0.0), P.DEFEND)


func test_to_local_mirrors_team1() -> void:
	assert_vec_near(TacticsContext.to_local(Vector3(3, 1, -2), 1), Vector3(-3, 1, 2))


func test_defenders_never_cross_halfway() -> void:
	var opp := [Vector3(15, 0, 0), Vector3(10, 0, 3), Vector3(8, 0, -3), Vector3(0, 0, 0), Vector3(-3, 0, 2)]
	var d := TeamTactics.orders(_ctx(P.DEFEND, Vector3(15, 0, 0), opp))
	assert_true(_target(d, 0).x <= TeamTactics.DEF_MAX_X)
	assert_true(_target(d, 1).x <= TeamTactics.DEF_MAX_X)
	var c := _ctx(P.ATTACK, Vector3(15, 0, 0), opp, {4: Vector3(15, 0, 0)})
	c.carrier_index = 4
	var a := TeamTactics.orders(c)
	assert_true(_target(a, 0).x <= TeamTactics.DEF_MAX_X)
	assert_true(_target(a, 1).x <= TeamTactics.DEF_MAX_X)
	assert_true(a[4] == null)


func test_single_presser() -> void:
	var carrier := Vector3(-5, 0, 0)
	var opp := [carrier, Vector3(-8, 0, -5), Vector3(-8, 0, 5), Vector3(2, 0, 0), Vector3(8, 0, 0)]
	assert_eq(_near_count(TeamTactics.orders(_ctx(P.DEFEND, carrier, opp)), carrier, TeamTactics.PRESS_GAP + 0.1), 1)


func test_presser_comes_from_zone() -> void:
	var carrier := Vector3(-16, 0, 4)
	var opp := [carrier, Vector3(-10, 0, 0), Vector3(5, 0, 0)]
	var o := TeamTactics.orders(_ctx(P.DEFEND, carrier, opp, {1: Vector3(-16, 0, 0), 3: Vector3(-16, 0, 7)}))
	assert_true(_target(o, 1).distance_to(carrier) <= TeamTactics.PRESS_GAP + 0.1)
	assert_true(_target(o, 3).distance_to(carrier) > TeamTactics.PRESS_GAP + 0.1)


func test_defender_marks_goal_side() -> void:
	var carrier := Vector3(5, 0, 0)
	var free_opp := Vector3(-8, 0, -5)
	var o := TeamTactics.orders(_ctx(P.DEFEND, carrier, [carrier, free_opp]))
	assert_true(_target(o, 0).x < -8.0)
	assert_true(_target(o, 0).distance_to(free_opp) <= 1.6)


func test_striker_holds_after_loss() -> void:
	# Plus de contre-pressing : même juste après la perte, l'attaquant reste devant.
	var carrier := Vector3(3, 0, 0)
	var moved := {2: Vector3(2, 0, 0), 3: Vector3(2, 0, 2), 4: Vector3(3, 0, 5)}
	var c := _ctx(P.DEFEND, carrier, [carrier], moved)
	var o := TeamTactics.orders(c)
	assert_true(_target(o, 4).distance_to(carrier) >= 0.5)
	assert_true(_target(o, 4).x >= -0.1 * HL)


func test_attack_mids_have_open_distinct_lanes() -> void:
	var carrier := Vector3.ZERO
	var opp := [Vector3(4, 0, 0), Vector3(3, 0, -4), Vector3(3, 0, 4)]
	var c := _ctx(P.ATTACK, carrier, opp, {2: carrier})
	c.carrier_index = 2
	var o := TeamTactics.orders(c)
	assert_true(o[2] == null)
	assert_true(PassTargeting.lane_open(_target(o, 3), carrier, c.opponents))


func test_human_carrier_gets_two_open_options() -> void:
	var carrier := Vector3(-8, 0, 2)
	var opp := [Vector3(-4, 0, 2), Vector3(-6, 0, -2), Vector3(0, 0, 0), Vector3(5, 0, 4), Vector3(10, 0, -3)]
	var c := _ctx(P.ATTACK, carrier, opp, {4: carrier})
	c.carrier_index = 4
	c.ai[4] = false
	var o := TeamTactics.orders(c)
	assert_true(o[4] == null)
	assert_true(PassTargeting.lane_open(_target(o, 2), carrier, c.opponents))
	assert_true(PassTargeting.lane_open(_target(o, 3), carrier, c.opponents))
	assert_true(_target(o, 2).distance_to(_target(o, 3)) >= SupportSpots.TAKEN_RADIUS)


func test_loose_ball_one_chaser() -> void:
	var ball := Vector3(2, 0, 1)
	var o := TeamTactics.orders(_ctx(P.LOOSE, ball, [Vector3(6, 0, 0), Vector3(-3, 0, 4)]))
	assert_eq(_near_count(o, ball, 0.5), 1)


func test_two_one_two_attack_shape() -> void:
	var carrier := Vector3(-12, 0, -4)
	var c := _ctx(P.ATTACK, carrier, [Vector3(0, 0, 0), Vector3(-5, 0, 3)], {0: carrier}, "2-1-2")
	c.carrier_index = 0
	var o := TeamTactics.orders(c)
	assert_true(_target(o, 3).x >= 0.45 * HL - 0.001)
	assert_true(_target(o, 4).x >= 0.45 * HL - 0.001)
	assert_true(_target(o, 1).x <= TeamTactics.DEF_MAX_X)


func test_mid_tracks_runner_left_unmarked() -> void:
	# 3 adversaires dans notre moitié, 2 défenseurs : un milieu prend le troisième.
	var carrier := Vector3(3, 0, 0)
	var runners := [Vector3(-8, 0, -5), Vector3(-8, 0, 5), Vector3(-9, 0, 0.5)]
	var o := TeamTactics.orders(_ctx(P.DEFEND, carrier, [carrier] + runners))
	for r in runners:
		assert_eq(_near_count(o, r, 1.6), 1)


func test_marker_sprints_to_catch_his_man() -> void:
	var carrier := Vector3(5, 0, 0)
	var o := TeamTactics.orders(_ctx(P.DEFEND, carrier, [carrier, Vector3(-8, 0, -5)], {0: Vector3(-6, 0, -4)}))
	assert_true((o[0] as TeamTactics.Order).sprint)


func test_defensive_line_drops_behind_ball() -> void:
	var carrier := Vector3(4, 0, 0)
	var o := TeamTactics.orders(_ctx(P.DEFEND, carrier, [carrier, Vector3(8, 0, 3)]))
	assert_true(_target(o, 0).x <= -5.0)
	assert_true(_target(o, 1).x <= -5.0)


func test_defender_picks_up_runner_before_halfway() -> void:
	var carrier := Vector3(8, 0, 3)
	var o := TeamTactics.orders(_ctx(P.DEFEND, carrier, [carrier, Vector3(3, 0, -1)]))
	assert_true(absf(_target(o, 0).z - -1.0) < 1.0)
	assert_true(_target(o, 0).x <= TeamTactics.DEF_MAX_X)


func test_ball_in_flight_gets_one_chaser() -> void:
	# Passe en vol de notre équipe : un joueur va au-devant du ballon, pas personne.
	var ball := Vector3(-5, 0, 0)
	var c := _ctx(P.ATTACK, ball, [Vector3(5, 0, 0)])
	c.ball_velocity = Vector3(-8, 0, -4)
	var o := TeamTactics.orders(c)
	assert_eq(_near_count(o, ball + c.ball_velocity * 0.3, 0.5), 1)


func test_two_one_two_forwards_take_distinct_spots() -> void:
	var carrier := Vector3(-12, 0, -4)
	var opp := [Vector3(10, 0, -6), Vector3(10, 0, 6), Vector3(16, 0, 0)]
	var c := _ctx(P.ATTACK, carrier, opp, {0: carrier}, "2-1-2")
	c.carrier_index = 0
	var o := TeamTactics.orders(c)
	assert_true(_target(o, 3).distance_to(_target(o, 4)) >= SupportSpots.TAKEN_RADIUS)


func test_loose_ball_closest_goes_even_outside_zone() -> void:
	var ball := Vector3(-15.5, 0, 4)
	var o := TeamTactics.orders(_ctx(P.LOOSE, ball, [Vector3(5, 0, 0)],
			{3: Vector3(-15.5, 0, 5.5), 1: Vector3(-15.5, 0, 0)}))
	assert_true(_target(o, 3).distance_to(ball) < 0.5)


func test_loose_ball_past_halfway_not_chased_by_defender() -> void:
	var ball := Vector3(2, 0, -4)
	var o := TeamTactics.orders(_ctx(P.LOOSE, ball, [Vector3(8, 0, 0)], {0: Vector3(1.5, 0, -4.5)}))
	assert_eq(_near_count(o, ball, 0.5), 1)
	assert_true(_target(o, 0).x <= TeamTactics.DEF_MAX_X)


func test_only_presser_tackles() -> void:
	var carrier := Vector3(-5, 0, 0)
	var opp := [carrier, Vector3(-8, 0, -5), Vector3(-8, 0, 5), Vector3(2, 0, 0)]
	var n := 0
	for o in TeamTactics.orders(_ctx(P.DEFEND, carrier, opp)):
		if o != null and (o as TeamTactics.Order).tackle:
			n += 1
	assert_eq(n, 1)


func test_defend_at_most_two_near_ball() -> void:
	var carrier := Vector3(2, 0, 0)
	var opp := [carrier, Vector3(-3, 0, -4), Vector3(-3, 0, 4), Vector3(-8, 0, 1)]
	var moved := {2: Vector3(0, 0, -2), 3: Vector3(0, 0, 2), 4: Vector3(6, 0, 4)}
	var c := _ctx(P.DEFEND, carrier, opp, moved)
	assert_true(_near_count(TeamTactics.orders(c), carrier, 5.0) <= 2)


func test_cover_stays_six_meters_back() -> void:
	var carrier := Vector3(0, 0, 0)
	var o := TeamTactics.orders(_ctx(P.DEFEND, carrier, [carrier], {2: Vector3(1, 0, 0), 3: Vector3(-2, 0, 1)}))
	# Le couvreur (milieu 3, deuxième plus proche) est sur la ligne porteur → but, à 6 m.
	assert_near(_target(o, 3).distance_to(carrier), TeamTactics.COVER_DIST)
	assert_near(TeamTactics.COVER_DIST, 6.0)


func test_presser_goes_goal_side_of_carrier() -> void:
	# Le presseur ne vise pas le ballon (il finirait dans le dos du porteur, sans pouvoir tacler) :
	# il se place entre le porteur et notre but, assez près pour tacler de face.
	var carrier := Vector3(-5, 0, 3)
	var opp := [carrier, Vector3(8, 0, 0)]
	var o := TeamTactics.orders(_ctx(P.DEFEND, carrier, opp, {3: Vector3(-3, 0, 3)}))
	var t := _target(o, 3)
	assert_true((o[3] as TeamTactics.Order).tackle)
	assert_true(t.x < carrier.x)
	assert_near(t.distance_to(carrier), TeamTactics.PRESS_GAP)
	assert_true(TeamTactics.PRESS_GAP < Footballer.TACKLE_RANGE)
