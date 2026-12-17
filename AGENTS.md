# AGENTS.md — Hướng dẫn cho AI Agents (`TSV2026-122`)

> **Mục tiêu tài liệu & Nguyên tắc bàn giao ngữ cảnh:** Bộ tài liệu `.md` (`AGENTS.md` → `PROJECT_CONTEXT.md` → `docs/01_OVERVIEW.md`..`09_SETUP_AND_RUN.md`) là **bộ nhớ ngữ cảnh chuẩn xác của toàn dự án**. Khi chủ dự án mở phiên mới hoặc chuyển đổi giữa các AI Agents, Agent chỉ cần đọc bộ tài liệu này để nắm trọn hệ thống mà không phải quét lại toàn bộ mã nguồn.

---

## 1. Quy trình bắt buộc trước và sau mỗi tác vụ

1. **Bước 1 — Đọc `AGENTS.md` đầu tiên (Bắt buộc):** Nắm quy trình, vùng ưu tiên của chủ dự án (`USER OVERRIDES`), ràng buộc kiến trúc **Modular Monolith**, bất biến API contract và quy tắc bảo mật.
2. **Bước 2 — Đọc `PROJECT_CONTEXT.md` tiếp theo (Bắt buộc):** Đọc bản tóm tắt gọn (≤ 130 dòng) để nắm toàn cảnh dự án, công nghệ, routes, modules, DB, mô hình AI `v5` và trạng thái thực tế.
3. **Bước 3 — Đọc tài liệu chuyên sâu trong `docs/` theo tác vụ (Bắt buộc):**
   - Tổng quan & phạm vi chuyển đổi → [`docs/01_OVERVIEW.md`](docs/01_OVERVIEW.md)
   - Database MySQL `nckh` & ánh xạ JPA Entity/Repository → [`docs/02_DATABASE.md`](docs/02_DATABASE.md) & [`be_nckh/docs/DATABASE.md`](be_nckh/docs/DATABASE.md)
   - Toàn bộ REST API Contract (`be_nckh` ↔ `backend_recomendation_system` ↔ `fe_nckh` ↔ `food-ai-service`) → [`docs/03_API_SPEC.md`](docs/03_API_SPEC.md)
   - Luồng nghiệp vụ & thuật toán cần port 1-1 sang Java → [`docs/04_FLOW_LOGIC.md`](docs/04_FLOW_LOGIC.md)
   - Kiến trúc Java Spring Boot Modular Monolith (`backend_recomendation_system/`) → [`docs/05_SPRING_BOOT_ARCHITECTURE.md`](docs/05_SPRING_BOOT_ARCHITECTURE.md)
   - Đặc tả bảo mật & kiểm soát rủi ro → [`docs/06_SECURITY_SPEC.md`](docs/06_SECURITY_SPEC.md)
   - Tiến độ chuyển đổi & Parity Matrix → [`docs/07_IMPLEMENTATION_STATUS.md`](docs/07_IMPLEMENTATION_STATUS.md)
   - Mô hình AI `RF-DETR-Medium v5` → [`docs/08_AI_MODEL_SPEC.md`](docs/08_AI_MODEL_SPEC.md)
   - Cài đặt, chạy thử & troubleshooting → [`docs/09_SETUP_AND_RUN.md`](docs/09_SETUP_AND_RUN.md)
   - Flutter App (`fe_nckh/`) → [`fe_nckh/docs/ARCHITECTURE.md`](fe_nckh/docs/ARCHITECTURE.md)
4. **Bước 4 — Kiểm tra mã nguồn mục tiêu:** Mở trực tiếp file code/SQL liên quan trước khi sửa; đặc tả không thay thế xác minh mã nguồn thực tế.
5. **Bước 5 — Phân biệt yêu cầu đã chốt và đề xuất:** Không tự ý triển khai các tính năng gắn nhãn **Đề xuất (Phase 2)** (như JWT Auth, bảng `chat_session`/`chat_message` dưới DB, Admin Dashboard) nếu chủ dự án chưa duyệt.
6. **Bước 6 — Cập nhật đồng bộ `.md` sau khi hoàn tất (Bắt buộc):** Mọi thay đổi về module, endpoint, schema DB, cấu hình hoặc trạng thái kiểm chứng **PHẢI** được cập nhật ngay vào `PROJECT_CONTEXT.md` và các file `docs/01`..`09` liên quan trong cùng tác vụ.

---

## 2. USER OVERRIDES / CURRENT PRIORITIES *(Chủ dự án tự chỉnh sửa tại đây)*

> **Hướng dẫn cho chủ dự án:** Đánh dấu `[x]` vào mục tiêu ưu tiên, sửa phạm vi hoặc thêm ghi chú trực tiếp tại đây. Agent phải tuân thủ phần này cao nhất (chỉ sau các quy tắc an toàn).

- **Mục tiêu hiện tại:**
  - [x] Hoàn thiện tài liệu kiến trúc & đặc tả để chuyển Backend từ `be_nckh/` (Flask) sang `backend_recomendation_system/` (**Java Spring Boot Modular Monolith**, tham chiếu đồ án TOEIC E-Learning).
  - [x] Khởi tạo và triển khai `backend_recomendation_system/` đạt REST API Parity với `be_nckh/` (đã pass unit & MockMvc H2 tests; chờ kiểm thử tích hợp MySQL `nckh` + `fe_nckh` + `food-ai-service`).
  - [ ] Tích hợp `RF-DETR-Medium v5` (`best_soup.pth`, `conf=0.55`) vào `food-ai-service` và kiểm thử toàn luồng `fe_nckh` → Backend → `food-ai-service`.
