extends SceneTree
## Lanceur de tests : exécute chaque méthode test_* des fichiers res://tests/unit/test_*.gd.

const UNIT_DIR := "res://tests/unit/"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var filter: String = args[0] if args.size() > 0 else ""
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
			t.call(name)
			if t.failures.is_empty():
				print("PASS %s::%s" % [file, name])
				passed += 1
			else:
				print("FAIL %s::%s : %s" % [file, name, "; ".join(t.failures)])
				failed += 1
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
