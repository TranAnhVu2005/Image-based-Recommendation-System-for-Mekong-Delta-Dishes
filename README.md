# Hệ Thống Gợi Ý Công Thức Món Ăn Truyền Thống ĐBSCL (`TSV2026-122`)

Monorepo hoàn chỉnh **3 tầng** cho đề tài nghiên cứu khoa học *"Gợi ý công thức nấu ăn dựa trên hình ảnh cho các món ăn truyền thống khu vực Đồng bằng sông Cửu Long"* (Trường CNTT&TT — ĐH Cần Thơ):

1. **AI Service (`ai_service_recomendation_system/`):** FastAPI `v4.0.0` (Vision Detection `RF-DETR-Medium v5` / `RT-DETR` + Grounded RAG Recipe Suggestion + Pantry-Aware Chat AI + Modal Serverless GPU).
2. **Backend (`backend_recomendation_system/`):** Java 17 + Spring Boot `3.5.6` Modular Monolith (6 modules nghiệp vụ, MySQL `nckh`, Swagger `/swagger/`, phục vụ 96 ảnh món ăn `/static/images/*`).
3. **Frontend (`frontend_recomendation_system/`):** Flutter Mobile/Web App **Bếp Quê** (`Dart ^3.11.1`, kiến trúc Feature-First 6 features, GoRouter 5 tab cốt lõi, In-App Camera, Bounding Box AI, **Tủ bếp của tôi** & Trợ lý **Opop** `Qwen2.5-7B-Instruct` QLoRA).

## Cấu trúc

```text
main_code/
├── AGENTS.md                        # Quy trình & ràng buộc bắt buộc cho AI Agents (kèm USER OVERRIDES)
├── PROJECT_CONTEXT.md               # Bản tóm tắt ngữ cảnh dự án (≤ 130 dòng)
├── README.md                        # File giới thiệu này
├── docs/                            # Bộ đặc tả chuẩn hóa 01..09 (Modular Monolith, DB, API, Flow, Security...)
├── ai_service_recomendation_system/ # AI Microservice FastAPI (core/, detectors/, rag/, api/, tests/, modal_app.py)
├── backend_recomendation_system/    # Backend Java 17 + Spring Boot 3.5.6 Modular Monolith (+ database/ + static/images/)
└── frontend_recomendation_system/   # Frontend Flutter Mobile/Web App Feature-First (Bếp Quê)
```

## Đọc tài liệu theo thứ tự

1. [`AGENTS.md`](AGENTS.md) — Quy trình làm việc & ưu tiên hiện tại của chủ dự án.
2. [`PROJECT_CONTEXT.md`](PROJECT_CONTEXT.md) — Toàn cảnh dự án & trạng thái kiểm chứng.
3. [`docs/README.md`](docs/README.md) — Mục lục đầy đủ bộ tài liệu `01_OVERVIEW.md` → `09_SETUP_AND_RUN.md`.
4. [`ai_service_recomendation_system/README.md`](ai_service_recomendation_system/README.md) — Kiến trúc, API và triển khai local / Modal cho AI Service (`RF-DETR-Medium v5` + `Qwen2.5-7B` QLoRA).
5. [`backend_recomendation_system/README.md`](backend_recomendation_system/README.md) — Kiến trúc Modular Monolith, MySQL `nckh` và chạy Backend Spring Boot.
6. [`frontend_recomendation_system/README.md`](frontend_recomendation_system/README.md) — Kiến trúc Feature-First, In-App Camera, linh vật Opop và chạy ứng dụng Flutter **Bếp Quê**.
