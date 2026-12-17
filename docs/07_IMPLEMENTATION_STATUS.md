# 07. Bảng kiểm Tiến độ Chuyển đổi & Kiểm chứng (`TSV2026-122`)

> Cập nhật trạng thái thực tế của các thành phần trong workspace và bảng đối chiếu Parity khi chuyển Backend từ `be_nckh` (Flask) sang `backend_recomendation_system` (Java Spring Boot Modular Monolith).

---

## 1. Trạng thái tổng thể các thành phần

| Thành phần | Trạng thái hiện tại | Ghi chú |
|---|---|---|
| **Tài liệu thiết kế (`docs/01`–`09`)** | **Hoàn tất** | Chuẩn hóa theo kiến trúc Modular Monolith (tham chiếu TOEIC E-Learning) |
| **Backend Flask (`be_nckh/`)** | **Baseline nguyên trạng** | 34 endpoints + Swagger `/swagger/`, không chỉnh sửa |
| **Backend Spring Boot (`backend_recomendation_system/`)** | **Đã triển khai & Pass H2 Tests** | Java 17 + Spring Boot `3.5.6`, 6 modules + core + `database/init_database.sql` + `static/images/` (96 ảnh), `6/6` tests PASS |
| **Frontend Flutter (`fe_nckh/`)** | **Đã refactor Feature-First & Pass Analyze/Test** | Kiến trúc `app/`, `core/`, `shared/`, `features/` (6 features); `flutter analyze`: 0 issues, `flutter test`: 1/1 passed |
| **AI Service (`food-ai-service`)** | **Chưa clone vào workspace này** | Model `RF-DETR-Medium v5` (`best_soup.pth`) đã hoàn tất huấn luyện & đánh giá |

---

## 2. Parity Matrix: `be_nckh` (Flask) → `backend_recomendation_system` (Spring Boot)

| Module / Nhóm | Endpoints | Flask (`be_nckh`) | Spring Boot (`backend_recomendation_system`) | Kiểm thử MockMvc (H2) |
|---|---|---|---|---|
| **Core & Config** | `/swagger/`, `/apispec.json`, `/health`, `GlobalExceptionHandler` | Đã có (thiếu `/health`) | [x] Đã cài đặt | [x] Pass (`/health`) |
| **Module `ingredient`** | `GET/POST/PUT/DELETE /api/ingredients/**`, `/api/categories/**` | Đã có (15 endpoints) | [x] Đã cài đặt | [x] Pass (`POST/GET`) |
| **Module `recipe`** | `GET/POST/PUT/DELETE /api/recipes/**` (+ `ingredients`, `steps`) | Đã có (14 endpoints) | [x] Đã cài đặt | [x] Pass (`POST`) |
| **Module `pantry`** | `GET/POST /api/pantry`, `DELETE /api/pantry/{id}` | Đã có (3 endpoints) | [x] Đã cài đặt | [x] Pass (`POST/GET/DELETE`) |
| **Module `suggestion`** | `POST /api/recipe/suggest`, `GET /api/recipe/detail/{id}`, `/health` | Đã có (3 endpoints) | [x] Đã cài đặt | [x] Pass (DB fallback) |
| **Module `scan`** | `POST /api/scan`, `GET /api/scan/{id}` | Đã có (2 endpoints) | [x] Đã cài đặt | [x] Pass (mock Vision) |
| **Module `chat`** | `POST/GET/DELETE /api/chat/sessions/**` | Đã có (5 endpoints) | [x] Đã cài đặt | [x] Pass (fallback) |

---

## 3. Lịch sử cập nhật & Kiểm chứng

- **2026-12-16 (Tài liệu):** Xây dựng hoàn chỉnh bộ tài liệu `AGENTS.md`, `PROJECT_CONTEXT.md` (≤ 130 dòng) và `docs/01_OVERVIEW.md`–`09_SETUP_AND_RUN.md`.
- **2026-12-16 (Refactor `backend_recomendation_system/`):**
  - Khởi tạo hoàn chỉnh ứng dụng **Spring Boot `3.5.6` Modular Monolith** tại `backend_recomendation_system/` (`pom.xml`, `common/`, `config/`, `security/`, `entity/`, `repository/`, 6 `module/`).
  - Chạy `mvn -f backend_recomendation_system\pom.xml test -o`: **BUILD SUCCESS**, `Tests run: 5, Failures: 0, Errors: 0, Skipped: 0` (`TextNormalizerTest`: 4 passed; `ApiContractIntegrationTest`: 1 passed trên H2 MySQL mode, mock `AiServiceClient`).
  - **Giới hạn chưa kiểm thử:** Chưa chạy `backend_recomendation_system` kết nối trực tiếp tới MySQL `nckh` thật, `fe_nckh` thật và `food-ai-service` thật.
