# 09. Hướng dẫn Cài đặt, Chạy Hệ thống & Troubleshooting (Windows PowerShell)

---

## 1. Yêu cầu môi trường

- **MySQL / MariaDB** (XAMPP hoặc MySQL Server, database `nckh`)
- **Java 17 (LTS) & Maven** (cho `backend_recomendation_system/`)
- **Python 3.10+** (cho `generate_init_sql.py` và `food-ai-service`)
- **Flutter SDK** hỗ trợ Dart `^3.11.1` (cho `frontend_recomendation_system/`)

---

## 2. Khởi tạo Database (`nckh`)

File SQL khởi tạo hoàn chỉnh từ đầu tới cuối nằm tại [`backend_recomendation_system/database/init_database.sql`](../backend_recomendation_system/database/init_database.sql) (tự tạo database `nckh`, tạo đủ 7 bảng chuẩn hóa, nạp 5 danh mục, 47 nguyên liệu kèm đủ 32 alias tiếng Anh của `RF-DETR`, 96 công thức khớp 96 ảnh tại `backend_recomendation_system/static/images/`, 498 định lượng và 148 bước nấu):

- **Cách 1 — MySQL Workbench / DBeaver / phpMyAdmin:** Mở file `backend_recomendation_system/database/init_database.sql` và chạy toàn bộ script từ đầu tới cuối.
- **Cách 2 — Terminal (MySQL / MariaDB CLI):**
  ```powershell
  Get-Content backend_recomendation_system\database\init_database.sql -Raw | mysql -u root -p --default-character-set=utf8mb4
  ```
- **Sinh lại script sau khi chỉnh sửa `data_book.json`:**
  ```powershell
  python backend_recomendation_system\database\generate_init_sql.py
  ```

---

## 3. Chạy Backend (`backend_recomendation_system` — Java Spring Boot)

Tạo `backend_recomendation_system/.env` (tham khảo [`.env.example`](../backend_recomendation_system/.env.example)):
```env
SERVER_PORT=5000
DB_URL=jdbc:mysql://localhost:3306/nckh?useUnicode=true&characterEncoding=utf8&serverTimezone=Asia/Ho_Chi_Minh
DB_USERNAME=root
DB_PASSWORD=
AI_SERVICE_BASE_URL=http://127.0.0.1:8000
VISION_API_ENDPOINT=http://127.0.0.1:8000/api/ai/analyze-image
AI_SERVICE_TIMEOUT=60
API_PUBLIC_URL=http://127.0.0.1:5000
```
Chạy server trong `backend_recomendation_system/`:
```powershell
cd backend_recomendation_system
mvn spring-boot:run
```
Kiểm tra: `http://127.0.0.1:5000/health`, `http://127.0.0.1:5000/swagger/`, `http://127.0.0.1:5000/api/recipes`.

---

## 4. Chạy AI Service (`food-ai-service`)

- Repo tách riêng (`https://github.com/maikhang160504/food-ai-service.git`, branch `main`), mặc định port `8000` (hoặc trỏ `AI_SERVICE_BASE_URL` tới endpoint Modal).
- Nếu chưa bật AI Service: `POST /api/recipe/suggest` vẫn hoạt động nhờ DB fallback ranking; `POST /api/scan` và Chat RAG cần AI Service phản hồi.

---

## 5. Chạy Frontend (`frontend_recomendation_system`)

```powershell
cd frontend_recomendation_system
flutter pub get
```
- **Web / Chrome:** `flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5000`
- **Android Emulator / Thiết bị thật:**
  ```powershell
  adb reverse tcp:5000 tcp:5000
  flutter run --dart-define=API_BASE_URL=http://127.0.0.1:5000
  ```
- **Kiểm tra static analysis & test:** `flutter analyze` và `flutter test`.

---

## 6. Known Issues & Troubleshooting

| Vấn đề | Nguyên nhân / Chi tiết | Cách xử lý |
|---|---|---|
| Không kết nối được DB khi khởi động | Thiếu hoặc sai thông tin trong `backend_recomendation_system/.env` | Kiểm tra `DB_URL`, `DB_USERNAME`, `DB_PASSWORD` và đảm bảo đã nạp `init_database.sql` |
| Quét ảnh trả `matched: false` | Nhãn tiếng Anh chưa có trong `ingredients.aliases` | Nạp lại [`init_database.sql`](../backend_recomendation_system/database/init_database.sql) (đã điền sẵn đủ 32 lớp `RF-DETR`) |
| Lỗi `FOR UPDATE OF` trên MariaDB | Hibernate sinh cú pháp JPQL không tương thích MariaDB | Đã dùng native `SELECT ... FOR UPDATE` trong `PantryItemRepository` |
| Android Emulator không kết nối được `127.0.0.1:5000` | `ApiClient` gọi thẳng `ApiConfig.baseUrl` | Chạy `adb reverse tcp:5000 tcp:5000` hoặc truyền `--dart-define=API_BASE_URL=http://10.0.2.2:5000` |
