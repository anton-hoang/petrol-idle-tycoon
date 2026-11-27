class_name TestBranches
extends TestBase


func run_all() -> void:
	var econ_script: GDScript = load("res://scripts/core/EconomyManager.gd") as GDScript
	var gs_script: GDScript = load("res://scripts/core/GameState.gd") as GDScript

	# 1. Pure branch upgrade cost & income scaling math
	var u1: float = econ_script.compute_branch_upgrade_cost(480.0, 1.34, 1)
	var u2: float = econ_script.compute_branch_upgrade_cost(480.0, 1.34, 2)
	assert_approx(u1, 480.0, 0.01, "Branch Lv1->Lv2 upgrade cost")
	assert_approx(u2, 480.0 * 1.34, 0.01, "Branch Lv2->Lv3 upgrade cost")

	var inc0: float = econ_script.compute_branch_income(24.0, 1.25, 0, 1.0)
	var inc1: float = econ_script.compute_branch_income(24.0, 1.25, 1, 1.0)
	var inc3: float = econ_script.compute_branch_income(24.0, 1.25, 3, 2.0)
	assert_approx(inc0, 0.0, 0.001, "Locked branch earns 0/s")
	assert_approx(inc1, 24.0, 0.01, "Lv1 branch earns base income/s")
	assert_approx(inc3, 24.0 * pow(1.25, 2.0) * 2.0, 0.01, "Lv3 branch scales with level and global multiplier")

	# 2. GameState branch unlock, save round-trip, and prestige reset
	var st: Node = gs_script.new()
	assert_eq(st.get_unlocked_branch_count(), 1, "Starts with 1 unlocked branch (village)")
	st.set_branch_level("branch_town", 3)
	st.set_branch_level("branch_highway", 1)
	assert_eq(st.get_unlocked_branch_count(), 3, "3 unlocked branches counted accurately")
	assert_eq(st.max_branches_unlocked_total, 3, "Max branches stat updated")

	var saved: Dictionary = st.to_save_dict()
	var st2: Node = gs_script.new()
	st2.from_save_dict(saved)
	assert_eq(st2.get_branch_level("branch_town"), 3, "Branch level persists across save/load")
	assert_eq(st2.get_unlocked_branch_count(), 3, "Unlocked branch count persists")

	st2.reset_for_prestige(1)
	assert_eq(st2.get_unlocked_branch_count(), 1, "Branches reset to Village HQ on Prestige")
	assert_eq(st2.max_branches_unlocked_total, 3, "Max branches lifetime record kept on Prestige")

	st.free()
	st2.free()
