extends Control
## Interactive Font Verification Scene (scenes/debug/FontTest.tscn).
## Confirms full ASCII, currency numbers (1.5K, 2.3M, 9.87Qi), and all Vietnamese diacritics
## render crisply at 480x270 with zero missing hex-box glyphs.

@onready var title_lbl: Label = $Panel/VBox/TitleLbl
@onready var ascii_lbl: Label = $Panel/VBox/AsciiLbl
@onready var number_lbl: Label = $Panel/VBox/NumberLbl
@onready var vi_upper_lbl: Label = $Panel/VBox/ViUpperLbl
@onready var vi_lower_lbl: Label = $Panel/VBox/ViLowerLbl
@onready var sample_lbl: Label = $Panel/VBox/SampleLbl


func _ready() -> void:
	title_lbl.text = "XĂNG ĐẠI GIA — KIỂM THỬ FONT TIẾNG VIỆT (480x270)"
	ascii_lbl.text = "ASCII: 0123456789 $ % + - . , : / ! ? ( ) [ ] K M B T Qa Qi"

	var samples: Array[String] = [
		NumberFormatter.format_currency(25.0),
		NumberFormatter.format_currency(1500.0),
		NumberFormatter.format_currency(2300000.0),
		NumberFormatter.format_currency(4.75e9),
		NumberFormatter.format_currency(9.87e18),
		NumberFormatter.format_currency(1.23e21)
	]
	number_lbl.text = "NumberFormatter: " + "  |  ".join(samples)
	vi_upper_lbl.text = "HOA: Ă Â Đ Ê Ô Ơ Ư | Á À Ả Ã Ạ Ắ Ằ Ẳ Ẵ Ặ Ấ Ầ Ẩ Ẫ Ậ É È Ẻ Ẽ Ẹ Ế Ề Ể Ễ Ệ Í Ì Ỉ Ĩ Ị Ó Ò Ỏ Õ Ọ Ố Ồ Ổ Ỗ Ộ Ớ Ờ Ở Ỡ Ợ Ú Ù Ủ Ũ Ụ Ứ Ừ Ử Ữ Ự Ý Ỳ Ỷ Ỹ Ỵ"
	vi_lower_lbl.text = "thường: ă â đ ê ô ơ ư | á à ả ã ạ ắ ằ ẳ ẵ ặ ấ ầ ẩ ẫ ậ é è ẻ ẽ ẹ ế ề ể ễ ệ í ì ỉ ĩ ị ó ò ỏ õ ọ ố ồ ổ ỗ ộ ớ ờ ở ỡ ợ ú ù ủ ũ ụ ứ ừ ử ữ ự ý ỳ ỷ ỹ ỵ"
	sample_lbl.text = "Mẫu UI: Cây Xăng Làng • Chào mừng trở lại! • Mở Rộng Thương Hiệu • Khủng Hoảng Dầu (+50%)"

	# Optional automated screenshot capture via CLI: --capture-screenshot <path>
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i: int in range(args.size()):
		if args[i] == "--capture-screenshot" and i + 1 < args.size():
			_capture_and_quit(args[i + 1])
			break


func _capture_and_quit(out_path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(out_path)
		print("[FontTest] Saved screenshot to: ", out_path)
	get_tree().quit(0)
