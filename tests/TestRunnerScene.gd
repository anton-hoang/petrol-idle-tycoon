extends Control
## In-editor visual Unit Test Runner (press F6 on TestRunner.tscn to run all unit tests).

@onready var output_label: RichTextLabel = $OutputLabel


func _ready() -> void:
	var suites: Array[TestBase] = [
		TestNumberFormatter.new(),
		TestEconomy.new(),
		TestSaveManager.new(),
		TestMetaSystems.new(),
		TestBranches.new(),
		TestStoreAndParking.new()
	]
	var lines: Array[String] = ["=== Gas Empire: Idle Tycoon — Unit Tests ==="]
	var total_passed: int = 0
	var total_failed: int = 0

	for suite: TestBase in suites:
		suite.run_all()
		total_passed += suite.passed
		total_failed += suite.failed
		for fail_msg: String in suite.failures:
			lines.append("[color=#e86a73]%s[/color]" % fail_msg)

	var summary_color: String = "#63d4a3" if total_failed == 0 else "#e86a73"
	lines.append("[color=%s]TOTAL: %d passed, %d failed[/color]" % [summary_color, total_passed, total_failed])
	output_label.text = "\n".join(lines)
	print("Unit Tests: %d passed, %d failed" % [total_passed, total_failed])
