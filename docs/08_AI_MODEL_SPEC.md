# 08. Đặc tả Mô hình AI Nhận diện Nguyên liệu (`RF-DETR-Medium v5`)

> Tài liệu chốt thông số kỹ thuật mô hình AI từ đề tài `TSV2026-122` (`improve-model-code`) dùng để tích hợp vào `food-ai-service`.

---

## 1. Thông số kiến trúc & Triển khai

- **Kiến trúc:** `RF-DETR-Medium`
- **Phiên bản thư viện:** `rfdetr==1.11.2`, `torch==2.6.0`, `torchvision==0.21.0`
- **Kích thước đầu vào:** `640 × 640`
- **Độ phức tạp:** `33.60M` Params, `39.09` GFLOPs
- **Kỹ thuật cải tiến (`v5`):**
  1. **Wise-IoU v3 (`WIoU-v3`, Tong et al., 2023):** Cơ chế hội tụ động không đơn điệu (`α = 1.9`, `δ = 3.0`), tích hợp đồng bộ vào `SetCriterion.loss_boxes` và `HungarianMatcher`.
  2. **Validation-guided EMA Greedy Weight Soup (Wortsman et al., ICML 2022):** Gộp trung bình trọng số từ các checkpoint EMA/epoch tốt nhất theo tiêu chí tăng `val_mAP@50-95` (không chạm tập Test).
- **Đặc tính suy luận (0% overhead):**
  - Trọng số `best_soup.pth` giữ nguyên **100% kiến trúc `RFDETRMedium` chuẩn** (khi triển khai cục bộ tại AI Service, đặt tên tệp là `ai_service_recomendation_system/models_weights/rfdetr_best.pth`).
  - Nạp trực tiếp qua `RFDETRMedium.from_checkpoint(...)` của `rfdetr==1.11.2` chuẩn — **không cần patch kiến trúc lúc inference**.
- **Ngưỡng vận hành mặc định:** `conf = 0.55` (IoU matching đánh giá `0.50`).

---

## 2. Danh sách 32 lớp nguyên liệu (`id 1..32`)

```text
beef, bellpepper, bittergourd, bottlegourd, broccoli, cabbage, carrot, cauliflower,
chayote, chicken, chickenegg, chickenleg, chickenwin, corn, cucumber, duckegg,
eggplant, garlic, ginger, jicama, okra, onion, pork, potato, pumpkin, radish,
scallion, shrimp, spongegourd, sweetpotato, tofu, tomato
```

> **Lưu ý tích hợp với Backend (`backend_recomendation_system`):** Model trả nhãn tiếng Anh (ví dụ `tomato`, `chickenegg`, `scallion`), trong khi bảng `ingredients` trong MySQL `nckh` lưu `47` nguyên liệu bằng tiếng Việt (ví dụ `Cà chua`, `Trứng gà`) kèm đầy đủ 32 alias tiếng Anh trong `ingredients.aliases` (khởi tạo từ `init_database.sql`). `ScanServiceImpl` so khớp qua `ingredients.name` và `ingredients.aliases` đã chuẩn hóa Unicode NFD bỏ dấu.

---

## 3. Kết quả thực nghiệm chuẩn hóa (`rfdetr==1.11.2`)

### A. Ablation 2×2 (`seed = 42`, tập test `1.481` ảnh)

| Cấu hình | Precision | Recall | mAP@50 | mAP@50-95 | AP_medium | AP_large | Params / GFLOPs |
|---|---:|---:|---:|---:|---:|---:|---|
| Baseline (`rfdetr==1.11.2`) | 0.9801 | 0.9716 | 0.9866 | 0.8783 | 0.7745 | 0.8861 | 33.60M / 39.09 |
| `+ EMA Greedy Weight Soup` (`v4`) | 0.9782 | 0.9732 | 0.9880 | 0.8806 | 0.7721 | 0.8887 | 33.60M / 39.09 |
| `+ Wise-IoU v3 (Matcher+Loss)` (`v5`) | 0.9771 | 0.9726 | 0.9872 | 0.8780 | 0.7917 | 0.8856 | 33.60M / 39.09 |
| **`+ WIoU-v3 + EMA Soup` (đề xuất)** | **0.9723** | **0.9775** | **0.9886** | **0.8832** | **0.7906** | **0.8900** | **33.60M / 39.09** |

### B. Tổng hợp 3 seeds (`42, 7, 123`) & Paired Bootstrap (`seed = 42`, `2.000` lần)

- **Baseline (`Mean ± Std`):** `mAP@50-95 = 0.8792 ± 0.0009`, `mAP@50 = 0.9864 ± 0.0006`, `AP_medium = 0.7675 ± 0.0100`, `F1 = 0.9736 ± 0.0025`.
- **`v5/wiou_soup` (`Mean ± Std`):** **`mAP@50-95 = 0.8825 ± 0.0016`** (`+0.0033`, **thắng 3/3 seeds**: `0.8832`, `0.8836`, `0.8807`), **`mAP@50 = 0.9879 ± 0.0008`**, **`AP_medium = 0.7833 ± 0.0069`** (`+0.0159`), **`F1 = 0.9753 ± 0.0004`**.
- **Paired Bootstrap (`seed = 42` vs Baseline):** `ΔmAP@50-95 = +0.004874`, `95% CI = [+0.001887, +0.007935]`, `p = 0.0015` (99.85% lần lặp thắng).

---

## 4. Vị trí trọng số (`best_soup.pth`) trên Modal

- **Profile `trananhvu314159`:** `/vol/checkpoints/rfdetr_v5_wiou_matcher/best_soup.pth` (`seed=42`, `0.8832`).
- **Profile mới:**
  - `/vol/checkpoints/rfdetr_v5_wiou_matcher_s7/best_soup.pth` (`seed=7`, **`0.8836`** — cao nhất, khuyến nghị dùng cho production; bản cục bộ lưu tại `ai_service_recomendation_system/models_weights/rfdetr_best.pth`).
  - `/vol/checkpoints/rfdetr_v5_wiou_matcher_s123/best_soup.pth` (`seed=123`, `0.8807`).

> **Cảnh báo:** Tuyệt đối không commit file `.pth` / `.ckpt` lên Git.
