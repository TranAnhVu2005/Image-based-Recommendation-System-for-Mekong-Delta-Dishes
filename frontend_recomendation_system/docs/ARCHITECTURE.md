# Kiến trúc Frontend (`frontend_recomendation_system` — Flutter Feature-First)

> Tài liệu mô tả cấu trúc **Feature-First** thực tế trong `frontend_recomendation_system/lib/` phục vụ phát triển giao diện rõ ràng, tách biệt theo từng nghiệp vụ và giữ đồng bộ API với `backend_recomendation_system`.

---

## 1. Tech Stack (`pubspec.yaml`)

- **Dart SDK:** `^3.11.1`
- **Routing:** `go_router: ^14.8.1`
- **Config (.env):** `flutter_dotenv: ^6.0.2` (nạp từ `frontend_recomendation_system/.env` qua `EnvConfig`)
- **HTTP Client:** `http: ^1.2.2`
- **Local Storage:** `shared_preferences: ^2.3.3`
- **Media & UI:** `image_picker: ^1.1.2`, `flutter_svg: ^2.0.17`, `flutter_markdown: ^0.7.6`, `google_fonts: ^6.1.0`

---

## 2. Cấu trúc thư mục Feature-First (`frontend_recomendation_system/lib/`)

```text
frontend_recomendation_system/lib/
├── main.dart                                  # Entrypoint nạp EnvConfig.load() rồi gọi runApp(const MyApp())
├── app/
│   ├── app.dart                               # MyApp (MaterialApp.router)
│   └── router/app_router.dart                 # AppRoutes + GoRouter
├── core/
│   ├── config/
│   │   ├── app_assets.dart                    # AppAssets (assets/img/logo.png, background.jpg, banan.jpg)
│   │   ├── env_config.dart                    # EnvConfig (đọc .env qua flutter_dotenv, ưu tiên --dart-define)
│   │   └── api_config.dart                    # ApiConfig (baseUrl, timeouts, paths, buildUri)
│   ├── theme/
│   │   └── app_theme.dart                     # Design System "Ấm áp Miền Tây" (AppColors, AppTextStyles Lora + Be Vietnam Pro, AppDecorations, AppTheme)
│   ├── network/api_client.dart                # ApiClient HTTP dùng chung (không fallback đa host)
│   └── utils/
│       ├── ingredient_icon_utils.dart         # Chuẩn hóa icon 47 nguyên liệu & phân loại 32 lớp dataset AI
│       ├── ingredient_match_utils.dart
│       ├── recipe_format_utils.dart           # Chuẩn hóa độ khó & màu badge tiếng Việt
│       └── recipe_image_utils.dart
├── shared/
│   └── widgets/
│       ├── app_bottom_nav_bar.dart            # Bottom nav 5 tab cốt lõi (nút Camera Quét AI nổi bật ở giữa)
│       ├── app_header_bar.dart                # Header trắng ngà sạch sẽ (`88px`, không ảnh nền), chữ Lora, icon ngữ cảnh, callbacks onHistoryPressed/onSettingsPressed
│       └── app_screen_background.dart         # AppScreenBackground (nền giấy gạo ấm) & AppFeastBannerCard (banner banan.jpg cho nội dung bên dưới)
└── features/
    ├── home/                                  # Trang chủ (home.dart + presentation/screens/home_screen.dart)
    ├── ingredient/                            # Nguyên liệu & danh mục (data/models, data/services)
    ├── pantry/                                # Tủ lạnh nguyên liệu (/api/pantry + gợi ý món từ tủ lạnh — tab chính)
    ├── recipe/                                # Công thức & gợi ý món (data/models, data/services, presentation/screens)
    ├── scan/                                  # Quét ảnh AI (`scan_screen.dart`, `history_recognize_screen.dart`, `widgets/{scan_hero_card,scan_bounding_box_overlay,scan_ingredient_widgets,scan_recipe_suggestion_section}.dart`)
    ├── chat/                                  # Trợ lý AI Chat RAG gắn ngữ cảnh Tủ lạnh (`chat_screen.dart`, `widgets/chat_message_bubble.dart`)
    └── settings/                              # Màn hình Hệ thống & Tiện ích (`settings_screen.dart`, `widgets/settings_widgets.dart`: thống kê bếp, bảng trạng thái 3 tầng Backend & AI Service, lịch sử, đề tài)
```

Mỗi feature cung cấp một barrel export ở gốc feature (`home.dart`, `ingredient.dart`, `pantry.dart`, `recipe.dart`, `scan.dart`, `chat.dart`, `settings.dart`) để các module khác giao tiếp qua ranh giới rõ ràng.

---

## 3. Hệ thống Routes (`lib/app/router/app_router.dart`)

`initialLocation` hiện tại là `/home`.

