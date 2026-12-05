extends TestCase


func test_clock() -> void:
	assert_eq(UIFormat.clock(179.4), "3:00")
	assert_eq(UIFormat.clock(59.0), "0:59")
	assert_eq(UIFormat.clock(0.0), "0:00")
	assert_eq(UIFormat.clock(900.0), "15:00")


func test_clock_never_negative() -> void:
	assert_eq(UIFormat.clock(-2.0), "0:00")
