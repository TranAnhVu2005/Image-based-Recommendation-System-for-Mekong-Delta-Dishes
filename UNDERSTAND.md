# UNDERSTAND.md — Sổ tay hiểu toàn bộ mã nguồn & luồng hoạt động (`TSV2026-122`)

> **Mục đích:** Giúp chủ nhiệm đề tài nắm trọn kiến trúc, vai trò từng file và luồng xử lý End-to-End của ứng dụng **Bếp Quê** (*Gợi ý công thức nấu ăn dựa trên hình ảnh cho các món ăn truyền thống khu vực Đồng bằng sông Cửu Long*, ĐH Cần Thơ) để tự tin trả lời mọi câu hỏi phản biện của Hội đồng NCKH.

---

## 1. Kiến trúc tổng thể 3 tầng

```mermaid
flowchart LR
    FE["Frontend (Flutter)\nBếp Quê Mobile App\n(Feature-First)"]
    BE["Backend (Java 17)\nSpring Boot 3.5.6\nModular Monolith (:5000)"]
    DB[("MySQL 8 (nckh)\n9 bảng dữ liệu\n96 công thức / 47 NL")]
    AI["AI Service (Python 3.13)\nFastAPI v4.0.0 (:8000)\nRF-DETR-Medium v5"]
    LLM["Modal GPU Cloud\nQwen2.5-7B-Instruct\n(QLoRA Fine-tuned)"]

    FE -- "REST JSON (snake_case)\nJWT Bearer + X-User-Id" --> BE
    BE -- "Spring Data JPA\n(ddl-auto=validate)" --> DB
    BE -- "HTTP multipart / JSON\n(không giữ @Transactional)" --> AI
    AI -- "Remote HTTP / SSE" --> LLM
```

**Nguyên tắc thiết kế quan trọng:**
- **Modular Monolith** ở Backend: gọn nhẹ, dễ bảo trì, phân tách rõ 8 module nghiệp vụ (`auth`, `favorite`, `ingredient`, `recipe`, `scan`, `suggestion`, `pantry`, `chat`) cùng `common`, `config`, `security`, `entity`, `repository`.
- **Bất biến JSON Contract:** toàn bộ API giữ chuẩn `snake_case` (`spring.jackson.property-naming-strategy=SNAKE_CASE`) để tương thích 1-1 giữa Flutter, Spring Boot và FastAPI.
- **Tách HTTP khỏi `@Transactional`:** khi Backend gọi sang AI Service (`RestClient`), không bao giờ giữ kết nối DB transaction mở để tránh nghẽn connection pool.
- **Zero-Hallucination:** AI Service chỉ gợi ý món dựa trên công thức thật lấy từ MySQL `nckh` (hoặc `rag/data_book.json` 96 món).

---

## 2. Bản đồ thư mục & vai trò từng file chính

