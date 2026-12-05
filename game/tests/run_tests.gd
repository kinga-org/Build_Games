extends SceneTree
## Lanceur de tests : exécute chaque méthode test_* des fichiers res://tests/unit/test_*.gd.

const UNIT_DIR := "res://tests/unit/"


## Capture les erreurs de script pour marquer en échec le test qui les provoque.
class ErrorCatcher extends Logger:
	var errors: Array[String] = []
	var _mutex := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_mutex.lock()
		errors.append("%s (%s:%d)" % [rationale if not rationale.is_empty() else code, file, line])
		_mutex.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	func take() -> Array[String]:
		_mutex.lock()
		var out := errors.duplicate()
		errors.clear()
		_mutex.unlock()
		return out


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var filter: String = args[0] if args.size() > 0 else ""
	var catcher := ErrorCatcher.new()
	OS.add_logger(catcher)
	var passed := 0
	var failed := 0
	var files := DirAccess.get_files_at(UNIT_DIR)
	files.sort()
	for file in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		if not filter.is_empty() and not file.contains(filter):
			continue
		var script: GDScript = load(UNIT_DIR + file)
		if script == null or not script.can_instantiate():
			print("FAIL %s : script illisible" % file)
			failed += 1
			continue
		for method in script.get_script_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue
			var t: TestCase = script.new()
			catcher.take()
			t.call(name)
			for err in catcher.take():
				t.failures.append("erreur : " + err)
			if t.failures.is_empty():
				print("PASS %s::%s" % [file, name])
				passed += 1
			else:
				print("FAIL %s::%s : %s" % [file, name, "; ".join(t.failures)])
				failed += 1
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
