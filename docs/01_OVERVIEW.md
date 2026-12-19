# 01. Tổng quan Hệ thống & Định hướng Kiến trúc Modular Monolith

> Đặc tả sản phẩm và định hướng chuyển đổi Backend cho đề tài `TSV2026-122`. Xem trạng thái thực tế hiện tại ở [`PROJECT_CONTEXT.md`](../PROJECT_CONTEXT.md) và [`07_IMPLEMENTATION_STATUS.md`](07_IMPLEMENTATION_STATUS.md).

---

## 1. Mục tiêu đề tài

Hệ thống **Gợi ý công thức nấu ăn dựa trên hình ảnh cho các món ăn truyền thống khu vực Đồng bằng sông Cửu Long** (`TSV2026-122`, Trường CNTT&TT — ĐH Cần Thơ) cho phép người dùng chụp hoặc tải ảnh nguyên liệu lên ứng dụng di động/web Flutter, tự động nhận diện nguyên liệu bằng mô hình **RF-DETR-Medium v5**, đối chiếu với kho tri thức `96` công thức món ăn (`47` nguyên liệu chuẩn hóa), gợi ý món ăn phù hợp kèm phần trăm khớp/nguyên liệu còn thiếu, quản lý tủ bếp cá nhân (`Pantry`) và trò chuyện cùng Trợ lý **Opop** (RAG + `Qwen2.5-7B-Instruct` QLoRA).

---

## 2. Kiến trúc 3 tầng & Định hướng Modular Monolith

```mermaid
flowchart LR
    FE["frontend_recomendation_system (Flutter Mobile / Web)\nDart ^3.11.1, GoRouter"] -->|"REST JSON (snake_case)\nPort 5000"| BE["backend_recomendation_system\n(Spring Boot Modular Monolith)"]
    BE -->|"Spring Data JPA / Hibernate\n(nckh)"| DB[("MySQL `nckh`\n7 bảng, 96 món, 47 nguyên liệu")]
    BE -->|"GET /health\nPOST /api/ai/analyze-image\nPOST /api/ai/recipe-suggest\nPOST /api/ai/chat/..."| AI["ai_service_recomendation_system (FastAPI v4.0 / Modal)\nRF-DETR-Medium v5 + Grounded RAG\nPort 8000"]
```

### Vì sao chọn Java Spring Boot Modular Monolith (tham chiếu TOEIC E-Learning)?
1. **Một ứng dụng Spring Boot duy nhất (`backend_recomendation_system/`):** Tách code rành mạch thành **6 module nghiệp vụ độc lập** (`ingredient`, `recipe`, `scan`, `suggestion`, `pantry`, `chat`) kết hợp `common/`, `config/`, `entity/`, `repository/`, `security/`.
2. **Đơn giản vận hành, mạnh về tính nhất quán:** Toàn bộ luồng Scan → Match DB → Suggestion → Save `scan_sessions` chạy chung một cơ sở dữ liệu MySQL `nckh` với giao dịch ACID rõ ràng, không phát sinh chi phí mạng hay độ phức tạp của microservices.
3. **Sẵn sàng mở rộng:** Khi cần tách `scan` hoặc `chat` thành dịch vụ riêng trong tương lai, ranh giới module (`Controller` / `Service` / `ServiceImpl` / `DTO` / `Mapper`) đã tách sẵn.
4. **Kế thừa trực tiếp các bài học kỹ thuật đã kiểm chứng từ TOEIC E-Learning:**
   - Dùng `spring.config.import` nạp `.env` local tiện lợi, fail-fast secrets ở `prod`.
   - Dùng **native `SELECT ... FOR UPDATE`** khi khóa dòng để tương thích cả MySQL 8+ lẫn MariaDB.
   - Tách bước gọi HTTP mạng (`RestClient` sang `food-ai-service`) ra **ngoài `@Transactional`** để không giữ khóa DB khi AI Service phản hồi chậm.
   - Tối ưu hiệu năng bằng **Caffeine Cache**, `hibernate.default_batch_fetch_size=50` và nén **GZIP**.

---

## 3. Phân định phạm vi chuyển đổi (Phase 1 vs Phase 2)

> **Nguyên tắc từ `AGENTS.md`:** Toàn bộ **Phase 1** đã được triển khai hoàn chỉnh trong `backend_recomendation_system/`. Các mục ở **Phase 2** là **Đề xuất mở rộng**, chỉ triển khai khi chủ dự án duyệt rõ ràng.

| Hạng mục | Phase 1 — Đã triển khai | Phase 2 — Đề xuất mở rộng (Chờ chủ dự án duyệt) |
|---|---|---|
| **API & JSON** | Giữ nguyên 34 endpoints (`/api/ingredients`, `/api/categories`, `/api/recipes`, `/api/scan`, `/api/pantry`, `/api/chat`, `/api/recipe`), JSON `snake_case`, port `5000` | Bổ sung endpoint thống kê, versioning API `/api/v2/...` |
| **Database** | 7 bảng MySQL `nckh` khởi tạo từ [`backend_recomendation_system/database/init_database.sql`](../backend_recomendation_system/database/init_database.sql) | Thêm bảng `chat_session`, `chat_message`, `user`, `audit_event` |
| **Định danh người dùng** | Giữ `X-User-Id` header / `user_id` query / fallback `'anonymous'` | Tích hợp Spring Security + JWT Bearer (`authVersion`) như TOEIC E-Learning |
| **Chat storage** | Lưu in-memory (`ConcurrentHashMap`) tương đương `ChatService._sessions` | Lưu bền vững xuống MySQL (`chat_session`, `chat_message`) |
| **Media tĩnh** | Phục vụ `/static/**` + `MediaUrlResolver` fallback `picsum.photos` / Unsplash | Tích hợp Cloudinary / Object Storage có signed URL |
| **Tài liệu API** | Swagger UI tại `/swagger/` và `/apispec.json` (`springdoc-openapi`) | Bổ sung Postman collection & automated contract tests |

---

## 4. Lộ trình 7 bước chuyển đổi sang `backend_recomendation_system/`

1. **Chuẩn bị (Phase 0):** Chốt phiên bản Spring Boot `3.5.6` trên Java 17, khởi tạo Maven project `backend_recomendation_system/`.
2. **Nền tảng (Phase 1):** Cấu hình `application.properties`, `JacksonConfig` (`SNAKE_CASE`), `GlobalExceptionHandler` (`ApiResponse`, `ErrorCode`), 7 JPA Entities & Repositories khớp `nckh`.
3. **Catalog & Pantry (Phase 2):** Triển khai `ingredient`, `category`, `recipe`, `pantry` + CRUD + phân trang.
4. **Thuật toán Suggestion & Scan (Phase 3):** Triển khai `TextNormalizer`, `AiServiceClient` (`RestClient`), `RecipeSuggestionServiceImpl` (RAG + DB fallback ranking), `ScanServiceImpl`.
5. **Chat RAG (Phase 4):** Triển khai `ChatServiceImpl` gọi `/api/ai/chat/...` kèm ngữ cảnh 96 công thức.
6. **Cache & Swagger (Phase 5):** Bật Caffeine Cache, `default_batch_fetch_size=50`, GZIP, `/swagger/` & `/apispec.json`.
7. **Hoàn tất & Dọn dẹp (Phase 6–7):** Đóng gói `database/init_database.sql` + `static/images/`, gỡ bỏ bản Flask cũ (`be_nckh/`), chuẩn hóa `frontend_recomendation_system/` Feature-First và kiểm thử tích hợp với MySQL `nckh` & `food-ai-service`.
