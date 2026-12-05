extends TestCase

const HL := 20.0
const HW := 10.0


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