- **2026-12-16 (Kiểm tra & Refactor Feature-First `fe_nckh/`):**
  - Chạy `flutter pub get` tạo `.dart_tool/package_config.json` (tải `90` dependencies, giải quyết toàn bộ lỗi thiếu SDK/package trong IDE).
  - Tái cấu trúc toàn bộ `fe_nckh/lib/` sang kiến trúc **Feature-First**: `app/` (`app.dart`, `router/app_router.dart`), `core/` (`config/api_config.dart`, `utils/`), `shared/widgets/`, và `features/{home,ingredient,recipe,scan,chat,profile}` kèm barrel exports; bỏ wrapper dư `ServiceDemo`.
  - Cập nhật [widget_test.dart](fe_nckh/test/widget_test.dart) thay thế template counter test cũ bằng smoke test cho `MyApp`.
  - Chạy `flutter analyze` (`No issues found!`) và `flutter test` (`All tests passed!`, `1/1`).
- **2026-12-16 (Siết chặt ranh giới kiến trúc `fe_nckh/` & `backend_recomendation_system/`):**
  - `fe_nckh/`: Xóa `favorites_screen.dart`, `search_screen.dart`, `detail_screen.dart` và route `/detail`; chuyển `RecipeSuggestion` & `AlternativeRecipe` sang `features/recipe/data/models/recipe_suggestion.dart` (phụ thuộc 1 chiều `scan → recipe`); mọi import xuyên feature đi qua barrel công khai.
  - `backend_recomendation_system/`: Xóa `PreferencesRequest.java` dư thừa, chuyển `HealthController` sang `common/controller/`, chuyển `getRecipesForRagContext()` (`@Cacheable`) sang `RecipeService` để `ChatServiceImpl` gọi qua Spring proxy thay vì truy cập trực tiếp `RecipeRepository`.
  - Xác nhận lại cả hai: `flutter analyze` (`No issues found!`), `flutter test` (`1/1 passed`), `mvn -f backend_recomendation_system\pom.xml test -o` (`BUILD SUCCESS`, `5/5 passed`).
- **2026-12-16 (Loại bỏ fallback & trùng lặp kiến trúc `fe_nckh/` & `backend_recomendation_system/`):**
  - `fe_nckh/`: Tạo `core/network/api_client.dart` (`ApiClient`) gọi thẳng `ApiConfig.baseUrl`; bỏ `candidateBaseUrls` và các vòng lặp `_getWithFallback` ở 5 services; hợp nhất `RecipeItem` và `RecipeApiService` vào `Recipe` và `RecipeService` (cập nhật `HomeScreen` + barrel `recipe.dart`); bỏ `scanDemo()`, `_fetchIngredientsFallback`, `_fetchStepsFallback` và multi-key guessing trong `RecipeService` / `ChatService`.
  - `backend_recomendation_system/`: Xóa `ImageMagicByteValidator.guessMimeTypeByExtension` không dùng; đơn giản hóa `AiServiceClient.buildEndpoint` và log cảnh báo rõ ràng tại `ensureAiSession`.
  - Kiểm chứng sau chỉnh sửa: `flutter analyze` (`No issues found!`), `flutter test` (`1/1 passed`), `mvn -f backend_recomendation_system\pom.xml test -o` (`BUILD SUCCESS`, `5/5 passed`).
- **2026-12-17 (Chuẩn hóa DB & Static Assets tại `backend_recomendation_system/`):**
  - Đổi tên thư mục `be_spring/` → `backend_recomendation_system/` và cập nhật toàn bộ tài liệu + `application.properties`.
  - Di chuyển `src/images/` → `static/images/` (96 ảnh `.jpg`, phục vụ trực tiếp qua `/static/images/*`) và `src/data_book.json` → `database/data_book.json` để giữ `src/` đúng chuẩn Maven (`main/`, `test/`).
  - Tạo [`database/generate_init_sql.py`](../backend_recomendation_system/database/generate_init_sql.py) và sinh [`database/init_database.sql`](../backend_recomendation_system/database/init_database.sql): tự tạo DB `nckh`, đủ 7 bảng chuẩn hóa khớp 100% JPA entities (`ddl-auto=validate`), bổ sung đủ `32` alias tiếng Anh `RF-DETR` + từ đồng nghĩa Nam Bộ, sửa 18 lỗi OCR/Unicode NFD, gắn `is_popular` (12) & `is_featured` (8).
  - Bổ sung `InitDatabaseSqlValidationTest` và chạy `mvn -f backend_recomendation_system\pom.xml test -o`: **`BUILD SUCCESS`**, **`6/6` tests PASS**.
