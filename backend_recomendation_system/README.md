# Backend — Bếp Quê (`TSV2026-122`)

Ứng dụng **Java 17 + Spring Boot `3.5.6` Modular Monolith** phục vụ tầng API nghiệp vụ cho hệ thống 3 tầng **Bếp Quê** (*Gợi ý công thức nấu ăn dựa trên hình ảnh cho các món ăn truyền thống khu vực Đồng bằng sông Cửu Long — Trường CNTT&TT, Đại học Cần Thơ*).

## Kiến trúc Module

```text
backend_recomendation_system/
├── pom.xml                           # Maven (Java 17, Spring Boot 3.5.6, JPA, Caffeine, springdoc-openapi)
├── .env.example                      # Mẫu biến môi trường (DB, AI Service URL, Public URL)
├── database/
│   ├── init_database.sql             # Script tạo DB `nckh` (7 bảng, 5 danh mục, 47 NL, 96 món, 498 định lượng, 148 bước)
│   ├── generate_init_sql.py          # Sinh lại init_database.sql từ data_book.json
│   └── data_book.json                # Dữ liệu nguồn 96 công thức chuẩn
├── static/images/                    # 96 ảnh món ăn .jpg phục vụ tại /static/images/*
└── src/
    ├── main/java/.../                # 6 module nghiệp vụ + common, config, security, entity, repository
    │   ├── ingredient/               # /api/ingredients, /api/categories
    │   ├── recipe/                   # /api/recipes (+ ingredients, steps)
    │   ├── scan/                     # /api/scan (upload ảnh -> AI Service -> khớp DB -> lưu scan_sessions)
    │   ├── suggestion/               # /api/recipe/suggest (AI RAG enrichment + DB fallback ranking)
    │   ├── pantry/                   # /api/pantry (quản lý tủ bếp cá nhân theo X-User-Id, native FOR UPDATE)
    │   └── chat/                     # /api/chat/sessions (pantry-aware RAG chat proxy)
    └── test/java/.../                # ApiContractIntegrationTest, TextNormalizerTest, InitDatabaseSqlValidationTest
```

## Khởi tạo Database (`nckh`)

```powershell
Get-Content backend_recomendation_system\database\init_database.sql -Raw | mysql -u root -p --default-character-set=utf8mb4
```

*(Hoặc mở file `database/init_database.sql` và chạy trực tiếp trong MySQL Workbench / DBeaver / phpMyAdmin.)*

## Cấu hình & Chạy Local

```powershell
cd backend_recomendation_system
Copy-Item .env.example .env   # Chỉnh DB_URL, DB_USERNAME, DB_PASSWORD, AI_SERVICE_BASE_URL
mvn spring-boot:run
```

- Health check 3 tầng: `http://127.0.0.1:5000/health`
- Swagger UI: `http://127.0.0.1:5000/swagger/`
- OpenAPI JSON: `http://127.0.0.1:5000/apispec.json`

## Kiểm thử tự động

```powershell
mvn -f backend_recomendation_system\pom.xml test -o
```

## Tài liệu liên quan

- [`docs/02_DATABASE.md`](../docs/02_DATABASE.md) — Schema MySQL `nckh` & JPA Entity/Repository
- [`docs/03_API_SPEC.md`](../docs/03_API_SPEC.md) — Toàn bộ REST JSON contract (`snake_case`)
- [`docs/05_SPRING_BOOT_ARCHITECTURE.md`](../docs/05_SPRING_BOOT_ARCHITECTURE.md) — Kiến trúc Modular Monolith chi tiết
