# PROJECT_CONTEXT.md — Ngữ cảnh dự án (`TSV2026-122`)

> Tóm tắt nhanh cho AI Agent (giữ gọn ≤ 130 dòng theo chuẩn `AGENTS.md`). Chi tiết nằm tại `docs/01_OVERVIEW.md`–`docs/09_SETUP_AND_RUN.md`. Mã nguồn và `backend_recomendation_system/database/init_database.sql` là nguồn xác nhận thực tế.

## 1. Mục tiêu & Kiến trúc 3 tầng
- **Đề tài `TSV2026-122`:** *Gợi ý công thức nấu ăn dựa trên hình ảnh cho các món ăn truyền thống khu vực Đồng bằng sông Cửu Long* (Trường CNTT&TT — ĐH Cần Thơ, `05/2026 – 10/2026`).
- **Kiến trúc 3 tầng hoàn chỉnh trong monorepo `main_code/`:**
  1. **Frontend (`frontend_recomendation_system/`):** Flutter Mobile/Web App **Bếp Quê** (`Dart ^3.11.1`, `GoRouter`), kiến trúc **Feature-First**, giao tiếp REST JSON (`snake_case`) qua port `5000`.
  2. **Backend (`backend_recomendation_system/`):** **Java 17 + Spring Boot `3.5.6` Modular Monolith**, giữ chuẩn REST JSON `snake_case`, Swagger `/swagger/` & `/apispec.json`, phục vụ ảnh tĩnh `/static/images/*`, tích hợp trực tiếp AI Service kèm fallback DB an toàn.
  3. **AI Service (`ai_service_recomendation_system/`):** FastAPI `v4.0.0` kiến trúc sạch (`core/`, `detectors/`, `rag/`, `api/`, `tests/`, `modal_app.py`, `finetune/`), mặc định `RF-DETR-Medium v5` (`models_weights/rfdetr_best.pth`, `conf=0.55`) + Grounded RAG & Trợ lý **Opop** (`Qwen2.5-7B-Instruct` QLoRA trên Modal GPU `serve_modal_llm.py`, `LLM_PROVIDER=qwen`, `SUGGEST_USE_LLM=false`).

## 2. Công nghệ & Entry Points
- **AI Service (`ai_service_recomendation_system/`):** Python 3.13, FastAPI, `httpx`, Pillow (EXIF transpose), `rfdetr==1.11.2` lazy-load. Entrypoint `run_ai.py` (local), `modal_app.py` (Vision GPU), và `finetune/serve_modal_llm.py` (`Qwen2.5-7B-Instruct` GGUF Q4_K_M trên Modal GPU T4). Tách luồng Scan nhanh (`SUGGEST_USE_LLM=false`) khỏi Chatbox LLM; hỗ trợ offline deterministic RAG (`LLM_PROVIDER=none`) lẫn Gemini/OpenAI/HuggingFace/Ollama/Qwen, tùy chọn Bearer/`X-API-Key` qua `AI_API_KEY`.
- **Backend (`backend_recomendation_system/`):** Java 17, Spring Boot `3.5.6`, Maven, Spring Data JPA (Hibernate, `default_batch_fetch_size=50`, `ddl-auto=validate`), Caffeine Cache, GZIP, `RestClient` (`aiRestClient` + `aiHealthRestClient` timeout 2s), `springdoc-openapi`, MySQL `nckh`, `server.port=5000`.
  - 8 module nghiệp vụ: `auth`, `favorite`, `ingredient`, `recipe`, `scan`, `suggestion`, `pantry`, `chat`, cùng `common/`, `config/`, `entity/`, `repository/`, `security/` (`PasswordHashService`, `JwtTokenService`, `UserIdResolver`), `database/` (`init_database.sql`, `generate_init_sql.py`, `data_book.json`) và `static/images/` (96 ảnh `.jpg`).
- **Frontend (`frontend_recomendation_system/`):** Kiến trúc **Feature-First** (`app/`, `core/`, `shared/`, `features/{auth,home,ingredient,pantry,recipe,scan,chat}`), bắt buộc đăng nhập JWT kèm tùy chọn **Ghi nhớ đăng nhập**, `StatefulShellRoute.indexedStack` 5 tab (`/home`, `/recipe`, trung tâm `/scan`, `/pantry`, `/chat`) + 3 standalone routes (`/detail-recipe/:recipeId`, `/detail-step/:recipeId`, `/history-recognize`); tích hợp `InAppCameraScreen`, `ScanBoundingBoxOverlay`, ảnh `shelf.png` cho **Tủ bếp của tôi** (+ tab **Đi chợ**), linh vật **Opop**, Hẹn giờ nấu ăn, Đọc TTS tiếng Việt và Món yêu thích lưu MySQL.

