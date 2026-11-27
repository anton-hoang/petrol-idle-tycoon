# Đặc tả Asset Pixel Art — Gas Empire: Idle Tycoon

Tài liệu này mô tả chuẩn kỹ thuật cho toàn bộ sprite placeholder trong `res://assets/` để họa sĩ có thể vẽ đè/thay thế trực tiếp mà **không cần sửa bất kỳ dòng code nào**.

## 1. Quy chuẩn chung
- **Độ phân giải gốc màn hình:** `320x180` (pixel-perfect, texture filter = `Nearest`).
- **Quy ước đặt tên bắt buộc:** `<loai>_<ten>_<frame>.png` (ví dụ: `vehicle_motorbike_0.png`, `char_attendant_pump_1.png`).
- **Bảng màu Giai đoạn 1 (32 màu):**
  - Swatch PNG: `assets/palettes/stage1.png`
  - GIMP / Aseprite Palette: `assets/palettes/stage1.gpl`
  - Tông chủ đạo: nâu đất làng quê, xanh lá lúa, vàng nắng ấm.
- **Shader Palette Swap (đổi màu xe):**
  - File shader: `assets/shaders/palette_swap.gdshader`
  - Để xe tự đổi nhiều biến thể màu từ `data/vehicles/vehicles.json`, họa sĩ vẽ phần sơn thân xe bằng 2 màu gốc (key colors):
	- Màu chính (Primary): `#c93a3a`
	- Màu bóng (Shade): `#8a2222`
  - Mọi chi tiết không muốn đổi màu (lốp, kính, đèn, biển taxi) dùng các màu khác trong bảng 32 màu.

---

## 2. Danh mục Sprite chi tiết

### 2.1. Xe cộ (`assets/sprites/vehicles/`)
| Loại xe | Tên file | Kích thước (px) | Số frame | Ghi chú |
|---|---|---:|---:|---|
| Xe máy | `vehicle_motorbike_0.png`, `_1.png` | 24×18 | 2 | Nhún động cơ + quay bánh |
| Xe ba gác | `vehicle_threewheeler_0.png`, `_1.png` | 32×22 | 2 | Thùng hàng + cabin trước |
| Taxi | `vehicle_taxi_0.png`, `_1.png` | 38×20 | 2 | Có đèn nóc taxi & sọc caro |
| Xe tải nhỏ | `vehicle_truck_0.png`, `_1.png` | 48×26 | 2 | Thùng trắng + cabin đổi màu |
| Xe VIP | `vehicle_vip_0.png`, `_1.png` | 44×20 | 2 | Sedan sang trọng viền vàng |
| Xe bồn tiếp xăng | `vehicle_tanker_0.png`, `_1.png` | 56×28 | 2 | Bồn trụ trắng + sọc hổ phách |

### 2.2. Nhân vật (`assets/sprites/characters/`) — Chuẩn `16x24` px
| Nhân vật | Trạng thái | Tên file | Số frame |
|---|---|---|---:|
| Nhân viên bơm xăng | Đứng (idle) | `char_attendant_idle_0.png` | 1 |
| Nhân viên bơm xăng | Đi (walk) | `char_attendant_walk_0.png`, `_1.png` | 2 |
| Nhân viên bơm xăng | Bơm xăng (pump) | `char_attendant_pump_0.png`, `_1.png` | 2 |
| Nhân viên bơm xăng | Ăn mừng (celebrate) | `char_attendant_celebrate_0.png`, `_1.png` | 2 |
| Thu ngân | Đứng / Ăn mừng | `char_cashier_idle_0.png`, `char_cashier_celebrate_0.png` | 2 |
| Quản lý | Đứng / Đi | `char_manager_idle_0.png`, `char_manager_walk_0.png`, `_1.png` | 3 |

### 2.3. Công trình & Môi trường (`assets/sprites/buildings/`)
| Thành phần | Tên file | Kích thước (px) | Số frame / Cấp |
|---|---|---:|---:|
| Tile đường / cỏ / lúa | `bld_tile_road_0.png`, `bld_tile_grass_0.png`, `bld_tile_paddy_0.png` | 16×16 | 1 |
| Trụ bơm xăng | `bld_pump_0.png` (nghỉ), `bld_pump_1.png` (đang bơm) | 18×28 | 2 |
| Ánh sáng đèn trụ bơm | `bld_pump_lamp_0.png` | 24×24 | 1 (additive ban đêm) |
| Bồn xăng cắt ngang | `bld_tank_frame_0.png` | 44×26 | 1 (vùng trong suốt 5..38, 7..20 cho mực xăng) |
| Mái che 3 cấp | `bld_canopy_0.png`, `_1.png`, `_2.png` | 164×36 | 3 cấp nâng cấp |
| Cửa hàng tạp hóa 2 cấp | `bld_store_0.png`, `_1.png` | 52×38 | 2 cấp nâng cấp |
| Biển hiệu & đèn 3 cấp | `bld_sign_0.png`, `_1.png`, `_2.png` | 20×44 | 3 cấp nâng cấp |
| Cây dừa | `bld_tree_coconut_0.png` | 24×38 | 1 |
| Núi xa / Ruộng lúa xa | `bld_mountain_0.png` (160×44), `bld_paddy_strip_0.png` (160×22) | Lặp ngang | 1 |

### 2.4. UI & FX (`assets/sprites/ui/`, `assets/sprites/fx/`)
- **Panel 9-slice (`24x24` px, margin 4px):** `ui_panel_9slice_0.png`, `ui_panel_dark_0.png`.
- **Nút bấm 9-slice (`24x20` px, viền 2px, bóng cứng):** `ui_btn_normal_0.png`, `ui_btn_pressed_0.png`, `ui_btn_disabled_0.png`, `ui_btn_gold_0.png`, `ui_btn_red_0.png`.
- **Icon 16×16 (`ui_icon_<ten>_0.png`):** `coin`, `fuel`, `badge`, `pump`, `speed`, `tank`, `tanker`, `sign`, `canopy`, `worker`, `cashier`, `manager`, `store`, `settings`, `mission`, `hand`, `event_oil`, `event_rain`, `event_vip`, `event_inspector`, `event_empty`.
- **FX:** `fx_coin_0..1.png` (8×8), `fx_drop_0.png` (6×6), `fx_angry_0.png` (10×10), `fx_vip_star_0.png` (10×10), `fx_cash_bag_0.png` (12×12), `fx_rain_0.png` (2×6).

## 3. Font & Âm thanh
- **Font:** `assets/fonts/pixel_vi.fnt` + `assets/fonts/pixel_vi.png` (BMFont bitmap 5×7/6×12 đầy đủ dấu tiếng Việt).
- **Âm thanh (`assets/audio/`):** File `.wav` 22050Hz 16-bit mono chiptune sinh tự động bằng `tools/generate_audio.py` (không dính bản quyền), có thể thay bằng file `.wav` hoặc `.ogg` cùng tên.
