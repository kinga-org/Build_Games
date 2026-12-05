extends TestCase

const HL := 20.0
const HW := 10.0


func test_base_team0() -> void:
	assert_vec_near(Formation.base_position(Formation.Role.MID, 0, HL, HW), Vector3(-4, 0, 0))
	assert_vec_near(Formation.base_position(Formation.Role.FWD_LEFT, 0, HL, HW), Vector3(6, 0, -3.5))


func test_base_team1_mirrored() -> void:
	assert_vec_near(Formation.base_position(Formation.Role.MID, 1, HL, HW), Vector3(4, 0, 0))
	assert_vec_near(Formation.base_position(Formation.Role.FWD_LEFT, 1, HL, HW), Vector3(-6, 0, 3.5))


func test_home_shifts_with_ball() -> void:
	assert_vec_near(Formation.home_position(Formation.Role.MID, 0, Vector3(10, 0, 5), HL, HW), Vector3(0, 0, 1.5))


func test_home_clamped() -> void:
	assert_vec_near(Formation.home_position(Formation.Role.DEF_LEFT, 0, Vector3(-20, 0, -10), HL, HW),
			Vector3(-19, 0, -7))


func test_kickoff_own_half() -> void:
	assert_vec_near(Formation.kickoff_position(Formation.Role.FWD_LEFT, 0, HL, HW), Vector3(-1, 0, -3.5))
	assert_vec_near(Formation.kickoff_position(Formation.Role.FWD_LEFT, 1, HL, HW), Vector3(1, 0, 3.5))
