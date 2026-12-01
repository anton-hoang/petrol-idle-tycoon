# Gas Empire: Idle Tycoon ("Xăng Đại Gia")

Game mobile **idle tycoon 2D pixel art** màn hình dọc (`9:16`–`9:20`) góc nhìn **60° top-down** xây dựng trên **Godot 4.7+** (GDScript static typing, `GL Compatibility`). Người chơi phát triển từ một **Cây Xăng Làng Quê** nhỏ trở thành **Đế Chế Năng Lượng 5 Khu Vực** với thời tiết động, hệ sinh thái dịch vụ trọn vẹn, 3 Mini-Game tương tác, đối thủ cạnh tranh bên kia đường, **Hợp Đồng B2B Endgame** và **Cửa Hàng Skin & Cúp Vàng Ông Trùm**.

---

## Hình Ảnh Minh Họa (In-Game Screenshots)

### 5 Bản Đồ Chi Nhánh — 5 Bố Cục Thế Giới Riêng Biệt
| 1. Làng Quê (`branch_village`) | 2. Thị Trấn (`branch_town`) | 3. Quốc Lộ 1A (`branch_highway`) |
| :---: | :---: | :---: |
| ![Làng Quê](docs/screenshots/01_world_village.png) | ![Thị Trấn](docs/screenshots/02_map_town.png) | ![Quốc Lộ 1A](docs/screenshots/03_map_highway.png) |
| *Kênh nước, cầu gỗ, ruộng lúa gợn sóng, cổng làng & ao sen* | *Phố chợ gạch, 4 sạp bạt sọc, nhà phố & sự kiện Phiên Chợ Sáng* | *Cao tốc 2 làn, biển QL1A, rào phản quang & Đoàn Container Xuyên Việt* |

| 4. Trung Tâm (`branch_downtown`) | 5. Cảng Xanh (`branch_ecoport`) | Không Khí Ban Đêm & Đèn Neon |
| :---: | :---: | :---: |
| ![Trung Tâm](docs/screenshots/04_map_downtown.png) | ![Cảng Xanh](docs/screenshots/05_map_ecoport.png) | ![Ban Đêm](docs/screenshots/10_night_neon.png) |
| *Cao ốc kính sáng đèn, công viên & Giờ Cao Điểm Văn Phòng* | *Tua-bin điện gió quay, tàu container & sự kiện Tàu Cập Cảng* | *Đèn pha ô tô, đèn hậu đỏ & biển neon 24H rực sáng về đêm* |

### Thời Tiết Động, Điểm Danh 7 Ngày, Mini-Game x3 & Giao Diện Mới
| Thời Tiết Mưa Rào + Toast & HUD Mới | Điểm Danh 7 Ngày & Nhận Tất Cả | Mini-Game Siết Ốc Gara (Tip x3) | Mini-Game Cân Bằng Sạc EV (Tip x3) |
| :---: | :---: | :---: | :---: |
| ![Weather & Toast](docs/screenshots/13_weather_rain_toast.png) | ![Daily & Claim All](docs/screenshots/14_daily_checkin_claimall.png) | ![Garage Mini-Game](docs/screenshots/15_minigame_garage_x3.png) | ![EV Mini-Game](docs/screenshots/16_minigame_ev_x3.png) |
| *Vũng nước gợn mưa, icon thời tiết pixel trên HUD & Toast Banner gọn nét* | *Nền mờ tập trung, lịch 7 ngày, 3 nhiệm vụ ngày & nút Nhận Tất Cả* | *Canh nhịp vùng xanh siết 4 ốc bánh xe nhận thưởng Tip x3* | *Giữ & thả điều áp kW trong dải xanh nạp đầy pin EV nhận Tip x3* |