### Tab chính trong `StatefulShellRoute.indexedStack` (giữ trạng thái từng tab, có `AppHeaderBar` & `AppBottomNavBar`)
| Index | Path | Screen | Tiêu đề | Vai trò |
|---|---|---|---|---|
| `0` | `/home` | `HomeScreen` | Trang chủ (`Bếp Quê`) | Khám phá: tìm kiếm, Hero Banner (`Quét ảnh AI` + `Tủ lạnh`), 32 nguyên liệu AI, món gợi ý |
| `1` | `/recipe` | `RecipeScreen` (hỗ trợ `?ingredient=...`) | Kho công thức | 96 món ăn truyền thống, tìm kiếm & lọc độ khó / nổi bật / nguyên liệu |
| `2` *(Trung tâm)* | `/scan` | `ScanScreen` | Quét nguyên liệu AI | Nút Camera trung tâm nổi bật — nhận diện `RF-DETR-Medium v5`, gợi ý món & lưu nhanh vào tủ lạnh (redirect `/search` → `/scan`) |
| `3` | `/pantry` | `PantryScreen` | Tủ lạnh nguyên liệu | Quản lý nguyên liệu sẵn có (`/api/pantry`) & gợi ý món 1 chạm |
| `4` | `/chat` | `ChatScreen` | Trợ lý Chat AI | Hỏi đáp nấu ăn RAG & thẻ món ăn tương tác (redirect `/favorites` → `/chat`) |

### Routes ngoài `StatefulShellRoute` (4 màn hình chuyên sâu, không hiện bottom nav gây xao nhãng)
- `/detail-recipe/:recipeId` (query `matched`, `missing`) → `DetailRecipeScreen` (kèm thanh CTA dính đáy `Bắt đầu nấu`)
- `/detail-step/:recipeId` (query `step`) → `DetailStepScreen` (chế độ nấu từng bước tập trung, thanh điều hướng `Bước trước / Bước tiếp`)
- `/history-recognize` → `HistoryRecognizeScreen` (mở trực tiếp từ icon Lịch sử trên header tab Quét AI hoặc từ Cài đặt)
- `/settings` → `SettingsScreen` (Hệ thống & Tiện ích: thống kê thật, kiểm tra `/health`, xóa lịch sử quét, thông tin đề tài `TSV2026-122`; route cũ `/profile` tự động redirect về `/settings`)

*(Đã gỡ bỏ hoàn toàn `NotificationScreen` dữ liệu tĩnh giả và tab `ProfileScreen` dư thừa khi Phase 1 chưa có hệ thống tài khoản đăng nhập.)*

---

## 4. Tầng Data Services & Kết nối Backend

| Feature | Service | Endpoints sử dụng | Cơ chế Base URL |
|---|---|---|---|
| `ingredient` | `IngredientApiService` | `/api/ingredients`, `/api/categories` | `ApiClient` → `ApiConfig.baseUrl` |
| `pantry` | `PantryApiService` | `GET/POST /api/pantry`, `DELETE /api/pantry/{id}` (header `X-User-Id`) | `ApiClient` → `ApiConfig.baseUrl` |
| `recipe` | `RecipeService` | `/api/recipes` (`/random`, list + filter `ingredient`, detail) | `ApiClient` → `ApiConfig.baseUrl` |
| `recipe` | `RecipeSuggestionApiService` | `POST /api/recipe/suggest` | `ApiClient` → `ApiConfig.baseUrl` (timeout 45s) |
| `scan` | `ScanApiService` | `POST /api/scan` (`multipart/form-data`, header `X-User-Id`) | `ApiClient` → `ApiConfig.baseUrl` (timeout 60s) |
| `scan` | `ScanLocalStorageService` | — | Lưu lịch sử quét trên máy qua `shared_preferences` |
| `chat` | `ChatService` | `/api/chat/sessions`, `/api/chat/sessions/<id>/messages` (kèm header `X-User-Id` để Backend tự nạp Tủ lạnh) | `ApiClient` → `ApiConfig.baseUrl` |

### Cấu hình `EnvConfig` (`lib/core/config/env_config.dart`), `ApiConfig` & `ApiClient`
- Khai báo biến môi trường trong `frontend_recomendation_system/.env` (copy từ `.env.example`, đã chặn trong `.gitignore`): `API_BASE_URL`, `API_TIMEOUT_SECONDS`, `API_AI_TIMEOUT_SECONDS`, `API_SCAN_TIMEOUT_SECONDS`.
- Thứ tự ưu tiên đọc cấu hình: `--dart-define=API_BASE_URL=...` (cao nhất) → giá trị trong `.env` → mặc định theo nền tảng (Web `http://localhost:5000`, Mobile `http://127.0.0.1:5000`).
- Toàn bộ feature services dùng chung `ApiClient` gọi thẳng `ApiConfig.baseUrl` và các timeout đọc từ `EnvConfig`, parse đúng REST JSON contract (`data`, `pagination`, `user_message`/`assistant_message`).

---

## 5. Tài liệu liên quan
- [`UI_DESIGN_SYSTEM.md`](UI_DESIGN_SYSTEM.md) — Đặc tả hệ thống thiết kế UI/UX **Bếp Quê** ("Ấm áp Miền Tây": 60/30/10, Lora + Be Vietnam Pro, 8pt grid, Peak-End Rule)
- [`AGENTS.md`](../../AGENTS.md)
- [`PROJECT_CONTEXT.md`](../../PROJECT_CONTEXT.md)
- [`docs/03_API_SPEC.md`](../../docs/03_API_SPEC.md)
- [`docs/09_SETUP_AND_RUN.md`](../../docs/09_SETUP_AND_RUN.md)
