# Gas Empire: Idle Tycoon ("Xăng Đại Gia")

Game mobile **idle tycoon 2D pixel art** góc nhìn **side-view cắt ngang** xây dựng trên **Godot 4.x** (GDScript static typing). Phiên bản này là **Vertical Slice trọn vẹn Giai đoạn 1 (Cây Xăng Làng)** với kiến trúc hướng dữ liệu (data-driven) để mở rộng Giai đoạn 2–5 mà không cần sửa code lõi.

---

## 1. Cách mở và chạy game
1. Mở **Godot 4.x** (4.3–4.7+), chọn **Import** và trỏ tới `project.godot`.
2. Nhấn **F5** (Play) để chạy scene chính `res://scenes/main/Main.tscn`.
3. **Chạy Unit Tests:**
   - Trong Godot Editor: mở `res://tests/TestRunner.tscn` và nhấn **F6**.
   - Qua CLI (headless):
     ```bash
     godot --headless -s res://tests/test_runner.gd
     ```
4. **Mở Debug / QA Panel:** Nhấn phím **F12** (bản debug), chạm **5 lần** vào ô Tiền trên HUD, hoặc chạy với tham số `--debug-panel`.

---

## 2. Cấu trúc thư mục
```text
res://
  assets/
    sprites/    # vehicles, characters, buildings, ui, fx (quy ước loai_ten_frame.png)
    audio/      # sfx/ và music/ (chiptune procedural .wav)
    fonts/      # pixel_vi.fnt + pixel_vi.png (BMFont 230 ký tự đủ dấu tiếng Việt)
    palettes/   # stage1.png & stage1.gpl (bảng 32 màu)
    shaders/    # palette_swap.gdshader
    README.md   # Đặc tả chi tiết kích thước & frame cho họa sĩ
  data/         # Toàn bộ cân bằng game dạng JSON (economy, stages, upgrades, vehicles, events, prestige, missions, localization)
  scenes/
    main/       # Main.tscn, StationView.tscn
    entities/   # Vehicle.tscn, Worker.tscn, Pump.tscn, Tank.tscn, TankerTruck.tscn
    ui/         # HUD, UpgradePanel, PrestigePanel, OfflinePopup, SettingsPanel, ManualPumpMinigame, MissionPanel, TutorialOverlay, DebugPanel
  scripts/
    core/       # EventBus, GameState, EconomyManager, SaveManager, TimeManager, AudioManager
    systems/    # VehicleSpawner, PumpSystem, StaffSystem, PrestigeSystem, EventSystem, OfflineSystem, MissionSystem, TutorialSystem, AdService/MockAdService, IAPService/MockIAPService
    entities/   # Logic entity & pooled FX
    ui/         # Controllers cho UI
    utils/      # NumberFormatter, Localization, ObjectPool, DataLoader
  tests/        # Bộ unit test tự viết (không phụ thuộc plugin ngoài)
  tools/        # Script Python tái sinh asset, font Việt, âm thanh, kiểm tra dự án & mô phỏng cân bằng
  docs/         # GAME_DESIGN.md, BALANCING.md, BACKLOG.md
```

---

## 3. Mở rộng chỉ bằng file dữ liệu (không sửa code lõi)

### 3.1. Thêm loại xe mới
1. Thêm 2 frame sprite vào `assets/sprites/vehicles/vehicle_<ten>_0.png` và `_1.png` (sơn thân xe dùng `#c93a3a` & `#8a2222` nếu muốn dùng palette swap).
2. Thêm object mới vào `data/vehicles/vehicles.json`.
3. Thêm `id` của xe vào mảng `"vehicle_ids"` trong `data/stages/stage_1.json` (hoặc `stage_2.json`).
4. Thêm `name_key` vào `data/localization/vi.json` và `en.json`.

### 3.2. Thêm nâng cấp mới
1. Thêm icon `16x16` vào `assets/sprites/ui/ui_icon_<ten>_0.png`.
2. Thêm mục mới vào `data/upgrades/upgrades.json` với `base_cost`, `growth_rate`, `max_level`, `effect_type`, `effect_per_level`, `visual_hook`.
3. Thêm `id` vào `"upgrade_ids"` của stage tương ứng và thêm key dịch vào `vi.json` / `en.json`.

### 3.3. Thêm Giai đoạn 2–5
1. Tạo `data/stages/stage_2.json` theo mẫu `stage_1.json` (đặt `base_fuel_price`, `max_pumps`, `prestige_threshold`, danh sách xe/nâng cấp/sự kiện riêng).
2. Gọi `EconomyManager.reload_all_data("stage_2")` khi chuyển giai đoạn.

### 3.4. Thay thế Asset Pixel Art & Âm thanh thật
- Xem bảng đặc tả chi tiết kích thước & quy ước đặt tên trong [assets/README.md](assets/README.md).
- Chỉ cần ghi đè file `.png` hoặc `.wav` cùng tên; toàn bộ game tự động nhận mà không phải chỉnh scene hay script.

---

## 4. Hướng dẫn Export Android (APK / AAB)
Project đã cấu hình sẵn 2 preset trong `export_presets.cfg`: **Android Debug APK** và **Android Release AAB**.

1. Cài **OpenJDK 17** và **Android SDK** (SDK 34 + Build-Tools + Platform-Tools).
2. Trong Godot: `Editor -> Editor Settings -> Export -> Android`, trỏ đường dẫn Android SDK và tạo Debug Keystore (`debug.keystore`).
3. Tải Export Templates tương ứng phiên bản Godot qua `Editor -> Manage Export Templates`.
4. Vào `Project -> Export`:
   - **Build APK test:** Chọn preset `Android Debug APK` → `Export Project` → xuất ra `build/GasEmpire_debug.apk`.
   - **Build AAB lên Google Play:** Chọn preset `Android Release AAB` → cài đặt Android Build Template (`Project -> Install Android Build Template`), nhập Release Keystore → xuất ra `build/GasEmpire_release.aab`.

---

## 5. Script công cụ phát triển (`tools/`)
- `python tools/generate_assets.py` — Sinh lại bảng màu 32 màu + toàn bộ sprite placeholder.
- `python tools/generate_font.py` — Sinh lại bộ BMFont bitmap đủ dấu tiếng Việt (`assets/fonts/pixel_vi.fnt`).
- `python tools/generate_audio.py` — Sinh lại toàn bộ SFX & BGM chiptune `.wav`.
- `python tools/sim_balance.py` — Chạy mô phỏng nhịp chơi Giai đoạn 1 theo cấu hình JSON hiện tại.
- `python tools/verify_project.py --strict-assets` — Kiểm tra toàn vẹn JSON, bản dịch, glyph tiếng Việt, đường dẫn scene và script.