### Hệ Sinh Thái Dịch Vụ, Đoàn Xe B2B & Cửa Hàng Skin Endgame
| Siêu Thị Mini 24H (Cửa Trượt + Bàn Ghế) | Bãi Đỗ Ô Tô & Bãi Xe Tải Nặng | Đoàn Xe Tiếp Liệu B2B & Mái Hoàng Kim | Cửa Hàng Skin & Cúp Vàng Ông Trùm |
| :---: | :---: | :---: | :---: |
| ![Mini-Mart & Seating](docs/screenshots/06_minimart_seating.png) | ![Truck & Car Park](docs/screenshots/07_truck_parking_aligned.png) | ![B2B Convoy](docs/screenshots/11_b2b_convoy_event.png) | ![Skin Shop](docs/screenshots/12_skin_shop_endgame.png) |
| *Cửa kính trượt tự động, 3 cấp bàn ghế & khách ngồi uống cà phê đá* | *6 ô đỗ ô tô thẳng mép đường & bãi riêng cho xe tải container* | *Xe tiếp liệu Jet-A1 nối ống nạp vào bồn ngầm + Mái Hoàng Kim* | *Tiêu Huy Hiệu Vàng mua Skin Mái, Đồng Phục & Cúp Vàng trưng sân* |

| Hợp Đồng B2B Endgame (5/5 Chi Nhánh) | Báo Cáo Doanh Thu & Đất Bản Đồ |
| :---: | :---: |
| ![B2B Contracts](docs/screenshots/08_b2b_contracts.png) | ![Finance Chart](docs/screenshots/09_finance_chart.png) |
| *Cung ứng xăng/dầu quy mô lớn cho Taxi, Container, Hàng Không (tính cả Offline)* | *Biểu đồ tỷ trọng 8 nguồn thu & quản lý 3 lô đất bản đồ* |

---

## 1. Tính Năng Chính

- **Bối Cảnh Dọc 7 Tầng (`TileMapLayer` + 5 Map & Sự Kiện Riêng):**
  - Chuyển đổi mượt (kèm màn chuyển cảnh khu vực) giữa **Làng Quê → Thị Trấn → Quốc Lộ 1A → Trung Tâm → Cảng Xanh**, kèm 4 sự kiện đặc thù theo vùng (*Phiên Chợ Sáng, Đoàn Container Xuyên Việt, Giờ Cao Điểm Văn Phòng, Tàu Cập Cảng Xanh*).
  - Ô đất khóa dạng **Công Trường 4 Trạng Thái** (*Đất Trống → Ghost Blueprint → Giàn Giáo + Công Nhân Đóng Búa → Pháo Giấy Hoàn Tất*).
- **Hệ Thống Thời Tiết Động (`WeatherSystem` + `WeatherOverlayView`):**
  - Luân chuyển liên kết chu kỳ Ngày–Đêm: **Nắng Đẹp → Mưa Rào / Giông Bão → Sau Mưa (Xe Bùn) → Nắng Đẹp**.
  - **Mưa Rào / Giông Bão:** Vũng nước có gợn sóng, tia mưa chéo, chớp giông; khách trú mưa tràn vào **Mini-Mart & Bàn Ghế** tăng doanh thu **x1.8–x2.2**, Gara sửa khẩn **x1.5**.
  - **Sau Mưa:** Cầu vồng nhẹ & xe dính bùn dày (`dirt_amount = 0.72`) đổ xô vào **Rửa Xe** với tần suất **>2x** và phí rửa **x2.2**.
- **Hệ Sinh Thái Trạm Xăng & 3 Loại Nhiên Liệu:**
  - Mở bán **Xăng RON 92**, **Xăng RON 95** và **Dầu Diesel** theo biến động giá thị trường.
  - 6 khu dịch vụ hoạt động đồng thời: **4 Trụ Bơm**, **Tạp Hóa & Siêu Thị Mini 24H** (cửa kính trượt cảm biến + 3 cấp bàn ghế ngoài trời + khách ngồi uống cà phê), **Bãi Đỗ Ô Tô 6 ô**, **Gara Vá Lốp & Thay Nhớt**, **Rửa Xe Tự Động**, **Trạm Sạc Điện EV** + **3 Lô Đất Mở Rộng Bản Đồ** (*Billboard, Bãi Xe Tải Nặng, Khu Nghỉ Tài Xế*).
