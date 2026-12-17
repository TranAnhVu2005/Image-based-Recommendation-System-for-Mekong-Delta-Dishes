# PROJECT_CONTEXT.md — Ngữ cảnh dự án (`TSV2026-122`)

> Tóm tắt nhanh cho AI Agent (giữ gọn ≤ 130 dòng theo chuẩn `AGENTS.md`). Chi tiết nằm tại `docs/01_OVERVIEW.md`–`docs/09_SETUP_AND_RUN.md`. Mã nguồn và `backend_recomendation_system/database/init_database.sql` là nguồn xác nhận thực tế.

## 1. Mục tiêu & Kiến trúc 3 tầng
- **Đề tài `TSV2026-122`:** *Gợi ý công thức nấu ăn dựa trên hình ảnh cho các món ăn truyền thống khu vực Đồng bằng sông Cửu Long* (Trường CNTT&TT — ĐH Cần Thơ, `05/2026 – 10/2026`).
- **Kiến trúc 3 tầng tách rời:**
  1. **Frontend (`frontend_recomendation_system/`):** Flutter Mobile/Web App (`Dart ^3.11.1`, `GoRouter`), kiến trúc **Feature-First**, giao tiếp REST JSON (`snake_case`) qua port `5000`.
  2. **Backend (`backend_recomendation_system/`):** **Java 17 + Spring Boot `3.5.6` Modular Monolith** (tham chiếu kiến trúc đồ án *TOEIC E-Learning*, đã thay thế hoàn toàn bản Flask cũ), giữ chuẩn REST JSON `snake_case`, Swagger `/swagger/` & `/apispec.json`, phục vụ ảnh tĩnh `/static/images/*`.
  3. **AI Service (`food-ai-service`, repo riêng):** FastAPI + `RF-DETR-Medium v5` + RAG (Qwen 2.5), port `8000` hoặc Modal Cloud (fork `maikhang160504/food-ai-service.git`, chưa clone vào workspace này).

## 2. Công nghệ & Entry Points
- **Backend (`backend_recomendation_system/`):** Java 17, Spring Boot `3.5.6`, Maven, Spring Data JPA (Hibernate, `default_batch_fetch_size=50`, `ddl-auto=validate`), Caffeine Cache, GZIP, `RestClient`, `springdoc-openapi`, MySQL `nckh`, `server.port=5000`.
  - 6 module nghiệp vụ: `ingredient`, `recipe`, `scan`, `suggestion`, `pantry`, `chat`, cùng `common/`, `config/`, `entity/`, `repository/`, `security/`, `database/` (`init_database.sql`, `generate_init_sql.py`, `data_book.json`) và `static/images/` (96 ảnh `.jpg`).
- **Frontend (`frontend_recomendation_system/`):** Kiến trúc **Feature-First** (`app/`, `core/`, `shared/`, `features/{home,ingredient,recipe,scan,chat,profile}`), `lib/main.dart` → `lib/app/app.dart` → `lib/app/router/app_router.dart` (`ShellRoute` 5 tab + 5 standalone routes), `lib/core/config/api_config.dart` + `lib/core/network/api_client.dart`.

## 3. Bản đồ dữ liệu (`nckh`) & Nghiệp vụ cốt lõi
- **7 bảng MySQL (`backend_recomendation_system/database/init_database.sql`):** `ingredient_categories` (5), `ingredients` (47, đã điền đủ 32 alias tiếng Anh `RF-DETR` + từ đồng nghĩa Nam Bộ), `recipes` (96, khớp 96 ảnh tại `static/images/`), `recipe_ingredients` (498), `recipe_steps` (148), `pantry_items` (unique `(user_id, ingredient_id)`), `scan_sessions` (lưu `raw_detections`, `matched_ingredients`, `recipe_suggestion`).
- **Luồng nghiệp vụ chính:**
  - **Scan (`POST /api/scan`):** Upload ảnh `multipart/form-data` (kiểm tra magic bytes) → gọi `food-ai-service /api/ai/analyze-image` (ngoài `@Transactional`) → chuẩn hóa Unicode NFD bỏ dấu khớp `ingredients.name` & `aliases` → gợi ý công thức (`limit=30`) → lưu `scan_sessions`.
  - **Suggestion (`POST /api/recipe/suggest`):** Query ứng viên từ MySQL + lọc `preferences` (`difficulty`, `cook_time_max`, `cuisine_type`, `diet_tags`) → gọi AI RAG `/api/ai/recipe-suggest` → fallback DB ranking (`0.8 * coverage + 0.2 * availability`, ngưỡng similarity `>= 0.72`).
  - **Chat (`POST /api/chat/sessions/{id}/messages`):** Nạp 96 công thức kèm steps làm ngữ cảnh RAG (qua `@Cacheable` trên `RecipeService`) → gọi `/api/ai/chat/sessions/{id}/messages` (Phase 1 lưu session in-memory; Phase 2 đề xuất lưu MySQL).
  - **Pantry (`/api/pantry`):** Quản lý nguyên liệu tủ lạnh theo `X-User-Id` (`user_id` query → `'anonymous'`), khóa bi quan bằng native `SELECT ... FOR UPDATE`.

## 4. Mô hình AI đã chốt (`RF-DETR-Medium v5`)
- **Stack:** `RF-DETR-Medium` (`rfdetr==1.11.2`, `torch==2.6.0`, `torchvision==0.21.0`, `640×640`, `33.60M` Params, `39.09` GFLOPs), `conf = 0.55`, `32` lớp nguyên liệu tiếng Anh (`beef`..`tomato`).
- **Cải tiến:** `WIoU-v3` (`α=1.9, δ=3.0`) + `EMA Greedy Weight Soup` (`best_soup.pth` load chuẩn bằng `RFDETRMedium.from_checkpoint`, **0% inference overhead**).
- **Kết quả (3 seeds `42/7/123`):** `mAP@50-95 = 0.8825 ± 0.0016` (thắng Baseline `3/3` seeds), `AP_medium = 0.7833 ± 0.0069` (`+0.0159`), Bootstrap `p = 0.0015`. Checkpoint tốt nhất trên Modal: `/vol/checkpoints/rfdetr_v5_wiou_matcher_s7/best_soup.pth` (`0.8836`).

## 5. Bảo mật & Trạng thái hiện tại
- **Bảo mật:** Đọc toàn bộ secrets từ `.env` / biến môi trường (fail-fast ở `prod`), kiểm tra magic bytes ảnh upload tại `/api/scan`, hỗ trợ `GET /health` và trả cả `message` lẫn `error` tại `/api/recipe/*`.
- **Trạng thái hiện tại:** Đã xóa thư mục Flask cũ (`be_nckh/`). `backend_recomendation_system/` pass **`6/6` tests** (`ApiContractIntegrationTest`, `TextNormalizerTest`, `InitDatabaseSqlValidationTest`); `frontend_recomendation_system/` pass **`flutter analyze` (0 issues)** và **`flutter test` (1/1 passed)**. Chưa kiểm thử runtime với MySQL `nckh` thật và `food-ai-service` thật. Chi tiết tại [`docs/07_IMPLEMENTATION_STATUS.md`](docs/07_IMPLEMENTATION_STATUS.md).