- **Phạm vi được phép sửa:**
  - `docs/`, `AGENTS.md`, `PROJECT_CONTEXT.md`: luôn được phép cập nhật đồng bộ.
  - `backend_recomendation_system/` (khi bắt đầu triển khai Java): được phép tạo và phát triển.
  - `be_nckh/`, `fe_nckh/`: chỉ sửa khi có yêu cầu rõ ràng từ chủ dự án.
- **Ghi chú / Yêu cầu thêm từ chủ dự án:**
  - *(Chủ dự án ghi chú thêm tại đây — ví dụ: phiên bản Java/Spring Boot cụ thể, tên package nếu muốn đổi, bật/tắt Phase 2...)*

---

## 3. Ràng buộc kiến trúc: Spring Boot Modular Monolith

Tham chiếu trực tiếp kiến trúc **TOEIC E-Learning** của chủ dự án:

1. **Một ứng dụng Spring Boot duy nhất (`backend_recomendation_system/`):**
   - Tổ chức theo **Modular Monolith**: chia 6 module nghiệp vụ (`ingredient`, `recipe`, `scan`, `suggestion`, `pantry`, `chat`) cùng `common`, `config`, `security`, `entity`, `repository`.
   - Bên trong mỗi module tuân thủ phân tầng chuẩn: `Controller` → `Service` (interface) / `ServiceImpl` → `Repository` → `Entity`, kèm `dto/`, `request/`, `mapper/`.
   - **KHÔNG** tạo microservices, BFF, GraphQL, CQRS/event-driven stack hoặc thay đổi kiến trúc nếu chủ dự án chưa yêu cầu rõ.
2. **Bất biến REST JSON Contract (`fe_nckh` compatibility):**
   - Toàn bộ JSON field giữ **`snake_case`** (`spring.jackson.property-naming-strategy=SNAKE_CASE`).
   - Giữ nguyên toàn bộ URL path, HTTP method, query params, header `X-User-Id`, status code và các JSON envelope (`success`, `message`, `data`, `pagination`, `errors`/`error`) như đặc tả tại [`docs/03_API_SPEC.md`](docs/03_API_SPEC.md).
3. **Quy ước Database & Giao dịch (`nckh`):**
   - Kết nối trực tiếp schema MySQL `nckh` hiện có ([`be_nckh/database.sql`](be_nckh/database.sql), 7 bảng); không tự ý `DROP DATABASE`.
   - Mọi truy vấn khóa bi quan dùng **native `SELECT ... FOR UPDATE`** để tương thích MySQL 8+ và MariaDB (tránh lỗi cú pháp Hibernate `FOR UPDATE OF <alias>`).
   - **Không giữ DB transaction mở khi gọi HTTP sang `food-ai-service`** (tách `RestClient` ra khỏi `@Transactional` hoặc dùng `TransactionTemplate`).
4. **Chuẩn mô hình AI (`v5`):**
   - `RF-DETR-Medium` (`rfdetr==1.11.2`, `torch==2.6.0`, `640×640`), trọng số `best_soup.pth` nạp trực tiếp qua `RFDETRMedium.from_checkpoint(...)`, **0% inference overhead**, `conf = 0.55`, `32` lớp nguyên liệu.

---

## 4. Quy tắc an toàn, Bảo mật & Git (BẮT BUỘC)

- Đọc [`docs/06_SECURITY_SPEC.md`](docs/06_SECURITY_SPEC.md) trước khi sửa config DB, upload `/api/scan`, client gọi AI Service hoặc thêm Auth.
- **KHÔNG BAO GIỜ commit hoặc in ra log/tài liệu:** `.env`, mật khẩu DB, API keys, tokens, credentials, hoặc trọng số mô hình (`.pth`, `.ckpt`, `.onnx`, `.pt`).
- Không hardcode secrets trong `application.properties` hay source code; nạp qua biến môi trường (`DB_URL`, `DB_USERNAME`, `DB_PASSWORD`, `AI_SERVICE_BASE_URL`, `VISION_API_ENDPOINT`, `VISION_API_KEY`, `API_PUBLIC_URL`).
- Trước khi kết thúc phiên có sửa code, kiểm tra `git status` và `git diff`.

---

## 5. Quy ước chú thích, Kiểm thử & Báo cáo

- **Chú thích mã nguồn:** Dùng tiếng Việt tự nhiên giải thích trách nhiệm class/method và lý do nghiệp vụ/kỹ thuật khó thấy; tránh lặp lại từng dòng hiển nhiên.
- **Kiểm chứng:**
  - `backend_recomendation_system/`: `.\mvnw.cmd test-compile` / `.\mvnw.cmd test`
  - `be_nckh/`: `python run.py` + kiểm tra `/swagger/`, `/api/recipe/health`, `/api/ingredients`, `/api/recipes`
  - `fe_nckh/`: `flutter analyze` và `flutter test`
- Chỉ báo cáo các kết quả build/test đã trực tiếp chạy và quan sát output; ghi rõ phần nào chưa kiểm thử runtime/tích hợp.
