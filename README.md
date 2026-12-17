# Hệ Thống Gợi Ý Công Thức Món Ăn Truyền Thống ĐBSCL (`TSV2026-122`)

Monorepo chứa mã nguồn **Frontend (`fe_nckh`)**, **Backend Flask hiện hành (`be_nckh`)**, **tài liệu thiết kế chuyển đổi sang Java Spring Boot Modular Monolith (`backend_recomendation_system/` mục tiêu)** và đặc tả kỹ thuật cho đề tài nghiên cứu khoa học *"Gợi ý công thức nấu ăn dựa trên hình ảnh cho các món ăn truyền thống khu vực Đồng bằng sông Cửu Long"*.

## Cấu trúc

```text
main_code/
├── AGENTS.md              # Quy trình & ràng buộc bắt buộc cho AI Agents (kèm USER OVERRIDES)
├── PROJECT_CONTEXT.md     # Bản tóm tắt ngữ cảnh dự án (≤ 130 dòng)
├── README.md              # File giới thiệu này
├── docs/                  # Bộ đặc tả chuẩn hóa 01..09 (Kiến trúc Modular Monolith, DB, API, Flow, Security...)
├── be_nckh/               # Backend Flask + SQLAlchemy + MySQL (baseline đang chạy)
├── backend_recomendation_system/  # Backend Java Spring Boot Modular Monolith (database/ + static/images/ + 6 modules)
└── fe_nckh/               # Frontend Flutter Mobile/Web App (Dart ^3.11.1, GoRouter)
```

> **AI Service (`food-ai-service`)** là microservice tách riêng (FastAPI + `RF-DETR-Medium v5` + RAG Qwen 2.5), giao tiếp với Backend qua HTTP (`AI_SERVICE_BASE_URL`, mặc định `http://127.0.0.1:8000`).

## Đọc tài liệu theo thứ tự

1. [`AGENTS.md`](AGENTS.md) — Quy trình làm việc & ưu tiên hiện tại của chủ dự án.
2. [`PROJECT_CONTEXT.md`](PROJECT_CONTEXT.md) — Toàn cảnh dự án & các điểm lệch đã biết.
3. [`docs/README.md`](docs/README.md) — Mục lục đầy đủ bộ tài liệu `01_OVERVIEW.md` → `09_SETUP_AND_RUN.md`.
