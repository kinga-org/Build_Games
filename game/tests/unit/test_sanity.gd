extends TestCase


func test_translation_loaded() -> void:
	TranslationServer.set_locale("fr")
	assert_eq(String(TranslationServer.translate(&"UI_PLAY")), "Jouer")


func test_input_actions_have_events() -> void:
	for action in ["move_forward", "move_back", "move_left", "move_right", "sprint", "primary",
			"shoot", "dribble", "request_pass", "camera_toggle", "pause"]:
		assert_true(InputMap.has_action(action), action)
		if InputMap.has_action(action):
			assert_eq(InputMap.action_get_events(action).size(), 1, action)
