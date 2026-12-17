# Kiến trúc Frontend (`frontend_recomendation_system` — Flutter Feature-First)

> Tài liệu mô tả cấu trúc **Feature-First** thực tế trong `frontend_recomendation_system/lib/` phục vụ phát triển giao diện rõ ràng, tách biệt theo từng nghiệp vụ và giữ đồng bộ API với `backend_recomendation_system`.

---

## 1. Tech Stack (`pubspec.yaml`)

- **Dart SDK:** `^3.11.1`
- **Routing:** `go_router: ^14.8.1`
- **HTTP Client:** `http: ^1.2.2`
- **Local Storage:** `shared_preferences: ^2.3.3`
- **Media & UI:** `image_picker: ^1.1.2`, `flutter_svg: ^2.0.17`, `flutter_markdown: ^0.7.6`, `google_fonts: ^6.1.0`

---

## 2. Cấu trúc thư mục Feature-First (`frontend_recomendation_system/lib/`)

```text
frontend_recomendation_system/lib/
├── main.dart                                  # Entrypoint gọi runApp(const MyApp())
├── app/
│   ├── app.dart                               # MyApp (MaterialApp.router)
│   └── router/app_router.dart                 # AppRoutes + GoRouter
├── core/
│   ├── config/api_config.dart                 # ApiConfig (baseUrl, paths, buildUri)
│   ├── network/api_client.dart                # ApiClient HTTP dùng chung (không fallback đa host)
│   └── utils/
│       ├── ingredient_match_utils.dart
│       └── recipe_image_utils.dart
├── shared/
│   └── widgets/
│       ├── app_bottom_nav_bar.dart
│       └── app_header_bar.dart
└── features/
    ├── home/                                  # Trang chủ (home.dart + presentation/screens/home_screen.dart)
    ├── ingredient/                            # Nguyên liệu & danh mục (data/models, data/services)
    ├── recipe/                                # Công thức & gợi ý món (data/models, data/services, presentation/screens)
    ├── scan/                                  # Quét ảnh & lịch sử quét (data/models, data/services, presentation/screens)
    ├── chat/                                  # Trợ lý AI Chat (data/models, data/services, presentation/screens)
    └── profile/                               # Hồ sơ, cài đặt, thông báo (presentation/screens)
```

Mỗi feature cung cấp một barrel export ở gốc feature (`home.dart`, `ingredient.dart`, `recipe.dart`, `scan.dart`, `chat.dart`, `profile.dart`) để các module khác giao tiếp qua ranh giới rõ ràng.

---

## 3. Hệ thống Routes (`lib/app/router/app_router.dart`)

`initialLocation` hiện tại là `/recipe`.

### Tab chính trong `ShellRoute` (có `AppHeaderBar` & `AppBottomNavBar`)
| Index | Path | Screen | Tiêu đề |
|---|---|---|---|
| `0` | `/home` | `HomeScreen` | Trang chủ |
| `1` | `/search` | `SearchScreen` | Quét |
| `2` | `/recipe` | `RecipeScreen` | Công thức |
| `3` | `/favorites` | `FavoritesScreen` | Chat AI |
| `4` | `/profile` | `ProfileScreen` | Hồ sơ |

### Routes ngoài `ShellRoute`
- `/settings` → `SettingsScreen`
- `/detail-recipe/:recipeId` (query `matched`, `missing`) → `DetailRecipeScreen`
- `/detail-step/:recipeId` (query `step`) → `DetailStepScreen`
- `/notification` → `NotificationScreen`
- `/history-recognize` → `HistoryRecognizeScreen`

*(Các route `/search` và `/favorites` trỏ trực tiếp tới `ScanScreen` và `ChatScreen`; các file wrapper/stub rỗng đã được loại bỏ, đồng thời `RecipeSuggestion` & `AlternativeRecipe` được đặt đúng về `features/recipe/data/models/recipe_suggestion.dart` để giữ phụ thuộc 1 chiều `scan → recipe`.)*

---

## 4. Tầng Data Services & Kết nối Backend

| Feature | Service | Endpoints sử dụng | Cơ chế Base URL |
|---|---|---|---|
| `ingredient` | `IngredientApiService` | `/api/ingredients`, `/api/categories` | `ApiClient` → `ApiConfig.baseUrl` |
| `recipe` | `RecipeService` | `/api/recipes` (`/random`, list, detail) | `ApiClient` → `ApiConfig.baseUrl` |
| `recipe` | `RecipeSuggestionApiService` | `POST /api/recipe/suggest` | `ApiClient` → `ApiConfig.baseUrl` (timeout 45s) |
| `scan` | `ScanApiService` | `POST /api/scan` (`multipart/form-data`, header `X-User-Id`) | `ApiClient` → `ApiConfig.baseUrl` (timeout 60s) |
| `scan` | `ScanLocalStorageService` | — | Lưu lịch sử quét trên máy qua `shared_preferences` |
| `chat` | `ChatService` | `/api/chat/sessions`, `/api/chat/sessions/<id>/messages` | `ApiClient` → `ApiConfig.baseUrl` |

### Cấu hình `ApiConfig` (`lib/core/config/api_config.dart`) & `ApiClient` (`lib/core/network/api_client.dart`)
- Truyền lúc chạy/build bằng `--dart-define=API_BASE_URL=http://...`.
- Nếu không truyền: Web dùng `http://localhost:5000`; Mobile dùng `http://127.0.0.1:5000` (phù hợp `adb reverse tcp:5000 tcp:5000`, có thể truyền `--dart-define=API_BASE_URL=http://10.0.2.2:5000` cho Android Emulator).
- Toàn bộ feature services dùng chung `ApiClient` gọi thẳng `ApiConfig.baseUrl` và parse đúng REST JSON contract (`data`, `pagination`, `user_message`/`assistant_message`), không còn vòng lặp fallback đa host hay đoán nhiều schema trùng lặp; `RecipeItem` và `RecipeApiService` đã được hợp nhất vào `Recipe` và `RecipeService`.

---

## 5. Tài liệu liên quan
- [`AGENTS.md`](../../AGENTS.md)
- [`PROJECT_CONTEXT.md`](../../PROJECT_CONTEXT.md)
- [`docs/03_API_SPEC.md`](../../docs/03_API_SPEC.md)
- [`docs/09_SETUP_AND_RUN.md`](../../docs/09_SETUP_AND_RUN.md)
