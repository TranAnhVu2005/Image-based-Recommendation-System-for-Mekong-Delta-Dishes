# Danh mục Tài liệu Dự án (`TSV2026-122`)

> Bộ tài liệu được tổ chức theo cấu trúc chuẩn **Modular Monolith** (tham chiếu hệ thống tài liệu *TOEIC E-Learning*), phục vụ vận hành hệ thống hiện tại và chuyển đổi Backend từ `be_nckh` (Flask) sang `backend_recomendation_system` (Java Spring Boot).

## Thứ tự đọc khuyến nghị

1. [`AGENTS.md`](../AGENTS.md) — Quy trình 6 bước, `USER OVERRIDES`, ràng buộc kiến trúc & an toàn.
2. [`PROJECT_CONTEXT.md`](../PROJECT_CONTEXT.md) — Tóm tắt cô đọng toàn dự án (≤ 130 dòng).
3. Bộ đặc tả chi tiết trong `docs/`:

| Tài liệu | Nội dung chính | Khi nào cần đọc |
|---|---|---|
| [`01_OVERVIEW.md`](01_OVERVIEW.md) | Mục tiêu đề tài, kiến trúc 3 tầng, định hướng Spring Boot Modular Monolith, Phase 1 vs Phase 2 | Khi nắm tổng thể hoặc phân định phạm vi tính năng |
| [`02_DATABASE.md`](02_DATABASE.md) | Schema MySQL `nckh` (7 bảng), ánh xạ JPA Entity, native `SELECT ... FOR UPDATE`, Repository queries | Khi thiết kế Entity/Repository hoặc thao tác SQL |
| [`03_API_SPEC.md`](03_API_SPEC.md) | Toàn bộ 34 REST endpoints (`be_nckh` ↔ `backend_recomendation_system` ↔ `fe_nckh`), JSON envelopes & AI Service contract | Khi viết Controller/DTO hoặc kiểm tra tương thích Flutter |
| [`04_FLOW_LOGIC.md`](04_FLOW_LOGIC.md) | Luồng nghiệp vụ & thuật toán cần port 1-1: Unicode NFD, Scan, Suggestion DB Ranking, Chat RAG, Media URL | Khi cài đặt ServiceImpl trong Spring Boot |
| [`05_SPRING_BOOT_ARCHITECTURE.md`](05_SPRING_BOOT_ARCHITECTURE.md) | Cây thư mục Modular Monolith `backend_recomendation_system/`, ánh xạ 1-1 từ Flask, Caffeine Cache, `pom.xml`, 8 mốc triển khai | **Tài liệu chính** khi khởi tạo và code `backend_recomendation_system/` |
| [`06_SECURITY_SPEC.md`](06_SECURITY_SPEC.md) | Threat model, quản lý secrets `.env`, kiểm tra upload ảnh, chống SSRF AI Service, lộ trình Auth Phase 2 | Trước khi cấu hình server, upload, client HTTP hoặc deploy |
| [`07_IMPLEMENTATION_STATUS.md`](07_IMPLEMENTATION_STATUS.md) | Parity Matrix từng module (Flask vs Spring Boot), trạng thái thực tế & lịch sử kiểm chứng | Trước/sau mỗi mốc code để theo dõi tiến độ |
| [`08_AI_MODEL_SPEC.md`](08_AI_MODEL_SPEC.md) | Thông số `RF-DETR-Medium v5`, 32 lớp nguyên liệu, thực nghiệm & checkpoint trên Modal | Khi tích hợp hoặc kiểm tra `food-ai-service` |
| [`09_SETUP_AND_RUN.md`](09_SETUP_AND_RUN.md) | Hướng dẫn chạy MySQL, `be_nckh` (Flask), `backend_recomendation_system` (Spring Boot), `fe_nckh` (Flutter) & troubleshooting | Khi dựng môi trường hoặc chạy kiểm thử |

## Tài liệu trong từng subproject
- [`be_nckh/docs/DATABASE.md`](../be_nckh/docs/DATABASE.md) — Chi tiết schema `nckh` và migration từ `data_book.json`.
- [`fe_nckh/docs/ARCHITECTURE.md`](../fe_nckh/docs/ARCHITECTURE.md) — Cấu trúc Flutter App (`GoRouter`, screens, services, `ApiConfig`).
