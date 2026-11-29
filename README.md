# Gas Empire: Idle Tycoon ("Xăng Đại Gia")

Game mobile **idle tycoon 2D pixel art** màn hình dọc (`9:16`–`9:20`) góc nhìn **60° top-down** xây dựng trên **Godot 4.7+** (GDScript static typing, `GL Compatibility`). Người chơi xây dựng từ một **Cây Xăng Làng Quê** nhỏ phát triển thành **Đế Chế Năng Lượng 5 Khu Vực** với hệ sinh thái dịch vụ trọn vẹn, đối thủ cạnh tranh trực tiếp bên kia đường và **Hợp Đồng Cấp Nhiên Liệu B2B Endgame**.

---

## Hình Ảnh Minh Họa (In-Game Screenshots)

### 5 Bản Đồ Chi Nhánh — 5 Bố Cục Thế Giới Riêng Biệt
| 1. Làng Quê (`branch_village`) | 2. Thị Trấn (`branch_town`) | 3. Quốc Lộ 1A (`branch_highway`) |
| :---: | :---: | :---: |
| ![Làng Quê](docs/screenshots/01_world_village.png) | ![Thị Trấn](docs/screenshots/02_map_town.png) | ![Quốc Lộ 1A](docs/screenshots/03_map_highway.png) |
| *Kênh nước, cầu gỗ, ruộng lúa gợn sóng, cổng làng & ao sen* | *Phố chợ gạch, 4 sạp bạt sọc, nhà phố & đài phun nước* | *Cao tốc 2 làn có xe chạy ngang, biển QL1A, rào phản quang & kho vận* |

| 4. Trung Tâm (`branch_downtown`) | 5. Cảng Xanh (`branch_ecoport`) | Không Khí Ban Đêm & Đèn Neon |
| :---: | :---: | :---: |
| ![Trung Tâm](docs/screenshots/04_map_downtown.png) | ![Cảng Xanh](docs/screenshots/05_map_ecoport.png) | ![Ban Đêm](docs/screenshots/10_night_neon.png) |
| *Cao ốc kính sáng đèn, công viên trung tâm & quảng trường đá* | *Tua-bin điện gió quay, tàu container, cẩu cảng & pin mặt trời* | *Đèn pha ô tô, đèn hậu đỏ & biển neon 24H rực sáng về đêm* |

### Các Tính Năng Nổi Bật
| Siêu Thị Mini 24H (Cửa Trượt + Bàn Ghế Ngồi) | Bãi Đỗ Ô Tô 6 Ô & Bãi Xe Tải Nặng | Hợp Đồng B2B Endgame (5/5 Chi Nhánh) | Báo Cáo Doanh Thu & Đất Bản Đồ |
| :---: | :---: | :---: | :---: |
| ![Mini-Mart & Seating](docs/screenshots/06_minimart_seating.png) | ![Truck & Car Park](docs/screenshots/07_truck_parking_aligned.png) | ![B2B Contracts](docs/screenshots/08_b2b_contracts.png) | ![Finance Chart](docs/screenshots/09_finance_chart.png) |
| *Cửa kính cảm biến trượt mở, 3 cấp bàn ghế & khách ngồi nhấp cà phê đá* | *6 ô đỗ ô tô thẳng vạch & bãi riêng chỉ cho xe tải container vào đậu* | *Cấp xăng/dầu quy mô lớn cho Hãng Taxi, Container, Hàng Không lấy Huy Hiệu Vàng* | *Biểu đồ tỷ trọng 8 nguồn thu & quản lý 3 lô đất bản đồ* |

---

## 1. Tính Năng Chính

- **Bối Cảnh Dọc 7 Tầng (`TileMapLayer` + 5 Map Riêng Biệt):**
  - Chuyển đổi tức thì toàn bộ địa hình, kiến trúc và bầu trời giữa **Làng Quê → Thị Trấn → Quốc Lộ 1A → Trung Tâm → Cảng Xanh**.
  - Ô đất khóa dạng **Công Trường 4 Trạng Thái** (*Đất Trống → Bản Vẽ Ghost Blueprint khi đủ tiền → Giàn Giáo + Công Nhân Đóng Búa → Pháo Giấy Hoàn Tất*).
  - Xe chạy nền 2 chiều trên đại lộ, cây đung đưa theo gió/mưa, chu kỳ Ngày–Đêm kèm đèn pha và âm thanh môi trường (*tiếng mưa, xịt nước rửa xe, cờ lê gara, chuông cửa tạp hóa*).
