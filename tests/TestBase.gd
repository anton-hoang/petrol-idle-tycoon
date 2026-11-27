class_name TestBase
extends RefCounted
## Lightweight zero-dependency unit test base class.

var passed: int = 0
var failed: int = 0
var failures: Array[String] = []


func assert_true(cond: bool, msg: String = "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		failures.append("FAIL [assert_true]: %s" % msg)


func assert_false(cond: bool, msg: String = "") -> void:
	assert_true(not cond, msg)


func assert_eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		failures.append("FAIL [assert_eq]: %s | expected=%s actual=%s" % [msg, str(expected), str(actual)])


func assert_approx(actual: float, expected: float, eps: float = 0.01, msg: String = "") -> void:
	if absf(actual - expected) <= eps:
		passed += 1
	else:
		failed += 1
		failures.append("FAIL [assert_approx]: %s | expected=%.6f actual=%.6f (eps=%.6f)" % [msg, expected, actual, eps])


func run_all() -> void:
	pass
