extends TestCase


func _b(field_type: int = MatchConfig.FieldType.WALLS) -> FieldBounds:
	var c := MatchConfig.new()
	c.field_type = field_type
	return FieldBounds.new(c)


func test_goal_team0_crossing_positive_end_between_posts() -> void:
	assert_eq(_b().goal_scored_by(Vector3(19.9, 0.11, 0), Vector3(20.2, 0.11, 0)), 0)


func test_goal_team1_crossing_negative_end() -> void:
	assert_eq(_b().goal_scored_by(Vector3(-19.9, 0.11, 0), Vector3(-20.2, 0.11, 0)), 1)


func test_no_goal_wide_of_post() -> void:
	assert_eq(_b().goal_scored_by(Vector3(19.9, 0.11, 1.3), Vector3(20.2, 0.11, 1.3)), -1)


func test_no_goal_over_crossbar() -> void:
	assert_eq(_b().goal_scored_by(Vector3(19.9, 1.2, 0), Vector3(20.2, 1.2, 0)), -1)


func test_no_goal_not_fully_across() -> void:
	assert_eq(_b().goal_scored_by(Vector3(19.9, 0.11, 0), Vector3(20.05, 0.11, 0)), -1)


func test_no_goal_from_behind() -> void:
	assert_eq(_b().goal_scored_by(Vector3(20.6, 0.11, 0), Vector3(20.2, 0.11, 0)), -1)
	assert_eq(_b().goal_scored_by(Vector3(20.5, 0.11, 0), Vector3(20.6, 0.11, 0)), -1)


func test_out_kind_inside() -> void:
	assert_eq(_b().out_kind(Vector3(0, 0.11, 0)), FieldBounds.Out.NONE)


func test_out_sideline() -> void:
	assert_eq(_b().out_kind(Vector3(5, 0.11, 10.2)), FieldBounds.Out.SIDELINE)
	assert_eq(_b().out_kind(Vector3(5, 0.11, 10.05)), FieldBounds.Out.NONE)


func test_out_end_line_outside_goal() -> void:
	assert_eq(_b().out_kind(Vector3(20.2, 0.11, 5)), FieldBounds.Out.END_LINE)


func test_ball_in_goal_net_is_not_out() -> void:
	assert_eq(_b().out_kind(Vector3(20.5, 0.11, 0)), FieldBounds.Out.NONE)


func test_out_kind_independent_of_field_type() -> void:
	var p := Vector3(5, 2.5, 10.4)
	assert_eq(_b(MatchConfig.FieldType.WALLS).out_kind(p), FieldBounds.Out.SIDELINE)
	assert_eq(_b(MatchConfig.FieldType.LINES).out_kind(p), FieldBounds.Out.SIDELINE)


func test_restart_sideline() -> void:
	assert_vec_near(_b().restart_position(Vector3(5, 0.5, 10.8), FieldBounds.Out.SIDELINE), Vector3(5, 0.11, 9.5))


func test_restart_end_line() -> void:
	assert_vec_near(_b().restart_position(Vector3(20.5, 0.11, 7), FieldBounds.Out.END_LINE), Vector3(18, 0.11, 7))


func test_restart_end_line_clamps_z() -> void:
	assert_vec_near(_b().restart_position(Vector3(20.5, 0.11, 12), FieldBounds.Out.END_LINE), Vector3(18, 0.11, 9))


func test_contains_with_margin() -> void:
	assert_true(not _b().contains(Vector3(21, 0, 0), 0.5))
	assert_true(_b().contains(Vector3(21, 0, 0), 3.0))


func test_goal_counts_when_previous_frame_straddles_line() -> void:
	assert_eq(_b().goal_scored_by(Vector3(20.07, 0.11, 0), Vector3(20.24, 0.11, 0)), 0)
	assert_eq(_b().goal_scored_by(Vector3(-20.07, 0.11, 0), Vector3(-20.24, 0.11, 0)), 1)


func test_clamp_inside_keeps_ball_off_side_wall() -> void:
	assert_vec_near(_b().clamp_inside(Vector3(3, 0.11, 10.2)), Vector3(3, 0.11, 9.89))


func test_clamp_inside_keeps_ball_off_end_wall() -> void:
	assert_vec_near(_b().clamp_inside(Vector3(-20.3, 0.11, 5)), Vector3(-19.89, 0.11, 5))


func test_clamp_inside_lets_ball_into_goal_mouth() -> void:
	assert_vec_near(_b().clamp_inside(Vector3(20.3, 0.11, 0)), Vector3(20.3, 0.11, 0))
