# Game Design Document — Gas Empire: Idle Tycoon ("Xăng Đại Gia")

## 1. Tổng quan
- **Thể loại:** Idle Tycoon / Simulation Mobile.
- **Đồ họa:** Pixel art 2D, độ phân giải gốc `320x180`, góc nhìn side-view cắt ngang (cutaway diorama), bảng màu 32 màu ấm áp làng quê Việt Nam ở Giai đoạn 1.
- **Tầm nhìn:** Từ cây xăng làng nhỏ (Giai đoạn 1) mở rộng lên Trạm quốc lộ, Trạm cao tốc, Trung tâm Logistics dầu khí, và cuối cùng là Đế chế Năng lượng Xanh toàn cầu (Giai đoạn 5).

## 2. Vòng lặp cốt lõi (Core Loop)
1. **Xe vào trạm:** `VehicleSpawner` (ObjectPool) sinh 5 loại xe theo trọng số (`vehicles.json`) → xếp hàng đợi trên làn trái.
2. **Tiếp nhận trụ bơm:** `PumpSystem` phân bổ xe đầu hàng vào trụ trống (`1..4` trụ mở khóa dần).
3. **Đổ xăng:** Trụ tiêu thụ xăng từ bồn chứa (`Tank`), hiển thị đồng hồ lít số nhảy và hạt xăng. Người chơi có thể chạm vào trụ để bơm nhanh hơn khi chưa có nhân viên.
4. **Thu tiền:** Khi bơm xong, nếu đã thuê **Thu ngân**, tiền tự động bay về HUD. Nếu chưa có Thu ngân, túi tiền nhấp nháy chờ chạm thu 100% (tự thu 75% sau 10s để tránh kẹt game).
5. **Nhập hàng:** Khi bồn dưới 25%, **Xe bồn** tự động chạy vào bổ sung xăng và trừ chi phí nhập sỉ. Nếu bồn cạn 0 L, kích hoạt sự kiện **Hết xăng** cho phép **Nhập khẩn cấp**.
6. **Tái đầu tư & Tự động hóa:** Dùng tiền mua 10 nâng cấp dữ liệu hóa (mỗi nâng cấp đều thay đổi hình ảnh trực tiếp trên diorama).

## 3. Hệ thống Autoload & Giao tiếp
| Singleton | Trách nhiệm |
|---|---|
| `EventBus` | Trung tâm signal toàn cục, tách rời hoàn toàn giữa các hệ thống |
| `Localization` | Nạp `vi.json` / `en.json`, tự nhận diện ngôn ngữ OS, đổi ngôn ngữ trực tiếp |
| `GameState` | Nguồn chân lý duy nhất cho tài nguyên phiên, meta, thống kê và cài đặt |
| `EconomyManager` | Nạp cấu hình JSON và tính toán toàn bộ công thức kinh tế / bulk buy / offline / prestige |
| `SaveManager` | Lưu JSON nguyên tử (`user://save.json`), duy trì bản sao `.bak`, tự phục hồi khi lỗi, versioning & `migrate()` |
| `AudioManager` | Pool 8 kênh SFX + nhạc nền lặp, lưu âm lượng & mute riêng |

## 4. Hệ thống Meta
- **Offline Progress (`OfflineSystem`):** Yêu cầu mở khóa **Quản lý**. Thu nhập = `income_per_sec * min(away_sec, max_hours * 3600) * 50%`. Giới hạn mặc định **8 giờ** (tăng tối đa +8h qua kỹ năng *Ca Trực Đêm*). Chống gian lận lùi giờ bằng `TimeManager.compute_safe_elapsed_seconds`.
- **Sự kiện ngẫu nhiên (`EventSystem`):**
  - *Khủng hoảng dầu* (2 phút): giá xăng +50%, chi phí nhập x2, tint nóng.
  - *Mưa rào* (90 giây): hiệu ứng hạt mưa, xe máy giảm còn 35%, taxi tăng 260%.
  - *Khách VIP* (30 giây): triệu hồi ngay xe VIP, chạm để nhận thưởng nóng.
  - *Thanh tra* (18 giây): bấm nhanh nút Xử lý hoặc bị phạt tiền (có thể hồi sinh/hoàn tiền bằng quảng cáo mock).
  - *Hết xăng*: kích hoạt khi bồn về 0 L, cho phép bấm Nhập khẩn cấp (có cơ chế cứu trợ khi tiền = 0 tránh soft-lock).
- **Mini-game "Bơm tay" (`ManualPumpMinigame`):** Chạm giữ để tăng áp suất, thả đúng vùng xanh (65–85%) nhận thưởng tức thì (cooldown 12s). Hoàn toàn tùy chọn.
- **Prestige — Mở rộng thương hiệu (`PrestigeSystem`):**
  - Mở khóa ở `1,000,000$` doanh thu phiên.
  - Huy hiệu Vàng = `floor(sqrt(run_revenue / 1,000,000)) * badge_skill_mult`.
  - Mỗi Huy hiệu tăng **+10% thu nhập vĩnh viễn** (cộng dồn).
  - Cây kỹ năng 3 nhánh × 4 nút (12 nút): **Giá Rẻ**, **Cao Cấp**, **Năng Lượng Xanh**.
- **Nhiệm vụ & Thành tựu (`MissionSystem`):** 7 nhiệm vụ tân thủ dẫn dắt tiến trình + 5 thành tựu dài hạn thưởng tiền/huy hiệu.
- **Monetization Mock (`AdService` / `IAPService`):** Giao diện trừu tượng + bản giả lập 2 giây gắn vào 3 điểm: x2 Offline, x2 Thu nhập 30 phút, và Hồi sinh sự kiện Thanh tra.