### 2.1. AI Service (`ai_service_recomendation_system/`)
| Đường dẫn | Vai trò ngắn gọn |
|---|---|
| `run_ai.py` | Điểm khởi chạy FastAPI cục bộ (`http://0.0.0.0:8000`), nạp RF-DETR-Medium, 96 món và client LLM Qwen. |
| `modal_app.py` / `serve_modal.py` | Cấu hình & deploy AI Service lên GPU serverless Modal Cloud. |
| `api/detection_router.py` | API nhận ảnh upload (`/api/detect`, `/analyze-image`), trả nhãn tiếng Việt, độ tin cậy, tọa độ `bbox`. |
| `api/rag_router.py` | API gợi ý công thức (`/api/rag/suggest`) theo tập nguyên liệu và danh sách công thức Backend gửi sang. |
| `api/chat_router.py` | API phiên chat & streaming SSE (`/api/chat/*`) cho trợ lý Opop. |
| `core/config.py` / `text_utils.py` / `torch_utils.py` | Đọc biến `.env`, chuẩn hóa tiếng Việt bỏ dấu, chọn thiết bị CUDA/MPS/CPU. |
| `detectors/base.py` & `registry.py` | Kiến trúc plug-in (`BaseDetector` + Factory) dễ thay đổi mô hình (`rfdetr`, `rtdetr`). |
| `detectors/rfdetr_detector.py` | Nạp trọng số `rfdetr_best.pth` (**RF-DETR-Medium v5**, Wise-IoU v3 + EMA Greedy Weight Soup, `conf=0.55`). |
| `detectors/mapping.py` | Ánh xạ 32 lớp tiếng Anh từ mô hình AI sang tên nguyên liệu tiếng Việt chuẩn. |
| `rag/food_db.py` & `data_book.json` | Nạp kho tri thức 96 công thức món ăn ĐBSCL. |
| `rag/retriever.py` | Bộ truy xuất lai (Hybrid Retriever) + từ điển đồng nghĩa vùng miền. |
| `rag/prompt_builder.py` | Xây dựng prompt chặt chẽ chống ảo giác (Zero-Hallucination). |
| `rag/service.py` | Điều phối luồng gợi ý công thức RAG (chấm điểm khớp nguyên liệu + xếp hạng). |
| `rag/chat_service.py` | Trích xuất nguyên liệu bằng regex `<1ms`, gắn ngữ cảnh Tủ bếp, gọi LLM/streaming SSE. |
| `rag/llm_client.py` & `qwen_service.py` | Client gọi Qwen2.5-7B-Instruct QLoRA (trên Modal GPU hoặc local). |
| `finetune/train_modal.py` & `serve_modal_llm.py` | Script huấn luyện QLoRA Qwen2.5-7B và phục vụ API suy luận trên Modal T4/L4. |

### 2.2. Backend (`backend_recomendation_system/`)
- **`database/init_database.sql`**: Khởi tạo **9 bảng** MySQL `nckh`:
  `ingredient_categories` (5), `ingredients` (47), `recipes` (97 gồm 96 món ĐBSCL + 1 món test hẹn giờ 5s), `recipe_ingredients`, `recipe_steps`, `pantry_items`, `scan_sessions`, `users` (dùng `email` + `phone_number`, có `auth_version`), `favorite_recipes`.
- **`security/`**:
  - `PasswordHashService.java`: băm mật khẩu bằng `PBKDF2WithHmacSHA256` kèm salt ngẫu nhiên.
  - `JwtTokenService.java`: ký/xác thực JWT chuẩn `HS256` bằng thư viện chuẩn Java 17 (không phụ thuộc thư viện JWT ngoài).
  - `UserIdResolver.java`: ưu tiên xác thực `Authorization: Bearer <jwt>` (có đối chiếu `auth_version` trong DB), dự phòng `X-User-Id` cho tương thích.
- **`common/client/AiServiceClient.java`**: HTTP client (`RestClient`) gọi sang FastAPI AI Service (scan ảnh, RAG suggest, chat).
- **`common/controller/HealthController.java`**: Endpoint `/health` kiểm tra cả Backend + MySQL + AI Service.
- **`module/` (8 module theo chuẩn Controller → Service → ServiceImpl → Repository → Entity):**
  - `auth/`: Đăng ký / Đăng nhập bằng Email hoặc SĐT, `/api/auth/me`, Đăng xuất (tăng `auth_version`).
  - `favorite/`: Lưu / bỏ lưu / lấy danh sách Món yêu thích trên MySQL (`/api/favorites`).
  - `ingredient/`: Danh mục & tìm kiếm nguyên liệu chuẩn kèm `aliases`.
  - `recipe/`: Tìm kiếm, phân trang, lọc và xem chi tiết 96+ công thức nấu ăn.
  - `scan/`: Nhận ảnh multipart (`ImageMagicByteValidator`), gọi AI Service, khớp ID nguyên liệu MySQL, lưu `scan_sessions`.
  - `suggestion/`: Gọi AI Service RAG (`/api/recipes/suggest`), tự động fallback sang chấm điểm DB nếu AI offline.
  - `pantry/`: Quản lý **Tủ bếp của tôi** (upsert, xóa, xóa hết).
  - `chat/`: Quản lý phiên chat & chuyển tiếp tin nhắn (tự đính kèm nguyên liệu Tủ bếp người dùng) sang AI Service.

