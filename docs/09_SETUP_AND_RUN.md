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

## 4. Chạy AI Service (`ai_service_recomendation_system` — FastAPI v4.0.0)

AI Service nằm ngay trong monorepo tại [`ai_service_recomendation_system/`](../ai_service_recomendation_system/README.md), mặc định dùng **`RF-DETR-Medium v5`** (`models_weights/rfdetr_best.pth`, `conf=0.55`) + chế độ RAG offline tất định không cần API key, hỗ trợ chạy trực tiếp cục bộ hoặc triển khai **GPU Serverless trên Modal**.

### Cách 1 — Chạy cục bộ (Windows PowerShell, Python 3.13)
```powershell
cd ai_service_recomendation_system
Copy-Item .env.example .env   # tùy chọn: cấu hình LLM_PROVIDER=gemini & GEMINI_API_KEY
py -3.13 run_ai.py
```
- Mặc định chạy tại `http://127.0.0.1:8000` (Swagger UI: `http://127.0.0.1:8000/docs`, Health: `http://127.0.0.1:8000/health`).
- Kiểm thử tự động AI Service: `py -3.13 -m pytest -v`.

### Cách 2 — Triển khai GPU trên Modal (`RF-DETR-Medium v5` & LLM `Qwen2.5-7B-Instruct` QLoRA)
```powershell
cd ai_service_recomendation_system
modal deploy modal_app.py                     # Deploy Vision RF-DETR-Medium v5
modal deploy finetune/serve_modal_llm.py      # Deploy Chat Opop Qwen2.5-7B-Instruct GGUF Q4_K_M trên GPU T4
```
Sau đó trỏ `AI_SERVICE_BASE_URL` và `VISION_API_ENDPOINT` trong `backend_recomendation_system/.env` tới URL Modal Vision (nếu dùng Vision trên Modal), và cấu hình LLM trong `ai_service_recomendation_system/.env`:
```env
LLM_PROVIDER=qwen
QWEN_API_URL=https://<workspace>--bep-que-qwen25-7b-serve-qwenllmserver-web.us-east.modal.run/chat
QWEN_MODEL=bep-que-qwen25-7b-q4_k_m
QWEN_REQUEST_TIMEOUT=120
SUGGEST_USE_LLM=false
```

> **Cơ chế chịu lỗi (Graceful Degradation):** Nếu tạm tắt AI Service, `GET /health` của Backend vẫn trả `200 OK` kèm `ai_service.online = false`, và `POST /api/recipe/suggest` tự động chuyển sang DB fallback ranking (`source: "db_fallback"`).

---

## 5. Chạy Frontend (`frontend_recomendation_system`)

Tạo `frontend_recomendation_system/.env` từ mẫu [`.env.example`](../frontend_recomendation_system/.env.example) (đã được `.gitignore` chặn commit):
```powershell
cd frontend_recomendation_system
Copy-Item .env.example .env   # nếu chưa có file .env
flutter pub get
```
Chỉnh `API_BASE_URL` (và timeout nếu cần) trong `frontend_recomendation_system/.env`:
```env
API_BASE_URL=http://127.0.0.1:5000
API_TIMEOUT_SECONDS=15
API_AI_TIMEOUT_SECONDS=90
API_SCAN_TIMEOUT_SECONDS=60
```
- **Web / Chrome:** `flutter run -d chrome` (hoặc đặt `API_BASE_URL=http://localhost:5000` trong `.env` / ghi đè bằng `--dart-define=API_BASE_URL=http://localhost:5000`).
- **Android Emulator / Thiết bị thật:**
  ```powershell
  adb reverse tcp:5000 tcp:5000
  flutter run
  ```
  *(Hoặc đổi `API_BASE_URL=http://10.0.2.2:5000` trong `.env` nếu chạy Android Emulator không dùng `adb reverse`, hay `http://<LAN_IP>:5000` cho máy thật.)*
- **Kiểm tra static analysis & test:** `flutter analyze` và `flutter test`.

---

## 6. Known Issues & Troubleshooting

| Vấn đề | Nguyên nhân / Chi tiết | Cách xử lý |
|---|---|---|
| Không kết nối được DB khi khởi động | Thiếu hoặc sai thông tin trong `backend_recomendation_system/.env` | Kiểm tra `DB_URL`, `DB_USERNAME`, `DB_PASSWORD` và đảm bảo đã nạp `init_database.sql` |
| Quét ảnh trả `matched: false` | Nhãn tiếng Anh chưa có trong `ingredients.aliases` | Nạp lại [`init_database.sql`](../backend_recomendation_system/database/init_database.sql) (đã điền sẵn đủ 32 lớp `RF-DETR`) |
| Lỗi `FOR UPDATE OF` trên MariaDB | Hibernate sinh cú pháp JPQL không tương thích MariaDB | Đã dùng native `SELECT ... FOR UPDATE` trong `PantryItemRepository` |
| Android Emulator không kết nối được `127.0.0.1:5000` | `ApiClient` gọi thẳng `ApiConfig.baseUrl` | Chạy `adb reverse tcp:5000 tcp:5000` hoặc truyền `--dart-define=API_BASE_URL=http://10.0.2.2:5000` |
| Màn hình đen sau khi chụp ảnh trên Xiaomi/MIUI | `image_picker` gọi app camera hệ thống gây `NO_INPUT_CHANNEL` | Đã khắc phục bằng **`InAppCameraScreen`** (`camera: ^0.11.0+2`, `CameraX`), `RenderMode.texture` trong `MainActivity.kt` và `EnableImpeller=false` trong `AndroidManifest.xml` |
