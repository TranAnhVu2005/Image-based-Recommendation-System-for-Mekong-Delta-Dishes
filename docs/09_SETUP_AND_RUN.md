# 09. Hướng dẫn Cài đặt, Chạy Hệ thống & Troubleshooting (Windows PowerShell)

---

## 1. Yêu cầu môi trường

- **MySQL / MariaDB** (XAMPP hoặc MySQL Server, database `nckh`)
- **Java 17 (LTS) & Maven** (cho `backend_recomendation_system/` khi chuyển đổi)
- **Python 3.10+** (khuyến nghị `3.11`, cho `be_nckh/` và `food-ai-service`)
- **Flutter SDK** hỗ trợ Dart `^3.11.1` (cho `fe_nckh/`)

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

## 3. Chạy Backend

> Chỉ chạy **một trong hai** Backend (`be_nckh` hoặc `backend_recomendation_system`) trên port `5000` tại một thời điểm.

### 3A. Chạy `be_nckh` (Flask — Baseline hiện tại)
```powershell
cd be_nckh
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```
Tạo `be_nckh/.env`:
```env
FLASK_ENV=development
FLASK_HOST=0.0.0.0
FLASK_PORT=5000
FLASK_DEBUG=True
DATABASE_URL=mysql+pymysql://root:@localhost:3306/nckh
AI_SERVICE_BASE_URL=http://127.0.0.1:8000
VISION_API_PROVIDER=food_ai_service
VISION_API_ENDPOINT=http://127.0.0.1:8000/api/ai/analyze-image
AI_SERVICE_TIMEOUT=60
API_PUBLIC_URL=http://127.0.0.1:5000
```
Chạy server: `python run.py` → kiểm tra `http://127.0.0.1:5000/swagger/` và `http://127.0.0.1:5000/api/recipe/health`.

### 3B. Chạy `backend_recomendation_system` (Java Spring Boot — Sau khi khởi tạo)
Tạo `backend_recomendation_system/.env`:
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
.\mvnw.cmd spring-boot:run
```

---

## 4. Chạy AI Service (`food-ai-service`)

- Repo tách riêng (`https://github.com/maikhang160504/food-ai-service.git`, branch `main`), mặc định port `8000` (hoặc trỏ `AI_SERVICE_BASE_URL` tới endpoint Modal).
- Nếu chưa bật AI Service: `POST /api/recipe/suggest` vẫn hoạt động nhờ DB fallback ranking; `POST /api/scan` và Chat RAG cần AI Service phản hồi.

---

## 5. Chạy Frontend (`fe_nckh`)

```powershell
cd fe_nckh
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
| Kết nối DB sai mật khẩu ở Flask | `be_nckh/app/config.py` fallback `root:161104` khi thiếu `DATABASE_URL` | Luôn tạo `.env` với thông tin DB đúng |
| `GET /health` trả `404` ở Flask | `be_nckh` chưa có route `/health` ở root | Dùng `/api/recipe/health` ở Flask; `backend_recomendation_system` sẽ bổ sung `/health` |
| Quét ảnh trả `matched: false` | Nhãn tiếng Anh (`tomato`, `chickenegg`...) chưa có trong `ingredients.aliases` | Bổ sung `aliases` trong bảng `ingredients` cho đủ 32 lớp |
| Lỗi `FOR UPDATE OF` trên MariaDB (Spring Boot) | Hibernate sinh cú pháp JPQL không tương thích MariaDB | Dùng native `SELECT ... FOR UPDATE` như quy định tại `02_DATABASE.md` |
| Chat trên Android Emulator lỗi kết nối | `ChatService` dùng `ApiConfig.baseUrl`, không dùng `candidateBaseUrls` | Chạy `adb reverse tcp:5000 tcp:5000` hoặc truyền `--dart-define=API_BASE_URL=http://10.0.2.2:5000` |