## 3. Bản đồ dữ liệu (`nckh`) & Nghiệp vụ cốt lõi
- **9 bảng MySQL (`backend_recomendation_system/database/init_database.sql`):** `ingredient_categories` (5), `ingredients` (47, đủ 32 alias tiếng Anh `RF-DETR` + từ đồng nghĩa Nam Bộ), `recipes` (97, gồm món test hẹn giờ 5s `recipe-book-0097`), `recipe_ingredients` (500), `recipe_steps` (150), `pantry_items`, `scan_sessions`, `users` (JWT Auth + `auth_version`) và `favorite_recipes` (unique `(user_id, recipe_id)`).
- **Luồng nghiệp vụ chính:**
  - **Health 3 tầng (`GET /health`):** Backend thăm dò `/health` của AI Service trong 2s (`aiHealthRestClient`), trả `200 OK` kèm trạng thái detector/LLM/RAG corpus (`online: true/false`).
  - **Scan (`POST /api/scan`):** Upload ảnh `multipart/form-data` (kiểm tra magic bytes) → gọi `/api/ai/analyze-image` (ngoài `@Transactional`) nhận `ingredients` + `bbox` + `model` + `inference_time_ms` + `image_size` → chuẩn hóa Unicode NFD khớp `ingredients.name`/`aliases` → gợi ý món → lưu `scan_sessions`.
  - **Suggestion (`POST /api/recipe/suggest`):** Query ứng viên MySQL + lọc `preferences` → gửi danh sách `recipes` động sang `/api/ai/recipe-suggest` → làm giàu `image_url`/metadata MySQL (`source: "ai_rag"`/`"ai_rag_deterministic"`) hoặc fallback DB ranking (`source: "db_fallback"`).
  - **Chat (`POST /api/chat/sessions/{id}/messages`):** Tự động nạp nguyên liệu **Tủ bếp** MySQL theo `X-User-Id` (nếu client không gửi `user_pantry`) + 96 công thức `@Cacheable` → gọi `/api/ai/chat/sessions/{id}/messages`.
  - **Pantry (`/api/pantry`):** Quản lý **Tủ bếp của tôi** theo `X-User-Id`, khóa bi quan bằng native `SELECT ... FOR UPDATE`.

## 4. Mô hình AI đã chốt (`RF-DETR-Medium v5`)
- **Stack:** `RF-DETR-Medium` (`rfdetr==1.11.2`, `torch>=2.6.0`, `640×640`, `33.60M` Params, `39.09` GFLOPs), `conf = 0.55`, `32` lớp nguyên liệu tiếng Anh (`beef`..`tomato`), trọng số triển khai cục bộ `models_weights/rfdetr_best.pth` (từ `best_soup.pth` seed `7`).
- **Cải tiến:** `WIoU-v3` (`α=1.9, δ=3.0`) + `EMA Greedy Weight Soup` (`best_soup.pth` load chuẩn bằng `RFDETRMedium.from_checkpoint`, **0% inference overhead**).
- **Kết quả (3 seeds `42/7/123`):** `mAP@50-95 = 0.8825 ± 0.0016` (thắng Baseline `3/3` seeds), `AP_medium = 0.7833 ± 0.0069` (`+0.0159`), Bootstrap `p = 0.0015`. Checkpoint tốt nhất trên Modal: `/vol/checkpoints/rfdetr_v5_wiou_matcher_s7/best_soup.pth` (`0.8836`).

## 5. Bảo mật & Trạng thái hiện tại
- **Bảo mật:** Đọc toàn bộ secrets từ `.env` / biến môi trường (fail-fast ở `prod`), kiểm tra magic bytes + kích thước ảnh upload, tùy chọn Bearer/`X-API-Key` giữa Backend ↔ AI Service, không commit `.env` hay checkpoint nặng `.pth`/`.ckpt`/`.gguf`.
- **Trạng thái hiện tại:** Đã hoàn thiện & đồng bộ toàn bộ kiến trúc **3 tầng**: `ai_service_recomendation_system/` pass **`32/32` pytest** + live HTTP smoke test trên port `8000`; `backend_recomendation_system/` pass **`6/6` Maven tests** (`ApiContractIntegrationTest`, `TextNormalizerTest`, `InitDatabaseSqlValidationTest`); `frontend_recomendation_system/` pass **`flutter analyze` (0 issues)** và **`flutter test` (`13/13` passed)**. Chi tiết tại [`docs/07_IMPLEMENTATION_STATUS.md`](docs/07_IMPLEMENTATION_STATUS.md).
