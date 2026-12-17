# Tài liệu Backend (`be_nckh`)

Thư mục này chứa tài liệu kỹ thuật riêng cho tầng Backend Flask + MySQL (baseline đang chạy).

## Tài liệu trong thư mục
- [`DATABASE.md`](DATABASE.md) — Mô tả chi tiết schema MySQL `nckh` (7 bảng, ERD, ánh xạ `data_book.json`, hướng dẫn migration & backup).

## Tài liệu chung ở Root (Monorepo)
- [`AGENTS.md`](../../AGENTS.md) — Quy trình 6 bước & ràng buộc cho AI Agents
- [`PROJECT_CONTEXT.md`](../../PROJECT_CONTEXT.md) — Tóm tắt ngữ cảnh dự án (`TSV2026-122`)
- [`docs/01_OVERVIEW.md`](../../docs/01_OVERVIEW.md) — Tổng quan hệ thống & định hướng Modular Monolith
- [`docs/02_DATABASE.md`](../../docs/02_DATABASE.md) — Ánh xạ `nckh` sang Java JPA Entities
- [`docs/03_API_SPEC.md`](../../docs/03_API_SPEC.md) — Đặc tả toàn bộ 34 REST endpoints & AI Service contract
- [`docs/04_FLOW_LOGIC.md`](../../docs/04_FLOW_LOGIC.md) — Luồng nghiệp vụ & thuật toán
- [`docs/05_SPRING_BOOT_ARCHITECTURE.md`](../../docs/05_SPRING_BOOT_ARCHITECTURE.md) — Thiết kế chuyển đổi sang Spring Boot (`backend_recomendation_system/`)
- [`docs/09_SETUP_AND_RUN.md`](../../docs/09_SETUP_AND_RUN.md) — Hướng dẫn cài đặt, chạy server & troubleshooting
