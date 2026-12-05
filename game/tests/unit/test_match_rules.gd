extends TestCase


func _rules(mode: int, goals: int = 3) -> MatchRules:
	var c := MatchConfig.new()
	c.end_mode = mode
	c.half_duration_sec = 180.0
	c.goals_to_win = goals
	return MatchRules.new(c, 0)


func _finish_time_match(r: MatchRules) -> void:
	r.start_play()
	r.tick(180.1)
	r.start_second_half()
	r.start_play()
	r.tick(180.1)


func test_time_mode_starts_in_kickoff() -> void:
	var r := _rules(MatchConfig.EndMode.TIME)
	assert_eq(r.phase, MatchRules.Phase.KICKOFF)
	assert_eq(r.half, 1)
	assert_near(r.time_left, 180.0)
	assert_eq(r.score[0], 0)
	assert_eq(r.score[1], 0)
	assert_eq(r.kickoff_team, 0)


func test_tick_ignored_outside_playing() -> void:
	var r := _rules(MatchConfig.EndMode.TIME)
	r.tick(10.0)
	assert_near(r.time_left, 180.0)


func test_first_half_ends_at_zero() -> void:
	var r := _rules(MatchConfig.EndMode.TIME)
	r.start_play()
	r.tick(179.9)
	assert_eq(r.phase, MatchRules.Phase.PLAYING)
	r.tick(0.2)
	assert_eq(r.phase, MatchRules.Phase.HALFTIME)
	assert_near(r.time_left, 0.0)
	assert_eq(r.kickoff_team, 1)


func test_second_half_then_finished() -> void:
	var r := _rules(MatchConfig.EndMode.TIME)
	r.start_play()
	r.tick(180.1)
	r.start_second_half()
	assert_eq(r.phase, MatchRules.Phase.KICKOFF)
	assert_eq(r.half, 2)
	assert_near(r.time_left, 180.0)
	r.start_play()
	r.tick(180.1)
	assert_eq(r.phase, MatchRules.Phase.FINISHED)


func test_goal_scores_and_gives_kickoff_to_conceding_team() -> void:
	var r := _rules(MatchConfig.EndMode.TIME)
	r.start_play()
	r.register_goal(0)
	assert_eq(r.score[0], 1)
	assert_eq(r.score[1], 0)
	assert_eq(r.phase, MatchRules.Phase.KICKOFF)
	assert_eq(r.kickoff_team, 1)


func test_goal_ignored_when_not_playing() -> void:
	var r := _rules(MatchConfig.EndMode.TIME)
	r.register_goal(0)
	assert_eq(r.score[0], 0)


func test_goal_ignored_when_finished() -> void:
	var r := _rules(MatchConfig.EndMode.TIME)
	_finish_time_match(r)
	r.register_goal(1)
	assert_eq(r.score[1], 0)
	assert_eq(r.phase, MatchRules.Phase.FINISHED)


func test_goals_mode_finishes_at_target() -> void:
	var r := _rules(MatchConfig.EndMode.GOALS, 3)
	for i in 3:
		r.start_play()
		r.register_goal(1)
	assert_eq(r.phase, MatchRules.Phase.FINISHED)
	assert_eq(r.winner(), 1)


func test_goals_mode_has_no_clock_end() -> void:
	var r := _rules(MatchConfig.EndMode.GOALS)
	r.start_play()
	r.tick(10000.0)
	assert_eq(r.phase, MatchRules.Phase.PLAYING)
	assert_near(r.display_time(), 10000.0)


func test_draw_in_time_mode() -> void:
	var r := _rules(MatchConfig.EndMode.TIME)
	r.start_play()
	r.register_goal(0)
	r.start_play()
	r.register_goal(1)
	r.start_play()
	r.tick(180.1)
	r.start_second_half()
	r.start_play()
	r.tick(180.1)
	assert_eq(r.phase, MatchRules.Phase.FINISHED)
	assert_eq(r.winner(), -1)


func test_winner_is_minus_one_before_finish() -> void:
	var r := _rules(MatchConfig.EndMode.TIME)
	r.start_play()
	r.register_goal(0)
	assert_eq(r.winner(), -1)


func test_time_mode_winner() -> void:
	var r := _rules(MatchConfig.EndMode.TIME)
	r.start_play()
	r.register_goal(0)
	r.start_play()
	r.tick(180.1)
	r.start_second_half()
	r.start_play()
	r.tick(180.1)
	assert_eq(r.winner(), 0)


func test_phase_changed_signal_emitted() -> void:
	var r := _rules(MatchConfig.EndMode.TIME)
	var seen: Array[int] = []
	r.phase_changed.connect(func(p: int) -> void: seen.append(p))
	r.start_play()
	r.register_goal(0)
	assert_eq(seen.size(), 2)
	assert_eq(seen[0], MatchRules.Phase.PLAYING)
	assert_eq(seen[1], MatchRules.Phase.KICKOFF)


func test_from_choices_converts_minutes() -> void:
	var c := MatchConfig.from_choices(MatchConfig.EndMode.TIME, 15, 5, MatchConfig.FieldType.LINES)
	assert_near(c.half_duration_sec, 900.0)
	assert_eq(c.goals_to_win, 5)
	assert_eq(c.field_type, MatchConfig.FieldType.LINES)
