class_name TestNumberFormatter
extends TestBase


func run_all() -> void:
	assert_eq(NumberFormatter.format_number(0.0), "0", "Zero")
	assert_eq(NumberFormatter.format_number(25.0), "25", "Small integer")
	assert_eq(NumberFormatter.format_number(999.0), "999", "Below 1K")
	assert_eq(NumberFormatter.format_number(1000.0), "1.00K", "Exact 1K")
	assert_eq(NumberFormatter.format_number(1550.0), "1.55K", "1.55K")
	assert_eq(NumberFormatter.format_number(1000000.0), "1.00M", "Exact 1M")
	assert_eq(NumberFormatter.format_number(2.5e9), "2.50B", "Billions")
	assert_eq(NumberFormatter.format_number(7.25e12), "7.25T", "Trillions")
	assert_eq(NumberFormatter.format_number(3.14e15), "3.14Qa", "Quadrillions")
	assert_eq(NumberFormatter.format_number(9.87e18), "9.87Qi", "Quintillions")
	assert_eq(NumberFormatter.format_number(1.23e21), "1.23e21", "Scientific >= 1e21")
	assert_eq(NumberFormatter.format_currency(1500.0), "$1.50K", "Currency format")
	assert_eq(NumberFormatter.format_currency(-250.0), "-$250", "Negative currency")
	assert_eq(NumberFormatter.format_duration(45.0), "45s", "Seconds duration")
	assert_eq(NumberFormatter.format_duration(125.0), "2m 05s", "Minutes duration")
	assert_eq(NumberFormatter.format_duration(3665.0), "1h 01m", "Hours duration")
