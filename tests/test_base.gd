class_name AlawniTest
extends RefCounted
## Shared assertion helpers for the headless test suite.

var name := "test"
var passed := 0
var failed := 0
var entries: Array = []


func check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		entries.append("[ok] %s" % description)
	else:
		failed += 1
		entries.append("[FAIL] %s" % description)


func check_equals(actual: Variant, expected: Variant, description: String) -> void:
	check(actual == expected, "%s (got %s, expected %s)" % [description, str(actual), str(expected)])


func result() -> Dictionary:
	return {"name": name, "passed": passed, "failed": failed, "log": entries}