- **Điểm Danh 7 Ngày, Nhiệm Vụ Hàng Ngày & 3 Mini-Game Tương Tác:**
  - **Lịch Điểm Danh 7 Ngày** (tiền tỉ lệ thu nhập, Boost x2, Huy Hiệu Vàng, Rương Ông Trùm Ngày 7) và **3 Nhiệm Vụ Hàng Ngày** tự reset mỗi 24h theo tiến độ trạm.
  - **3 Mini-Game** ngay trong bảng Bơm Tay (kèm lối tắt nhanh ở `BottomSheet`): **Bơm Tay Áp Suất**, **Siết Ốc Thay Lốp Gara (Tip x3)** và **Cân Bằng Sạc EV (Tip x3)**.
- **Endgame Vô Hạn — Prestige, Hợp Đồng B2B & Cửa Hàng Skin/Cúp Vàng:**
  - **Mở Rộng Thương Hiệu (Prestige):** Tái sinh nhận **Huy Hiệu Vàng** (`+10%` doanh thu/HH) & **Cây Kỹ Năng 3 Nhánh**.
  - **Hợp Đồng Cấp Nhiên Liệu B2B:** Mở khóa khi đủ **5/5 chi nhánh** (tự cộng tiến độ khi Offline) với **Đoàn Xe Bồn / Tiếp Liệu Sân Bay B2B** chạy vào trạm nối ống nạp trực quan.
  - **Cửa Hàng Skin & Tượng Đài Phá Đảo:** Tiêu Huy Hiệu Vàng mở **Mái Hoàng Kim / Cyber Neon / Năng Lượng Xanh**, **Đồng Phục Nhân Viên**, và **Cúp Vàng Ông Trùm** trưng trực tiếp trên sân trạm (+bonus doanh thu & tip vĩnh viễn).
- **Trải Nghiệm UI/UX Mượt Mà Trên Mobile Portrait:**
  - Lớp nền mờ tập trung `ModalBackdrop`, trượt đóng sheet mượt, `ToastBanner` thông báo không che nút thao tác, bộ đếm tiền trượt mượt + icon thời tiết pixel trên HUD, nút **Nhận Tất Cả** 1 chạm và dải sáng định vị trên `TabBar`.

---

## 2. Cách Mở Và Chạy Game

1. Mở **Godot 4.x** (khuyến nghị **4.7+**), chọn **Import** và trỏ tới `project.godot`.
2. Nhấn **F5** (Play) để chạy scene chính `res://scenes/main/Main.tscn`.
3. **Chạy Unit Tests (432 assertions, 10 suites — 100% pass):**
   - Trong Godot Editor: mở `res://tests/test_runner.tscn` và nhấn **F6**.
   - Qua CLI (headless):
     ```bash
     godot --headless --path . res://tests/test_runner.tscn
     ```
4. **Kiểm Tra Toàn Vẹn Dự Án & Tài Nguyên:**
   ```bash
   python tools/verify_project.py --strict-assets
   ```
5. **Mở Debug / QA Panel:** Nhấn phím **F12** (bản debug), chạm **5 lần** vào ô Tiền trên HUD, hoặc chạy với tham số `--debug-panel`.

---

## 3. Cấu Trúc Thư Mục

