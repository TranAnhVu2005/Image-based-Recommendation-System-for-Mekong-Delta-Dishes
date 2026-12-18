# Trọng số Mô hình Thị giác (`models_weights/`)

Thư mục lưu trọng số mô hình nhận diện 32 lớp nguyên liệu thuộc đề tài `TSV2026-122` (ĐH Cần Thơ).

| Mô hình | Tên file chuẩn | Trạng thái trong repo | Ngưỡng đề xuất | Ghi chú |
|---|---|---|---:|---|
| **RF-DETR-Medium v5** *(Chính — NCKH)* | `rfdetr_best.pth` (`best_soup.pth`) | Đặt cục bộ tại `models_weights/rfdetr_best.pth` (`.gitignore` bỏ qua file nặng) | `0.55` | `mAP@50-95 = 0.8836` (seed 7), `rfdetr==1.11.2`, 32 lớp |
| **RT-DETR** *(Đối chứng)* | `rtdetr_best.pt` | Tùy chọn | `0.25` | Ultralytics RT-DETR |

## Cấu hình chọn mô hình trong `.env`

```env
INGREDIENT_MODEL=rfdetr
RFDETR_MODEL_PATH=models_weights/rfdetr_best.pth
DETECTION_CONFIDENCE=0.55
```
