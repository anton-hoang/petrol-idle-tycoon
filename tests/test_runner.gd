extends SceneTree
## Headless / standalone unit test runner.
## Run via CLI: godot --headless -s res://tests/test_runner.gd


func _init() -> void:
	var suites: Array[TestBase] = [
		TestNumberFormatter.new(),
		TestEconomy.new(),
		TestSaveManager.new(),
		TestMetaSystems.new(),
		TestBranches.new(),
		TestStoreAndParking.new(),
		TestEvAndGarage.new(),
		TestStaffRoster.new(),
		TestPack3Active.new(),
		TestRecommendedUpgrade.new(),
		TestFameAndUnlocks.new(),
		TestRivalSystem.new(),
		TestGameplayDepth.new()
	]
	var total_passed: int = 0
	var total_failed: int = 0

	print("=== Gas Empire: Idle Tycoon — Unit Tests ===")
	for suite: TestBase in suites:
		suite.run_all()
		total_passed += suite.passed
		total_failed += suite.failed
		for fail_msg: String in suite.failures:
			printerr(fail_msg)

	print("TOTAL: %d passed, %d failed" % [total_passed, total_failed])
	quit(0 if total_failed == 0 else 1)