- **Hệ Sinh Thái Trạm Xăng & 3 Loại Nhiên Liệu:**
  - Mở bán **Xăng RON 92**, **Xăng RON 95** và **Dầu Diesel** với biến động giá thị trường & biên lợi nhuận riêng.
  - 6 khu dịch vụ hoạt động đồng thời: **4 Trụ Bơm**, **Tạp Hóa & Siêu Thị Mini 24H** (cửa kính trượt tự động + nâng cấp 3 cấp bàn ghế cho khách ngồi uống cà phê), **Bãi Đỗ Ô Tô 6 ô**, **Gara Vá Lốp & Thay Nhớt**, **Rửa Xe Tự Động**, **Trạm Sạc Điện EV**.
  - **3 Lô Đất Mở Rộng Bản Đồ:** *Billboard Ven Đại Lộ*, *Bãi Đỗ Xe Tải Đường Dài* (chỉ dành cho xe tải nặng), và *Khu Nghỉ Tài Xế* (có lối đi nối liền & khách ghé nghỉ).
- **Cạnh Tranh Đối Thủ & Độ Nổi Tiếng:**
  - Cây xăng đối thủ đối diện đại lộ với cơ chế định giá `±15%`, khuyến mãi `-10% / -20%`, hút xe đối thủ quay đầu sang trạm mình, giành thị phần và **Thâu Tóm 100%** ở giai đoạn cuối.
- **Endgame Vô Hạn — Prestige & Hợp Đồng B2B:**
  - **Mở Rộng Thương Hiệu (Prestige):** Tái sinh lấy **Huy Hiệu Vàng** (`+10%` doanh thu/huy hiệu) và nâng **Cây Kỹ Năng 3 Nhánh** (*Bình Dân, Cao Cấp, Xanh Sạch*).
  - **Hợp Đồng Cấp Nhiên Liệu B2B:** Mở khóa khi sở hữu đủ **5/5 chi nhánh** — đầu tư tiền dư cung ứng hàng nghìn đến hàng triệu lít nhiên liệu cho **Hãng Taxi Đô Thị**, **Đội Xe Container Quốc Lộ** và **Hãng Hàng Không Quốc Tế** để nhận Huy Hiệu Vàng, lập Kỷ Lục cung ứng và leo 5 Hạng Đế Chế (`+15%` → `+100%` doanh thu toàn cầu vĩnh viễn).

---

## 2. Cách Mở Và Chạy Game

1. Mở **Godot 4.x** (khuyến nghị **4.7+**), chọn **Import** và trỏ tới `project.godot`.
2. Nhấn **F5** (Play) để chạy scene chính `res://scenes/main/Main.tscn`.
3. **Chạy Unit Tests (360+ assertions):**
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
    palettes/     # Master palette & shaders (palette_swap.gdshader)
  data/           # Toàn bộ cấu hình JSON data-driven:
                  # economy, stages, upgrades, vehicles, store/shelves, land/map_plots,
                  # contracts/b2b_contracts, city/branches, rivals, staff, missions, localization (vi/en)
  scenes/
    main/         # Main.tscn, StationView.tscn
    entities/     # Vehicle, ParkingCar, GarageCar, CarWashCar, EVCar, Pedestrian, Worker, Pump, Tank...
    ui/           # HUD, BottomSheet, TabBar, StorePanel, CityMapPanel, RivalPanel, FinanceReportPanel, PrestigePanel...
  scripts/
    core/         # EventBus, GameState, EconomyManager, SaveManager, TimeManager, AudioManager
    systems/      # Pump, VehicleSpawner, Parking, Garage, CarWash, EV, Pedestrian, Rival, Branch, Prestige, B2BContract, Mission...
    world/        # WorldBackgroundBuilder (5 bố cục map riêng biệt)
    entities/     # Logic thực thể, StoreExpansionPlot (cửa trượt + bàn ghế), TruckParkTraffic, ConstructionSiteView...
    ui/           # Controllers giao diện & RevenueChartWidget
  tests/          # 10 bộ unit test tự viết (test_runner.tscn)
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
