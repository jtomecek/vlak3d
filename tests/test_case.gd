class_name TestCase
extends RefCounted

var failures: Array[String] = []
var checks := 0


func assert_eq(got: Variant, want: Variant, msg := "") -> void:
	checks += 1
	if got != want:
		failures.append("%s: got %s, want %s" % [msg if msg else "assert_eq", got, want])


func assert_true(cond: bool, msg := "") -> void:
	checks += 1
	if not cond:
		failures.append(msg if msg else "assert_true failed")