### 2.3. Frontend (`frontend_recomendation_system/lib/`)
- **`main.dart` → `app/app.dart` → `app/router/app_router.dart`**: Khởi tạo `.env`, khôi phục phiên đăng nhập, định nghĩa `GoRouter` (chuyển hướng bắt buộc `/auth` khi chưa đăng nhập, shell 5 tab: Trang chủ · Công thức · Quét ảnh · Tủ bếp · Chatbox).
- **`core/config/` & `core/network/api_client.dart`**: Đọc `API_BASE_URL` từ `.env`, tự gắn `Authorization: Bearer <jwt>` + `X-User-Id` vào mọi request.
- **`core/utils/ingredient_synonym_utils.dart`**: Bỏ dấu tiếng Việt + ánh xạ đồng nghĩa 3 miền (`khổ qua ↔ mướp đắng`, `thịt heo ↔ thịt lợn`, `đậu hũ / tàu hũ ↔ đậu phụ`...) + lọc tức thì danh mục chuẩn.
- **`core/utils/cooking_tts_service.dart`**: Gọi `MethodChannel("bep_que/tts")` xuống `MainActivity.kt` đọc to tiếng Việt từng bước nấu.
- **`features/` (6 feature chính + `auth`):**
  - `auth/`: `AuthScreen` (Email + SĐT + checkbox *Ghi nhớ đăng nhập*), `AuthSessionManager` (lưu `SharedPreferences` khi ghi nhớ).
  - `home/`: Trang chủ, tìm kiếm món ăn thực tế qua API (`GET /api/recipes?search=...`).
  - `recipe/`: `RecipeScreen` (bộ lọc + Yêu thích), `DetailRecipeScreen` (nguyên liệu có/thiếu + `+ Đi chợ`), `DetailStepScreen` (hướng dẫn từng bước + Opop minh họa bước 1–5 + hẹn giờ rung/chuông `CookingStepTimerCard` + nút đọc to TTS).
  - `scan/`: `InAppCameraScreen`, `ScanScreen` (quét nhiều ảnh liên tiếp, vẽ khung bao `ScanBoundingBoxOverlay`, modal `_AddIngredientModalSheet` autocomplete 3 miền chỉ cho chọn từ CSDL chuẩn), `HistoryRecognizeScreen` (lịch sử cục bộ có xóa).
  - `pantry/`: `PantryScreen` (2 tab **Tủ bếp** | **Đi chợ**, tick đã mua tự chuyển vào Tủ bếp), `PantryAddIngredientSheet` (lọc 3 miền).
  - `chat/`: `ChatScreen` với linh vật **Opop** (hiệu ứng typewriter streaming, gắn ngữ cảnh Tủ bếp, hiển thị thẻ món gợi ý bấm xem ngay).

---

## 3. Các luồng hoạt động End-to-End trọng tâm

### Luồng 1: Đăng ký / Đăng nhập / Ghi nhớ đăng nhập / Đăng xuất
1. Người dùng nhập **Họ tên + Email + Số điện thoại + Mật khẩu** ở `AuthScreen` → `POST /api/auth/register`.
2. `AuthServiceImpl` chuẩn hóa `email` (chữ thường), chuẩn hóa SĐT (`+84`/`84` → `0`), băm mật khẩu bằng `PBKDF2WithHmacSHA256`, lưu vào bảng `users` với `auth_version = 1`.
3. `JwtTokenService` cấp JWT HS256: hạn **30 ngày** nếu chọn *Ghi nhớ đăng nhập*, **1 ngày** nếu không chọn.
4. `AuthSessionManager` lưu token + user vào `SharedPreferences` (nếu ghi nhớ) hoặc chỉ giữ trong RAM.
5. Khi **Đăng xuất** (`POST /api/auth/logout`): Backend tăng `auth_version = auth_version + 1` → **vô hiệu hóa ngay mọi JWT cũ** kể cả token 30 ngày.

