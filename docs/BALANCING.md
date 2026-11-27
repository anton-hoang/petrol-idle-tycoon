# Tài Liệu Cân Bằng Kinh Tế (Balancing Guide)

Toàn bộ hằng số cân bằng được lưu trong `res://data/economy.json`, `res://data/stages/stage_1.json`, `res://data/upgrades/upgrades.json`, và `res://data/vehicles/vehicles.json`.

---

## 1. Công thức cốt lõi

### 1.1. Chi phí nâng cấp & Mua nhiều cấp (`O(1)`)
- Chi phí cấp thứ $n$ (tính từ số cấp đã mua sau cấp khởi đầu):
  $$\text{cost}(n) = \text{base\_cost} \times \text{growth\_rate}^{n} \times (1 - \text{discount})$$
- Tổng chi phí mua $k$ cấp cùng lúc (`x1 / x10 / x100 / MAX`) dùng tổng cấp số nhân:
  $$\text{bulk\_cost}(n, k) = \text{cost}(n) \times \frac{r^{k} - 1}{r - 1}$$
- Số cấp tối đa mua được (`MAX`) với số tiền $M$:
  $$k_{\max} = \left\lfloor \frac{\ln\left(\frac{M (r - 1)}{\text{cost}(n)} + 1\right)}{\ln(r)} \right\rfloor$$

### 1.2. Thu nhập mỗi lượt xe
$$\text{income} = \text{liters} \times P_{\text{eff}} \times (\text{price\_mult} + \text{tip} \times M_{\text{tip}}) \times M_{\text{global}} + \text{store\_income}$$
Trong đó:
- $P_{\text{eff}} = P_{\text{base}} \times M_{\text{market}} \times M_{\text{event}}$ (với $P_{\text{base}} = \$5.0/\text{L}$, $M_{\text{market}} \in [0.80, 1.20]$).
- $M_{\text{global}} = (1 + 0.10 \times \text{badges}) \times (1 + S_{\text{green}}) \times M_{\text{cashier}} \times M_{\text{manager}} \times M_{\text{ad2x}}$.

### 1.3. Offline & Prestige
- **Offline:** $\text{offline} = \text{avg\_income\_per\_sec} \times \min(\Delta t, H_{\max} \times 3600) \times 0.50$ (chỉ cộng khi `manager >= 1` và $\Delta t \ge 60\text{s}$).
- **Prestige:** $\text{badges} = \left\lfloor \sqrt{\frac{\text{run\_revenue}}{1{,}000{,}000}} \right\rfloor \times (1 + S_{\text{ev}})$.

---

## 2. Bảng thông số Nâng cấp (Giai đoạn 1)
| ID | Tên | Giá gốc | Hệ số tăng | Cấp đầu / Tối đa | Hiệu ứng / cấp |
|---|---|---:|---:|---:|---|
| `pump_count` | Trụ Bơm | \$220 | 4.50 | 1 / 4 | +1 trụ bơm trên diorama |
| `pump_speed` | Tốc Độ Bơm | \$60 | 1.18 | 0 / 100 | +12% tốc độ bơm |
| `tank_capacity` | Dung Tích Bồn | \$70 | 1.18 | 0 / 80 | +45 L dung tích |
| `fuel_supply` | Xe Bồn Nhập Hàng | \$95 | 1.18 | 1 / 50 | +12% tốc độ & +3% lượng nhập |
| `signage_lights` | Biển Hiệu & Đèn | \$75 | 1.18 | 0 / 80 | +10% tần suất xe đến |
| `canopy` | Mái Che | \$85 | 1.18 | 0 / 50 | +15% độ kiên nhẫn khách |
| `attendants` | Nhân Viên Bơm | \$140 | 1.22 | 0 / 80 | Tự bơm + 14% tốc độ bơm |
| `cashier` | Thu Ngân | \$260 | 1.24 | 0 / 50 | Tự thu tiền + 8% doanh thu |
| `manager` | Quản Lý | \$450 | 1.28 | 0 / 40 | Mở Offline + 9% doanh thu |
| `convenience_store` | Tạp Hóa | \$950 | 1.24 | 0 / 100 | +\$6 doanh thu phụ / xe |

---

## 3. Bảng thông số Xe (Giai đoạn 1)
| Loại xe | Lít | Thời gian bơm gốc | Hệ số giá | Tip | Trọng số | Kiên nhẫn |
|---|---:|---:|---:|---:|---:|---:|
| Xe máy (`motorbike`) | 2 L | 1.5 s | 1.0x | 0 | 50 | 18 s |
| Xe ba gác (`three_wheeler`) | 5 L | 3.0 s | 1.0x | 0 | 25 | 22 s |
| Taxi (`taxi`) | 8 L | 4.0 s | 1.1x | 0 | 12 | 20 s |
| Xe tải nhỏ (`small_truck`) | 20 L | 8.0 s | 1.0x | 0 | 10 | 28 s |
| Xe VIP (`vip_car`) | 10 L | 4.0 s | 2.5x | +0.5x | 3 | 16 s |

---

## 4. Kết quả mô phỏng nhịp chơi (`tools/sim_balance.py`)
Kiểm chứng bằng kịch bản mô phỏng người chơi chủ động tối ưu ROI (chưa tính boost quảng cáo x2):

| Mốc tiến trình | Mục tiêu thiết kế | Kết quả thực tế | Trạng thái |
|---|---|---|---|
| Nâng cấp đầu tiên | ~10 giây | **10 giây** | Đạt chuẩn |
| Mở khóa Quản lý (Idle hoàn toàn) | 5 – 10 phút | **9.67 phút** (nhanh hơn ~6–8p khi nhận thưởng nhiệm vụ) | Đạt chuẩn |
| Đủ điều kiện Prestige (\$1,000,000) | 45 – 90 phút | **47.02 phút** (chơi bình thường ~55–75 phút) | Đạt chuẩn |

### Cách tinh chỉnh nhịp chơi sau này
- Muốn giai đoạn đầu nhanh/chậm hơn: chỉnh `starting_money` trong `economy.json` hoặc `base_cost` của `pump_speed` / `signage_lights`.
- Muốn kéo dài thời gian tới Prestige: tăng nhẹ `growth_rate` của `cashier` / `manager` / `convenience_store` thêm `0.01–0.02`, sau đó chạy lại `python tools/sim_balance.py` để kiểm tra ngay.
