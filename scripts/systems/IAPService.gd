class_name IAPService
extends Node
## Abstract In-App Purchase interface.
## Replace MockIAPService with Google Play Billing / App Store adapter later.


func purchase_product(_sku: String, on_complete: Callable) -> void:
	if on_complete.is_valid():
		on_complete.call(false, _sku)