### Luồng 2: Quét ảnh & Nhận diện 32 nguyên liệu
1. Người dùng chụp ảnh bằng `InAppCameraScreen` hoặc chọn từ thư viện (hỗ trợ **quét nhiều ảnh liên tiếp**, gộp bằng `mergeScanDetections`).
2. App gửi ảnh multipart lên `POST /api/scan` → Backend kiểm tra magic bytes ảnh (`ImageMagicByteValidator`).
3. Backend gửi ảnh sang FastAPI `POST /analyze-image` → `RFDETRDetector` chạy **RF-DETR-Medium v5** (`640×640`, `conf=0.55`) trả nhãn tiếng Việt, độ tin cậy, tọa độ `bbox`, `inference_time_ms`.
4. Backend khớp tên nguyên liệu với bảng `ingredients` trong MySQL để lấy `ingredient_id` chuẩn, lưu phiên quét vào `scan_sessions`.
5. Flutter vẽ khung bao `ScanBoundingBoxOverlay` trên ảnh, cho phép xóa/bổ sung nguyên liệu (qua modal Autocomplete 3 miền chuẩn hóa).

### Luồng 3: Gợi ý công thức nấu ăn (AI RAG + DB Fallback)
1. Khi bấm **Tìm món** (từ Quét ảnh hoặc Tủ bếp) → `POST /api/recipes/suggest`.
2. `RecipeSuggestionServiceImpl` đọc toàn bộ công thức từ MySQL gửi kèm danh sách nguyên liệu sang AI Service `/api/rag/suggest`.
3. AI Service dùng `HybridRetriever` chấm điểm mức độ khớp nguyên liệu (tính cả từ đồng nghĩa 3 miền) và xếp hạng các món phù hợp nhất.
4. Nếu AI Service đang tắt/mất mạng → Backend tự chuyển sang chế độ **DB fallback matching** để ứng dụng vẫn gợi ý bình thường.

### Luồng 4: Tủ bếp, Danh sách đi chợ & Chống nhập sai tên 3 miền
1. Ở Chi tiết công thức hoặc Kết quả quét ảnh, nguyên liệu còn thiếu có nút **`+ Đi chợ`** (lưu cục bộ qua `ShoppingListStorageService`).
2. Vào tab **Tủ bếp** → chuyển sang mục **Đi chợ** → tick **"Đã mua"** → app tự gọi `POST /api/pantry` chuyển nguyên liệu thẳng vào Tủ bếp MySQL.
3. Khi thêm nguyên liệu thủ công, `IngredientSynonymUtils` lọc tức thì theo tên chuẩn + tên 3 miền không dấu và **chỉ cho phép chọn từ danh mục chuẩn**, tránh hoàn toàn dữ liệu rác.

### Luồng 5: Hẹn giờ nấu & Đọc to tiếng Việt (Native Android)
1. `CookingStepTimerCard` tự nhận diện thời gian (`duration_minutes` hoặc chữ `giây`/`phút` trong mô tả bước nấu).
2. Khi hết giờ: gọi `MethodChannel("bep_que/timer_alert")` xuống `MainActivity.kt` kích hoạt rung waveform + chuông báo mặc định và hiện dialog Opop nhắc tắt bếp.
3. Nút loa gọi `MethodChannel("bep_que/tts")` xuống Android `TextToSpeech` (`vi-VN`) để đọc to hướng dẫn khi tay ướt.

### Luồng 6: Trợ lý nấu ăn AI Opop (Pantry-aware RAG)
1. Người dùng gửi câu hỏi ở `ChatScreen` → `POST /api/chat/sessions/{id}/messages`.
2. Backend tự đọc nguyên liệu trong Tủ bếp của user đó từ bảng `pantry_items`, gửi kèm câu hỏi sang AI Service.
3. `ChatService` trích xuất nguyên liệu bằng regex `<1ms`, truy xuất công thức thật từ CSDL, gọi mô hình **Qwen2.5-7B-Instruct QLoRA** trên Modal GPU để sinh câu trả lời Markdown bám sát dữ liệu kèm danh sách thẻ món gợi ý.
4. Nếu Modal LLM đang offline → tự động trả lời bằng mẫu Markdown trích xuất trực tiếp từ công thức thật (Zero-Hallucination).

---

## 4. Các cơ chế Fallback được giữ lại có chủ đích

