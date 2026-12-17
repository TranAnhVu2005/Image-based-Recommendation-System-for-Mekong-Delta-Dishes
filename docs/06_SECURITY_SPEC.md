# 06. Đặc tả Bảo mật & Vận hành (`backend_recomendation_system` & `TSV2026-122`)

> Tài liệu yêu cầu bảo mật khi chuyển đổi và vận hành Backend Spring Boot Modular Monolith, tham chiếu chuẩn bảo mật từ đồ án **TOEIC E-Learning**.

---

## 1. Nguyên tắc nền tảng

- **Không hardcode bí mật:** Loại bỏ hoàn toàn tình trạng fallback mật khẩu DB trong code (như `root:161104` ở `be_nckh/app/config.py`). Mọi credential (`DB_PASSWORD`, `VISION_API_KEY`) chỉ đọc qua biến môi trường / `.env`.
- **Fail-fast cấu hình:** Trong profile `prod`, nếu thiếu `DB_URL`, `DB_PASSWORD`, hoặc cấu hình CORS không hợp lệ, ứng dụng phải từ chối khởi động thay vì fallback về cấu hình dev.
- **DTO Allowlist:** Không bao giờ bind trực tiếp request body vào JPA Entity (`Ingredient`, `Recipe`, `PantryItem`, `ScanSession`). Luôn dùng Request DTO riêng có annotation `@Valid` (`@NotBlank`, `@Size`, `@Min`, `@Max`).
- **Không lộ thông tin nội bộ:** `GlobalExceptionHandler` trả JSON `ErrorResponse` gọn gàng, tuyệt đối không trả stack trace Java, câu lệnh SQL hay raw body lỗi từ `food-ai-service` ra client.

---

## 2. Kiểm soát rủi ro theo từng bề mặt

### 2.1. Upload ảnh (`POST /api/scan`)
- **Giới hạn kích thước:** `max-file-size = 10MB`, `max-request-size = 12MB`.
- **Kiểm tra Magic Bytes trên RAM:** Không chỉ dựa vào đuôi file hoặc `Content-Type` do client gửi. Kiểm tra chữ ký byte đầu file (`FF D8 FF` cho JPEG, `89 50 4E 47` cho PNG, `52 49 46 46 ... 57 45 42 50` cho WEBP, `47 49 46 38` cho GIF) trước khi chuyển tiếp sang `food-ai-service`.
- **Sanitize filename:** Tên `image_name` lưu vào `scan_sessions` chỉ giữ tên cơ sở đã làm sạch ký tự điều khiển (`<= 255` ký tự), không dùng để tạo đường dẫn ghi file trên server.

### 2.2. Giao tiếp HTTP sang AI Service (`AiServiceClient`) — Chống SSRF & Treo kết nối
- **Chống SSRF:** Endpoint AI Service (`AI_SERVICE_BASE_URL`, `VISION_API_ENDPOINT`) chỉ lấy từ cấu hình môi trường phía server; không cho phép client truyền URL AI Service qua request header/body.
- **Timeout bắt buộc:** Thiết lập cả `connectTimeout` (5–10s) và `readTimeout` (30–60s) trên `RestClient`.
- **Không giữ DB Lock:** Tách hoàn toàn cuộc gọi `RestClient` ra khỏi `@Transactional` để khi AI Service chậm/timeout không làm cạn HikariCP connection pool.

### 2.3. Truy vấn Database & Phân trang
- **Parameterized JPA:** Dùng `@Param` trong `@Query` JPQL/Native SQL; tuyệt đối không nối chuỗi SQL từ tham số `search`, `difficulty`, `user_id`.
- **Giới hạn phân trang:** `page >= 1`, `per_page` giới hạn `1..100` (mặc định `20`); `limit` ở `/random`, `/popular`, `limit_recipes` giới hạn `1..100` để tránh query quá tải RAM.
- **Hibernate SQL Log:** `spring.jpa.show-sql=false` ở mặc định và `prod`.

### 2.4. Định danh `X-User-Id` & Lộ trình Auth (Phase 2)
- **Hiện trạng Phase 1 (NCKH):** `UserIdResolver` đọc header `X-User-Id` (hoặc query `user_id`, mặc định `'anonymous'`) để giữ tương thích 100% với `fe_nckh` hiện tại. Đây là định danh ở mức demo, **chưa phải cơ chế xác thực chống giả mạo**.
- **Lộ trình Phase 2 (khi thương mại hóa / mở rộng):** Bổ sung Spring Security + JWT Bearer + `authVersion` thu hồi token tức thì + BCrypt + Rate Limiting (`LoginAttemptBucket`) theo đúng kiến trúc đã triển khai ở TOEIC E-Learning.

### 2.5. CORS, Security Headers & Git
- **CORS:** Dev cho phép `*` trên `/api/**` giống Flask; Production bắt buộc dùng allowlist `APP_CORS_ALLOWED_ORIGINS` tường minh.
- **Git hygiene:** `.gitignore` ở root và `backend_recomendation_system/` bắt buộc chặn `.env`, `.env.*`, `*.pth`, `*.ckpt`, `*.onnx`, `*.pt`, `backups/`, `logs/`.

---

## 3. Checklist nghiệm thu bảo mật trước khi chạy Production
- [ ] Không còn credential/secret hardcoded trong `application*.properties` hoặc source Java.
- [ ] Upload `/api/scan` từ chối file rỗng, file > 10 MiB và file giả mạo không phải ảnh hợp lệ.
- [ ] `GlobalExceptionHandler` trả `400`/`404`/`500` đúng format JSON chuẩn, không lộ stack trace.
- [ ] `spring.jpa.hibernate.ddl-auto=validate` ở `prod` và `show-sql=false`.
- [ ] `git status` và `git diff` xác nhận không có `.env` hay file trọng số `.pth` được track.
