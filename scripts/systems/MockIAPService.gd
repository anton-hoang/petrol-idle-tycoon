class_name MockIAPService
extends IAPService
## Mock IAP implementation simulating instant sandbox store purchases.


func purchase_product(sku: String, on_complete: Callable) -> void:
	match sku:
		"starter_pack":
			var bonus_cash: float = maxf(2500.0, EconomyManager.get_analytical_income_per_sec() * 300.0)
			GameState.add_money(bonus_cash, Vector2(160.0, 90.0), "mock_iap", true)
			GameState.add_badges(2)
			EventBus.floating_text_requested.emit("IAP +2 HH & " + NumberFormatter.format_currency(bonus_cash), Vector2(160.0, 80.0), Color("#f2d152"))
			AudioManager.play_sfx("prestige", 0.04)
			SaveManager.save_game()
			if on_complete.is_valid():
				on_complete.call(true, sku)
		_:
			if on_complete.is_valid():
				on_complete.call(false, sku)
