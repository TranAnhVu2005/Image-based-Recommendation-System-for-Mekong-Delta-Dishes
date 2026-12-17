# PROJECT_CONTEXT.md — Ngữ cảnh dự án (`TSV2026-122`)

> Tóm tắt nhanh cho AI Agent (giữ gọn ≤ 130 dòng theo chuẩn `AGENTS.md`). Chi tiết nằm tại `docs/01_OVERVIEW.md`–`docs/09_SETUP_AND_RUN.md`. Mã nguồn và `be_nckh/database.sql` là nguồn xác nhận thực tế.

## 1. Mục tiêu & Kiến trúc 3 tầng
- **Đề tài `TSV2026-122`:** *Gợi ý công thức nấu ăn dựa trên hình ảnh cho các món ăn truyền thống khu vực Đồng bằng sông Cửu Long* (Trường CNTT&TT — ĐH Cần Thơ, `05/2026 – 10/2026`).
- **Kiến trúc 3 tầng tách rời:**
  1. **Frontend (`fe_nckh/`):** Flutter Mobile/Web App (`Dart ^3.11.1`, `GoRouter`), giao tiếp REST JSON qua port `5000`.
  2. **Backend (`be_nckh/` hiện hành → `backend_recomendation_system/` mục tiêu chuyển đổi):**
     - Hiện hành: Flask `2.3.3` + SQLAlchemy `2.0.37` + MySQL `nckh`.
     - Đích chuyển đổi: **Java Spring Boot Modular Monolith** (tham chiếu kiến trúc đồ án *TOEIC E-Learning*), giữ nguyên **100% REST JSON Contract (`snake_case`)** và schema MySQL `nckh` để không phá vỡ `fe_nckh`.
  3. **AI Service (`food-ai-service`, repo riêng):** FastAPI + `RF-DETR-Medium v5` + RAG (Qwen 2.5), port `8000` hoặc Modal Cloud (fork `maikhang160504/food-ai-service.git`, chưa clone vào workspace này).

## 2. Công nghệ & Entry Points
- **Backend mục tiêu (`backend_recomendation_system/`, đã khởi tạo & pass test H2):** Java 17, Spring Boot `3.5.6`, Maven, Spring Data JPA (Hibernate, `default_batch_fetch_size=50`), Caffeine Cache, GZIP, `RestClient`, `springdoc-openapi`, MySQL `nckh`, `server.port=5000`.
  - 6 module nghiệp vụ: `ingredient`, `recipe`, `scan`, `suggestion`, `pantry`, `chat`, cùng `common/`, `config/`, `entity/`, `repository/`, `security/`.
- **Backend hiện hành (`be_nckh/`):** `run.py` → `app/__init__.py`, 6 route blueprints (`ingredient_routes`, `recipe_routes`, `scan_routes`, `pantry_routes`, `chat_routes`, `recipe_suggestion_routes`), Swagger `/swagger/` & `/apispec.json`.
- **Frontend (`fe_nckh/`):** Kiến trúc **Feature-First** (`app/`, `core/`, `shared/`, `features/{home,ingredient,recipe,scan,chat,profile}`), `lib/main.dart` → `lib/app/app.dart` → `lib/app/router/app_router.dart` (`ShellRoute` 5 tab + 6 standalone routes), `lib/core/config/api_config.dart` + `lib/core/network/api_client.dart`.

