# Trọng số Mô hình Thị giác (`models_weights/`)

Thư mục lưu trọng số mô hình nhận diện 32 lớp nguyên liệu thuộc đề tài `TSV2026-122` (ĐH Cần Thơ).

| Mô hình | Tên file chuẩn | Trạng thái trong repo | Ngưỡng đề xuất | Ghi chú |
|---|---|---|---:|---|
| **RF-DETR-Medium v5** *(Chính — NCKH)* | `rfdetr_best.pth` (`best_soup.pth`) | Lưu trên Modal Volume (`.gitignore` bỏ qua file > 50MB) | `0.55` | `mAP@50-95 = 0.8836` (seed 7), `rfdetr==1.11.2`, 32 lớp |
| **YOLO26** *(Demo local nhanh)* | `yolo_best.pt` | **Có sẵn trong repo (~6.2 MB)** | `0.25` | Chạy trực tiếp trên CPU/GPU máy cục bộ |
| **RT-DETR** *(Đối chứng)* | `rtdetr_best.pt` | Tùy chọn | `0.25` | Ultralytics RT-DETR |

## Cấu hình chọn mô hình trong `.env`

```env
# Demo cục bộ nhanh bằng trọng số có sẵn:
INGREDIENT_MODEL=yolo26
YOLO26_MODEL_PATH=models_weights/yolo_best.pt

# Chạy mô hình đề xuất RF-DETR-Medium v5 (khi có best_soup.pth + rfdetr==1.11.2):
INGREDIENT_MODEL=rfdetr
RFDETR_MODEL_PATH=models_weights/rfdetr_best.pth
DETECTION_CONFIDENCE=0.55
```
