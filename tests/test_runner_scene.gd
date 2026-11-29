extends Node
## Autoload-aware headless unit test runner scene.
## Run via CLI: Godot --headless --path d:\petrol-idle-tycoon res://tests/test_runner.tscn


func _ready() -> void:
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

	print("=== Gas Empire: Idle Tycoon — Full Unit Tests (10 suites) ===")
	for suite: TestBase in suites:
		suite.run_all()
		total_passed += suite.passed
		total_failed += suite.failed
		for fail_msg: String in suite.failures:
			printerr(fail_msg)

	print("TOTAL: %d passed, %d failed" % [total_passed, total_failed])
	get_tree().quit(0 if total_failed == 0 else 1)
