# ART BIBLE — Gas Empire: Idle Tycoon ("Xăng Đại Gia")

Tài liệu chuẩn mực mỹ thuật cho toàn bộ dự án, lấy cảm hứng từ phong cách **pixel art 2D góc nhìn 3/4 top-down ấm áp, đông đúc, đậm chất Việt Nam** (tham chiếu *Strixel: Phồn Hoa Mỹ Vị* & *Stardew Valley*).

---

## 1. Thông số Kỹ thuật Cốt lõi
- **Độ phân giải gốc:** `480x270` (16:9).
  - Scale chính xác **x4** trên màn hình `1920x1080`.
  - Stretch mode: `viewport`, Aspect: `keep`, Scale mode: `fractional` (khít `1280x720` x2.67 và tự động nguyên x4 tại `1920x1080`).
- **Lọc ảnh:** `Nearest` toàn project, tắt Mipmap, bật `snap_2d_transforms_to_pixel` và `snap_2d_vertices_to_pixel`.
- **Lưới chuẩn:** Tile `16x16` px.
- **Kích thước thực thể:**
  - Nhân vật chibi: `16x32` px (tỉ lệ đầu to ~11×11, thân gọn ~8×9, chân ngắn ~6px).
  - Xe máy: `32x20` px | Xe ba gác: `44x26` px | Taxi: `54x28` px | Xe VIP: `60x28` px | Xe tải nhỏ: `80x36` px | Xe bồn: `84x38` px.
  - Biểu cảm nổi: `12x12` px | Icon UI: `16x16` & `24x24` px.
- **Y-Sort bắt buộc:** Mọi vật thể/xe/nhân vật/đạo cụ trong `YSortWorld` đặt gốc tọa độ `(0, 0)` tại **điểm tiếp đất giữa chân/bánh xe** (`pivot_y_offset` chỉnh được trong `.tres`).

---

## 2. Master Palette 48 Màu
- File nguồn: [assets/palettes/master.png](../assets/palettes/master.png) và [assets/palettes/master.gpl](../assets/palettes/master.gpl).
- Cấu trúc 8 nhóm × 6 sắc độ:
  1. **Nâu đất & sân trạm:** `#24171d` → `#422a24` → `#664432` → `#875e42` → `#ad7f58` → `#d4ab7d`
  2. **Xám tường nứt & đường nhựa:** `#2c252b` → `#463f47` → `#665d63` → `#8a7e7d` → `#b0a198` → `#d6c7b8`
  3. **Tím trời hoàng hôn → đêm:** `#1d1630` → `#33234a` → `#523663` → `#784c75` → `#ab6a7c` → `#de9478`
  4. **Vàng–cam đèn & biển LED:** `#75391c` → `#ad5c21` → `#db8a27` → `#f2ba3d` → `#ffe066` → `#fff6bd`
  5. **Đỏ lồng đèn & UI nâu-đỏ:** `#3b171e` → `#632429` → `#8f322f` → `#bf3f34` → `#e3644b` → `#f7e7c6`
  6. **Xanh lá cây & ruộng lúa:** `#1c3329` → `#2e5436` → `#49783e` → `#6da147` → `#9ac456` → `#60c99a`
  7. **Da & tóc nhân vật:** `#362026` → `#613c32` → `#996548` → `#c98b65` → `#e6ae85` → `#fad0ad`
  8. **Màu xe & trang phục (gồm key swap):** `#213459`, `#365f96`, `#5c97cc`, `#a6dbe6`, Key 1 `#c74242`, Key 2 `#85262c`.
- **Sub-palette Giai đoạn 2 (Thị trấn):** [assets/palettes/stage2_town.png](../assets/palettes/stage2_town.png) + [stage2_town.gpl](../assets/palettes/stage2_town.gpl).

---