```text
res://
  assets/
    sprites/      # buildings, characters, vehicles, props, ui, fx (60-deg top-down pixel art)
    tilesets/     # world_ground_atlas.png & world_ground_tileset.tres (16x16 multi-variant terrain)
    audio/        # sfx/ (bơm, rửa xe, cờ lê, chuông cửa, mưa, búa) & music/ (chiptune .wav)
    fonts/        # pixel_vi.fnt + pixel_vi_bold.fnt (237 glyph đủ dấu tiếng Việt)
    ui/           # gas_empire_theme.tres (shared pixel-art theme)
    palettes/     # Master palette & shaders (palette_swap.gdshader)
  data/           # Toàn bộ cấu hình JSON data-driven:
                  # economy, stages, upgrades, vehicles, store/shelves, land/map_plots,
                  # contracts/b2b_contracts, cosmetics/skins, daily/daily_rewards,
                  # city/branches, events, rivals, staff, missions, localization (vi/en)
  scenes/
    main/         # Main.tscn, StationView.tscn
    entities/     # Vehicle, ParkingCar, GarageCar, CarWashCar, EVCar, Pedestrian, Worker, Pump, Tank...
    ui/           # HUD, BottomSheet, TabBar, MissionPanel, ManualPumpMinigame, PrestigePanel...
  scripts/
    core/         # EventBus, GameState, EconomyManager, SaveManager, TimeManager, AudioManager
    systems/      # Weather, Daily, Pump, VehicleSpawner, Parking, Garage, CarWash, EV,
                  # Pedestrian, Rival, Branch, Prestige, B2BContract, Offline, Mission...
    world/        # WorldBackgroundBuilder (5 bố cục map riêng biệt)
    entities/     # WeatherOverlayView, B2BConvoyView, TycoonTrophyView, StoreExpansionPlot,
                  # TruckParkTraffic, ConstructionSiteView...
    ui/           # Controllers giao diện, ToastBanner, ServiceMinigameCanvas & RevenueChartWidget
  tests/          # 10 bộ unit test tự viết — 432 assertions (test_runner.tscn)
  tools/          # Script Python sinh sprite/SFX/font/tileset & verify_project.py
  docs/           # SCENE_LAYOUT.md, ART_BIBLE.md, GAME_DESIGN.md, BALANCING.md, screenshots/
```

---

## 4. Hướng Dẫn Export Android (APK / AAB)

Project đã cấu hình sẵn 2 preset trong `export_presets.cfg`: **Android Debug APK** và **Android Release AAB**.

1. Cài **OpenJDK 17** và **Android SDK** (SDK 34 + Build-Tools + Platform-Tools).
2. Trong Godot: `Editor -> Editor Settings -> Export -> Android`, trỏ đường dẫn Android SDK và tạo Debug Keystore (`debug.keystore`).
3. Tải Export Templates tương ứng phiên bản Godot qua `Editor -> Manage Export Templates`.
4. Vào `Project -> Export`:
   - **Build APK test:** Chọn preset `Android Debug APK` → `Export Project` → xuất ra `build/GasEmpire_debug.apk`.
   - **Build AAB lên Google Play:** Chọn preset `Android Release AAB` → cài Android Build Template (`Project -> Install Android Build Template`), nhập Release Keystore → xuất ra `build/GasEmpire_release.aab`.

---

## 5. Công Cụ Phát Triển (`tools/`)

- `python tools/verify_project.py --strict-assets` — Kiểm tra toàn vẹn JSON, bản dịch `vi.json`/`en.json`, 100% ký tự font Việt, đường dẫn scene và script.
- `python tools/generate_world_redesign_assets.py` — Tái sinh tileset mặt đất 16×16 và bộ prop bối cảnh 7 tầng.
- `python tools/generate_map_land_assets.py` & `generate_truck_park_live_assets.py` — Tái sinh sprite 3 lô đất bản đồ & xe tải container.
- `python tools/generate_ambient_foley_sfx.py` — Tái sinh SFX môi trường (mưa, rửa xe, gara, chuông cửa).
- `python tools/generate_font.py` — Tái sinh BMFont tiếng Việt (`assets/fonts/pixel_vi.fnt`).
