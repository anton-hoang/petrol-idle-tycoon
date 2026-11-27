class_name NumberFormatter
extends RefCounted
## Formats large floating-point numbers into compact idle-tycoon notation:
## K, M, B, T, Qa, Qi, and scientific notation for 1e21+.

const SUFFIXES: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi"]
const THRESHOLD_SCIENTIFIC: float = 1e21


static func format_number(value: float, decimals: int = 2) -> String:
	if is_nan(value) or is_inf(value):
		return "0"
	var sign_prefix: String = "-" if value < 0.0 else ""
	var abs_val: float = absf(value)

	if abs_val < 1000.0:
		if is_equal_approx(abs_val, floorf(abs_val)):
			return sign_prefix + str(int(roundf(abs_val)))
		if abs_val < 10.0 and decimals > 0:
			return sign_prefix + ("%.*f" % [mini(decimals, 1), abs_val])
		return sign_prefix + str(int(floorf(abs_val)))

	if abs_val >= THRESHOLD_SCIENTIFIC:
		var exp_val: int = int(floorf(log(abs_val) / log(10.0)))
		var mantissa: float = abs_val / pow(10.0, float(exp_val))
		return sign_prefix + ("%.*fe%d" % [decimals, mantissa, exp_val])

	var tier: int = int(floorf(log(abs_val) / log(1000.0)))
	tier = clampi(tier, 0, SUFFIXES.size() - 1)
	var scaled: float = abs_val / pow(1000.0, float(tier))
	# Handle rounding overflow like 999.999 -> 1000.00
	if scaled >= 999.995 and tier < SUFFIXES.size() - 1:
		tier += 1
		scaled = abs_val / pow(1000.0, float(tier))
	elif scaled >= 999.995 and tier == SUFFIXES.size() - 1:
		var exp_overflow: int = int(floorf(log(abs_val) / log(10.0)))
		var mantissa_overflow: float = abs_val / pow(10.0, float(exp_overflow))
		return sign_prefix + ("%.*fe%d" % [decimals, mantissa_overflow, exp_overflow])

	return sign_prefix + ("%.*f%s" % [decimals, scaled, SUFFIXES[tier]])


static func format_currency(value: float, symbol: String = "$") -> String:
	if value < 0.0:
		return "-" + symbol + format_number(absf(value))
	return symbol + format_number(value)


static func format_duration(seconds: float) -> String:
	var total: int = maxi(0, int(floorf(seconds)))
	var hours: int = total / 3600
	var minutes: int = (total % 3600) / 60
	var secs: int = total % 60
	if hours > 0:
		return "%dh %02dm" % [hours, minutes]
	if minutes > 0:
		return "%dm %02ds" % [minutes, secs]
	return "%ds" % secs
