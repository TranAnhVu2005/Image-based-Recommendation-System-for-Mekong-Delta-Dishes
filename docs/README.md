# Danh mục Tài liệu Dự án (`TSV2026-122`)

> Bộ tài liệu được tổ chức theo cấu trúc chuẩn **Modular Monolith** (tham chiếu hệ thống tài liệu *TOEIC E-Learning*), phục vụ vận hành và phát triển **Backend Java Spring Boot (`backend_recomendation_system/`)** và **Frontend Flutter Feature-First (`frontend_recomendation_system/`)**.

## Thứ tự đọc khuyến nghị

1. [`AGENTS.md`](../AGENTS.md) — Quy trình 6 bước, `USER OVERRIDES`, ràng buộc kiến trúc & an toàn.
2. [`PROJECT_CONTEXT.md`](../PROJECT_CONTEXT.md) — Tóm tắt cô đọng toàn dự án (≤ 130 dòng).
3. Bộ đặc tả chi tiết trong `docs/`:

| Tài liệu | Nội dung chính | Khi nào cần đọc |
|---|---|---|
| [`01_OVERVIEW.md`](01_OVERVIEW.md) | Mục tiêu đề tài, kiến trúc 3 tầng, thiết kế Spring Boot Modular Monolith, Phase 1 vs Phase 2 | Khi nắm tổng thể hoặc phân định phạm vi tính năng |
| [`02_DATABASE.md`](02_DATABASE.md) | Schema MySQL `nckh` (7 bảng), `init_database.sql`, ánh xạ JPA Entity, native `SELECT ... FOR UPDATE` | Khi thiết kế Entity/Repository hoặc khởi tạo SQL |
| [`03_API_SPEC.md`](03_API_SPEC.md) | Toàn bộ REST endpoints (`backend_recomendation_system` ↔ `frontend_recomendation_system` ↔ `food-ai-service`), JSON envelopes | Khi viết Controller/DTO hoặc kiểm tra tương thích Flutter |
| [`04_FLOW_LOGIC.md`](04_FLOW_LOGIC.md) | Luồng nghiệp vụ & thuật toán: Unicode NFD, Scan, Suggestion DB Ranking, Chat RAG, Media URL | Khi bảo trì/mở rộng ServiceImpl trong Spring Boot |
| [`05_SPRING_BOOT_ARCHITECTURE.md`](05_SPRING_BOOT_ARCHITECTURE.md) | Cây thư mục Modular Monolith `backend_recomendation_system/`, Caffeine Cache, `pom.xml`, quy tắc phân tầng | **Tài liệu chính** khi phát triển `backend_recomendation_system/` |
| [`06_SECURITY_SPEC.md`](06_SECURITY_SPEC.md) | Threat model, quản lý secrets `.env`, kiểm tra upload ảnh, chống SSRF AI Service, lộ trình Auth Phase 2 | Trước khi cấu hình server, upload, client HTTP hoặc deploy |
| [`07_IMPLEMENTATION_STATUS.md`](07_IMPLEMENTATION_STATUS.md) | Trạng thái từng module, danh sách kiểm thử & lịch sử cập nhật | Trước/sau mỗi mốc code để theo dõi tiến độ |
| [`08_AI_MODEL_SPEC.md`](08_AI_MODEL_SPEC.md) | Thông số `RF-DETR-Medium v5`, 32 lớp nguyên liệu, thực nghiệm & checkpoint trên Modal | Khi tích hợp hoặc kiểm tra `food-ai-service` |
| [`09_SETUP_AND_RUN.md`](09_SETUP_AND_RUN.md) | Hướng dẫn nạp `init_database.sql`, chạy `backend_recomendation_system` (Spring Boot), `frontend_recomendation_system` (Flutter) & troubleshooting | Khi dựng môi trường hoặc chạy kiểm thử |

## Tài liệu trong từng subproject
- [`ai_service_recomendation_system/README.md`](../ai_service_recomendation_system/README.md) — Kiến trúc AI Service (`core/`, `detectors/`, `rag/`, `api/`, `modal_app.py`) & hướng dẫn kiểm thử `pytest`.
- [`frontend_recomendation_system/docs/ARCHITECTURE.md`](../frontend_recomendation_system/docs/ARCHITECTURE.md) — Cấu trúc Flutter App Feature-First (`app/`, `core/`, `shared/`, `features/`).
- [`frontend_recomendation_system/docs/UI_DESIGN_SYSTEM.md`](../frontend_recomendation_system/docs/UI_DESIGN_SYSTEM.md) — Chuẩn thiết kế UI/UX **Bếp Quê** (*Ấm áp Miền Tây*: 60/30/10, 8pt grid, Lora + Be Vietnam Pro, Peak-End Rule).
- [`backend_recomendation_system/database/init_database.sql`](../backend_recomendation_system/database/init_database.sql) — Script SQL khởi tạo toàn bộ CSDL `nckh`.