## 3. Quy tắc Ánh sáng, Bóng đổ & Outline
1. **Selective Outline (KHÔNG dùng `#000000`):**
   - Viền ngoài ưu tiên **nâu espresso `#24171d`**, **nâu tóc `#362026`**, hoặc màu tối hơn 2 bậc so với vùng tiếp giáp.
   - Viền cạnh đón sáng (trên-trái) có thể làm sáng nhẹ để tạo cảm giác ấm áp, mềm mại.
2. **Hướng nguồn sáng chính:** Từ **trên-trái xuống dưới-phải**.
   - Cạnh trên & trái nhận highlight vàng kem (`#fff6bd` / `#f7e7c6`).
   - Bóng đổ khối cứng dồn về cạnh dưới-phải.
   - Dưới mọi xe, nhân vật và đạo cụ đứng có **elip bóng mềm** màu `rgba(36, 23, 29, 0.36)` lệch nhẹ `(+2, +1)` px.
3. **Quy tắc Dithering bầu trời:**
   - Dùng ma trận **Bayer 4×4** chuyển sắc mượt giữa các tầng màu nhóm `03_Dusk_Sky` (không dùng gradient blur mượt).
   - Sao ban đêm & hoàng hôn là dấu cộng `+` kích thước `3x3` và `5x5` px màu `#fff6bd` / `#ffe066` nhấp nháy theo pha sin.
4. **Ánh sáng ấm ban đêm (Additive Glow):**
   - Mọi đèn đường, trụ bơm, lồng đèn đỏ, dây đèn quán cà phê và biển LED dùng lớp overlay `CanvasItemMaterial (blend_mode = ADD)` màu vàng cam (`#f2ba3d` / `#e3644b`) độ mờ thấp `0.25–0.45`, tăng dần từ Hoàng hôn sang Đêm.

---

## 4. Chu kỳ Ngày Đêm (4 Mốc — 4 phút/chu kỳ)
- **Sáng (`0.00–0.28`):** Ánh sáng trung tính ấm nhẹ, trời xanh nhạt pha hồng.
- **Trưa (`0.28–0.55`):** Sáng rực rõ nét, bóng đổ ngắn gọn.
- **Hoàng hôn (`0.55–0.78`, mặc định khi khởi động):** Tint cam-tím ấm áp, trời dithering hoàng hôn, đèn bắt đầu bật sáng.
- **Đêm (`0.78–1.00`):** Tint xanh-tím dịu (`CanvasModulate`), đèn trụ bơm/lồng đèn/dây đèn bật tối đa kèm glow, sao & đom đóm bay.

---

## 5. Phong cách UI Pixel Ấm
- **Panel 9-slice:** Nền nâu đỏ `#632429` / cam đất `#8f322f`, viền sáng vàng kem `#f7e7c6`, viền ngoài 2px `#24171d`, bóng đổ cứng góc dưới-phải.
- **Tiêu đề ruy băng đỏ:** Banner ruy băng màu `#bf3f34` với 2 đuôi gập `#632429` và chữ trắng/vàng kem có bóng cứng.
- **Nút bấm:** Viền 2px, lún xuống 2px khi nhấn; xanh lá `#49783e` khi mua được, xám `#665d63` khi thiếu tiền, vàng `#f2ba3d` cho Prestige/nút đặc biệt.
- **Font chuẩn:** `res://assets/fonts/pixel_vi.fnt` (BMFont 6×9 / lineHeight 13px, 233 ký tự đầy đủ ASCII + tiếng Việt, đặt làm `gui/theme/custom_font` toàn project).

---

## 6. Quy ước Đặt tên & Cấu trúc `.tres`
- File rời / spritesheet: `<loai>_<ten>_<trangthai>_<frame>.png` (ví dụ `vehicle_bike_run_01.png`, `char_attendant_pump_01.png`) kèm file `.json` mô tả frame nếu là spritesheet.
- Tỉ lệ, offset, pivot Y-sort và bóng elip lưu trong Resource `SpriteVisualData` (`res://data/visuals/*.tres`).
- Tài liệu tham chiếu concept: `docs/concept_stage1_dusk.jpg`.
