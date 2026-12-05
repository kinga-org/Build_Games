extends TestCase


func test_run_speed_range() -> void:
	var s := PlayerStats.new()
	s.speed = 0
	assert_near(s.run_speed(), 5.0)
	s.speed = 50
	assert_near(s.run_speed(), 6.0)
	s.speed = 100
	assert_near(s.run_speed(), 7.0)


func test_sprint_speed() -> void:
	assert_near(PlayerStats.new().sprint_speed(), 8.1)


func test_shot_speed() -> void:
	var s := PlayerStats.new()
	assert_near(s.shot_speed(0.0), 8.0)
	assert_near(s.shot_speed(1.0), 23.0)
	assert_near(s.shot_speed(0.5), 15.5)
	s.shooting = 100
	assert_near(s.shot_speed(1.0), 28.0)


func test_pass_error() -> void:
	var s := PlayerStats.new()
	s.passing = 0
	assert_near(s.pass_error_deg(), 8.0)
	s.passing = 50
	assert_near(s.pass_error_deg(), 4.5)
	s.passing = 100
	assert_near(s.pass_error_deg(), 1.0)


func test_dribble_keep() -> void:
	var s := PlayerStats.new()
	assert_near(s.dribble_keep_chance(), 0.5)
	s.dribbling = 100
	assert_near(s.dribble_keep_chance(), 0.7)


func test_stamina_max() -> void:
	assert_near(PlayerStats.new().stamina_max(), 90.0)