| Vị trí | Mục đích | Vì sao KHÔNG xóa? |
|---|---|---|
| Backend `RecipeSuggestionServiceImpl` (`db_fallback`) | Tự chấm điểm tương đồng trong MySQL khi AI Service offline/timeout | Đảm bảo app không sập khi AI Service bảo trì; được test bởi `ApiContractIntegrationTest`. |
| AI Service `ChatService` (RAG template fallback) | Trả lời bằng mẫu công thức thật khi Modal LLM offline | Giữ trải nghiệm liên tục và 0 ảo giác; được test bởi `test_chat.py`. |
| `EnvConfig` / `chat_models.dart` / `recipe.dart` (default values) | Giá trị mặc định an toàn khi thiếu key `.env` hoặc trường JSON null | Tránh crash runtime; được bao phủ bởi unit tests. |
| `rfdetr_detector.py` (ánh xạ 0-based / 1-based) | Xử lý an toàn chênh lệch chỉ số lớp trong checkpoint | Tránh `KeyError` nếu nạp checkpoint khác cấu hình chỉ số. |

---

## 5. Top câu hỏi phản biện Hội đồng NCKH hay hỏi

1. **Vì sao chọn RF-DETR-Medium thay vì YOLOv11 hay RT-DETR?**
   → Đạt độ chính xác cao nhất trong 8 mô hình đối chứng (`mAP@50–95 = 87,83%`, sau cải tiến **Wise-IoU v3 + EMA Greedy Weight Soup** đạt trung bình 3 seeds **`88,25% ± 0,16%`**, cao nhất **`88,36%`**) mà **0% chi phí suy luận tăng thêm** (`33,60M` tham số, `39,09 GFLOPs`, `48,40 FPS` trên A100).
2. **Tại sao tách 3 tầng (Flutter / Spring Boot / FastAPI) thay vì chạy AI trực tiếp trong Backend Java?**
   → Java Spring Boot mạnh về nghiệp vụ REST, bảo mật, giao dịch MySQL; Python FastAPI mạnh về hệ sinh thái PyTorch/`rfdetr`/LLM. Tách rời giúp dễ scale độc lập (vd deploy AI Service lên GPU Modal, Backend đặt máy chủ gần người dùng).
3. **Làm sao chống AI (LLM) bịa công thức gây mất an toàn thực phẩm?**
   → Áp dụng kiến trúc **RAG bám sát CSDL thật**: Backend gửi danh sách công thức từ MySQL, AI Service truy xuất và ép prompt Zero-Hallucination; đồng thời đã **gỡ bỏ hoàn toàn** tính năng hỏi AI thay thế nguyên liệu ở màn hình Chi tiết công thức để người dùng tập trung vào công thức đã kiểm duyệt.
4. **Người dùng miền Tây gọi "khổ qua", "thịt heo", "tàu hũ" nhưng DB ghi tên miền Bắc thì xử lý thế nào?**
   → Dùng `IngredientSynonymUtils` (bỏ dấu + từ điển đồng nghĩa 3 miền) kết hợp cột `aliases` trong bảng `ingredients`, lọc tức thì và **chỉ cho chọn từ danh mục chuẩn** để luôn gắn được `ingredient_id`.
5. **Nếu file trọng số `rfdetr_best.pth` nặng >100 MB không đẩy được lên Git thì bàn giao sao?**
   → `.gitignore` bỏ qua file nặng đúng chuẩn Git; trọng số được phân phối qua **GitHub Releases** (tải về đặt vào `ai_service_recomendation_system/models_weights/rfdetr_best.pth`).
6. **Vì sao dùng JWT tự viết bằng Java 17 stdlib và có `auth_version`?**
   → Giảm phụ thuộc thư viện ngoài; `auth_version` cho phép **thu hồi JWT ngay lập tức khi đăng xuất** (stateless nhưng vẫn logout tức thì).
7. **Tại sao khi mở modal trên Flutter không nên gọi `controller.dispose()` ngay sau `showModalBottomSheet`?**
   → Vì Flutter vẫn đang chạy animation đóng modal; gọi `dispose()` sớm sẽ gây assertion lỗi `'_dependents.isEmpty': is not true`. Cách chuẩn là tách modal thành `StatefulWidget` riêng và chỉ `dispose()` trong `State.dispose()`.