## 3. Bản đồ dữ liệu (`nckh`) & Nghiệp vụ cốt lõi
- **7 bảng MySQL (`be_nckh/database.sql`):** `ingredient_categories` (5), `ingredients` (47, có `aliases` JSON), `recipes` (96), `recipe_ingredients` (498), `recipe_steps` (148), `pantry_items` (unique `(user_id, ingredient_id)`), `scan_sessions` (lưu `raw_detections`, `matched_ingredients`, `recipe_suggestion`).
- **Luồng nghiệp vụ cần port 1-1 sang Spring Boot:**
  - **Scan (`POST /api/scan`):** Upload ảnh `multipart/form-data` → gọi `food-ai-service /api/ai/analyze-image` → chuẩn hóa Unicode NFD bỏ dấu khớp `ingredients.name` & `aliases` (`ScanService._match_ingredients`) → gợi ý công thức (`limit=30`) → lưu `scan_sessions`.
  - **Suggestion (`POST /api/recipe/suggest`):** Query ứng viên từ MySQL + lọc `preferences` (`difficulty`, `cook_time_max`, `cuisine_type`, `diet_tags`) → gọi AI RAG `/api/ai/recipe-suggest` → fallback DB ranking (`0.8 * coverage + 0.2 * availability`, ngưỡng similarity `>= 0.72`).
  - **Chat (`POST /api/chat/sessions/{id}/messages`):** Nạp 96 công thức kèm steps làm ngữ cảnh RAG → gọi `/api/ai/chat/sessions/{id}/messages` (Phase 1 lưu session in-memory giống Flask; Phase 2 đề xuất lưu MySQL).
  - **Pantry (`/api/pantry`):** Quản lý nguyên liệu tủ lạnh theo `X-User-Id` (fallback `user_id` query → `'anonymous'`).

## 4. Mô hình AI đã chốt (`RF-DETR-Medium v5`)
- **Stack:** `RF-DETR-Medium` (`rfdetr==1.11.2`, `torch==2.6.0`, `torchvision==0.21.0`, `640×640`, `33.60M` Params, `39.09` GFLOPs), `conf = 0.55`, `32` lớp nguyên liệu tiếng Anh (`beef`..`tomato`).
- **Cải tiến:** `WIoU-v3` (`α=1.9, δ=3.0`) + `EMA Greedy Weight Soup` (`best_soup.pth` load chuẩn bằng `RFDETRMedium.from_checkpoint`, **0% inference overhead**).
- **Kết quả (3 seeds `42/7/123`):** `mAP@50-95 = 0.8825 ± 0.0016` (thắng Baseline `3/3` seeds), `AP_medium = 0.7833 ± 0.0069` (`+0.0159`), Bootstrap `p = 0.0015`. Checkpoint tốt nhất trên Modal: `/vol/checkpoints/rfdetr_v5_wiou_matcher_s7/best_soup.pth` (`0.8836`).

## 5. Bảo mật, Điểm lệch đã biết (Known Gaps) & Trạng thái
- **Điểm cần khắc phục khi chuyển sang Spring Boot:**
  1. `be_nckh/app/config.py` còn fallback mật khẩu DB hardcoded (`root:161104`) → Spring Boot bắt buộc đọc env, fail-fast nếu thiếu ở `prod`.
  2. `be_nckh` thiếu `GET /health` ở root (chỉ có `/api/recipe/health`) và `be_nckh/.env.example` thiếu `AI_SERVICE_BASE_URL`, `API_PUBLIC_URL`.
  3. `ChatService._ensure_ai_session` ở Flask tạo session AI không đồng bộ `session_id`; Spring Boot cần truyền/đồng bộ rõ.
  4. `recipe_suggestion_routes.py` trả key lỗi `error` thay vì `message` → Spring Boot nên trả cả `message` và `error` tại `/api/recipe/*` để tương thích tuyệt đối.
- **Trạng thái hiện tại:** Đã hoàn thiện `backend_recomendation_system/` (6 modules + `database/init_database.sql` + `static/images/` 96 ảnh) và pass `6/6` tests (`ApiContractIntegrationTest`, `TextNormalizerTest`, `InitDatabaseSqlValidationTest`). `fe_nckh/` đã chuẩn hóa Feature-First + `ApiClient` (`flutter analyze` 0 issues, `flutter test` 1/1 passed). Chưa kiểm thử runtime với MySQL `nckh` thật và `food-ai-service` thật. Chi tiết tại [`docs/07_IMPLEMENTATION_STATUS.md`](docs/07_IMPLEMENTATION_STATUS.md).
