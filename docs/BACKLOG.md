# Backlog — Mở Rộng Giai Đoạn 2–5 & Tích Hợp Production SDK

## 1. Nội dung Giai đoạn 2 đến 5 (Thêm qua JSON + Asset)
Kiến trúc hiện tại nạp giai đoạn qua `data/stages/stage_<n>.json`. Các bước tiếp theo:
- **Giai đoạn 2 — Trạm Quốc Lộ (`stage_2.json`):**
  - Mở tối đa 6 trụ bơm, thêm xe Khách 45 chỗ & xe Container (40–60 L), thêm dịch vụ Rửa Xe.
  - Bảng màu mới `stage2.png` (tông nhựa đường, hoàng hôn đô thị).
- **Giai đoạn 3 — Trạm Dừng Nghỉ Cao Tốc (`stage_3.json`):**
  - Thêm chuỗi Cà phê / Nhà hàng trạm dừng, trạm bơm đôi tốc độ cao, sự kiện "Kẹt xe lễ Tết" (lưu lượng x3).
- **Giai đoạn 4 — Tổ Hợp Dầu Khí & Hybrid (`stage_4.json`):**
  - Bổ sung trạm sạc điện AC/DC song song trụ xăng, xe Hybrid, kỹ năng chuyển đổi nhiên liệu.
- **Giai đoạn 5 — Đế Chế Năng Lượng Xanh (`stage_5.json`):**
  - Thay trụ xăng bằng trụ sạc siêu tốc & trạm Hydro, mái pin mặt trời sản sinh năng lượng sạch, xe bay / xe tự lái, bảng màu tương lai xanh ngọc.
- **Màn hình bản đồ chuyển giai đoạn (Stage Selector):** Cho phép mở khóa & chuyển qua lại giữa các giai đoạn khi đạt mốc doanh thu hoặc Huy hiệu Vàng.

## 2. Nghệ thuật & Âm thanh Production
- Thay toàn bộ sprite placeholder theo bảng thông số trong `assets/README.md` (giữ nguyên tên file và 2 màu khóa `#c93a3a` / `#8a2222` cho palette swap).
- Bổ sung hiệu ứng thời tiết phong phú hơn (mây trôi parallax, đèn pha xe bật sáng vào ban đêm, hiệu ứng pháo hoa khi Prestige).
- Nâng cấp nhạc nền chiptune riêng cho từng giai đoạn và nhạc chuyển cảnh êm ái khi đêm xuống.

## 3. Tích hợp SDK thật (Thay thế Mock)
- **AdMob (`AdMobAdService extends AdService`):**
  - Cài plugin Godot AdMob cho Android/iOS.
  - Kế thừa `AdService` và thay node `MockAdService` trong `Main.tscn` bằng `AdMobAdService` (không cần sửa bất kỳ script UI hay hệ thống game nào).
  - Bổ sung xử lý mất mạng, tải trước quảng cáo (`preload`), và tần suất giới hạn (frequency cap).
- **Google Play Billing / StoreKit (`StoreIAPService extends IAPService`):**
  - Kế thừa `IAPService`, kết nối SKU thật (`starter_pack`, `no_ads_vip`, `badge_bundle`) + xác thực biên lai và nút Restore Purchases.
- **Cloud Save & Anti-Cheat nâng cao:**
  - Tích hợp Google Play Games Services / Game Center Cloud Save, dùng thời gian máy chủ (NTP/HTTPS server time) để chống chỉnh đồng hồ hệ thống tiến tới.
- **Analytics & Crash Reporting:**
  - Gắn Firebase Analytics theo dõi các funnel sự kiện từ `EventBus`: `first_upgrade_time`, `manager_unlock_time`, `first_prestige_time`, `ad_watched_placement`, `retention_d1_d7`.
