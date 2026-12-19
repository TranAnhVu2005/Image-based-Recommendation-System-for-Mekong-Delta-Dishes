# Frontend — Bếp Quê (`TSV2026-122`)

Ứng dụng di động/web **Bếp Quê** xây dựng bằng **Flutter** (`Dart ^3.11.1`) theo kiến trúc **Feature-First** và ngôn ngữ thiết kế **"Ấm áp Miền Tây"** (`Lora` + `Be Vietnam Pro`, bảng màu `#2D5A3D` / `#C86D3B` / `#FAF6EF`), kết nối REST JSON (`snake_case`) với `backend_recomendation_system` (port `5000`).

## 1. Tính năng chính

- **Trang chủ (`/home`):** Thẻ kêu gọi quét ảnh 2 tầng, hàng chip danh mục món (`Tất cả`, `Món kho`, `Canh`, `Món xào`, `Món chiên`, `Dễ nấu`) và danh sách gợi ý hôm nay.
- **Kho công thức (`/recipe`):** 96 món ăn truyền thống ĐBSCL, tìm kiếm, lọc độ khó / nổi bật / nguyên liệu và xem chi tiết hướng dẫn nấu từng bước cùng linh vật **Opop** (`/detail-recipe/:recipeId`, `/detail-step/:recipeId`).
- **Quét nguyên liệu (`/scan`):** Chụp trực tiếp bằng **In-App Camera** (`InAppCameraScreen`, plugin `camera: ^0.11.0+2` khắc phục lỗi màn hình đen MIUI/HyperOS) hoặc chọn từ thư viện, vẽ khung nhận diện `ScanBoundingBoxOverlay`, lưu vào tủ bếp và xem lịch sử (`/history-recognize`).
- **Tủ bếp của tôi (`/pantry`):** Quản lý nguyên liệu sẵn có (header `X-User-Id`), minh họa `assets/img/shelf.png`, sheet thêm nhanh `PantryAddIngredientSheet` và gợi ý món nấu được ngay.
- **Chatbox Opop (`/chat`):** Trợ lý nấu ăn **Opop** gắn ngữ cảnh Tủ bếp, hiển thị phản hồi dạng **typewriter streaming** kèm thẻ món ăn gợi ý tương tác.

## 2. Cấu trúc thư mục (`lib/`)

```text
frontend_recomendation_system/lib/
├── main.dart                     # Nạp EnvConfig.load() rồi khởi chạy MyApp
├── app/                          # MyApp & GoRouter (StatefulShellRoute 5 tab + 3 standalone routes)
├── core/                         # AppAssets, EnvConfig, ApiConfig, ApiClient, AppTheme, utils
├── shared/widgets/               # AppHeaderBar, AppBottomNavBar, AppScreenBackground, AppFeastBannerCard
└── features/                     # 6 features độc lập kèm barrel export
    ├── home/                     # Trang chủ
    ├── ingredient/               # Nguyên liệu & danh mục
    ├── pantry/                   # Tủ bếp của tôi (+ PantryAddIngredientSheet)
    ├── recipe/                   # Kho công thức, chi tiết & hướng dẫn từng bước (linh vật Opop)
    ├── scan/                     # Quét ảnh AI (+ InAppCameraScreen, ScanBoundingBoxOverlay, lịch sử)
    └── chat/                     # Chatbox Opop (typewriter streaming + pantry-aware)
```

## 3. Cài đặt & Cấu hình

```powershell
cd frontend_recomendation_system
Copy-Item .env.example .env   # Chỉnh API_BASE_URL (mặc định http://127.0.0.1:5000)
flutter pub get
```

Thứ tự ưu tiên cấu hình: `--dart-define=API_BASE_URL=...` → `.env` → mặc định theo nền tảng.

## 4. Chạy ứng dụng

- **Web / Chrome:**
  ```powershell
  flutter run -d chrome
  ```
- **Android Emulator / Thiết bị thật:**
  ```powershell
  adb reverse tcp:5000 tcp:5000
  flutter run
  ```

## 5. Kiểm thử & Phân tích mã nguồn

```powershell
flutter analyze --no-pub
flutter test --no-pub
```

## 6. Tài liệu liên quan

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — Chi tiết kiến trúc Feature-First, routes & tầng service
- [`docs/UI_DESIGN_SYSTEM.md`](docs/UI_DESIGN_SYSTEM.md) — Hệ thống thiết kế UI/UX **Bếp Quê**
