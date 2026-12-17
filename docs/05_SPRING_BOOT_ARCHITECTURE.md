# 05. Thiết kế Kiến trúc Java Spring Boot Modular Monolith (`backend_recomendation_system/`)

> Bản thiết kế chi tiết để chuyển đổi `be_nckh/` (Flask) sang `backend_recomendation_system/` (**Java 17 + Spring Boot Modular Monolith**), tham chiếu trực tiếp cấu trúc tổ chức của đồ án **TOEIC E-Learning**.

---

## 1. Lựa chọn Stack & Phiên bản (Đề xuất cần chốt trước Phase 0)

- **Java:** `17` (LTS)
- **Build tool:** Maven (`mvnw.cmd`)
- **Spring Boot:** `3.4.x` (hoặc `4.1.0` nếu muốn đồng bộ tuyệt đối với phiên bản trong TOEIC E-Learning; `3.4.x` là LTS ổn định rộng rãi nhất hiện tại).
- **Dependencies cốt lõi:**
  - `spring-boot-starter-web` (REST API + Jackson + Tomcat, port `5000`, GZIP compression)
  - `spring-boot-starter-data-jpa` (Hibernate + `mysql-connector-j`)
  - `spring-boot-starter-validation` (`jakarta.validation` cho Request DTOs)
  - `spring-boot-starter-cache` + `com.github.ben-manes.caffeine:caffeine` (Cache RAM)
  - `org.springdoc:springdoc-openapi-starter-webmvc-ui` (Swagger UI tại `/swagger/` & `/apispec.json`)
  - `lombok` (giảm boilerplate DTO/Entity)

---

## 2. Cây thư mục chuẩn (Modular Monolith kiểu TOEIC E-Learning)

```text
backend_recomendation_system/
├── pom.xml
├── .env.example
└── src/
    ├── main/
    │   ├── java/com/ctu/nckh/foodrecommendation/
    │   │   ├── FoodRecommendationApplication.java   # @SpringBootApplication, @EnableCaching
    │   │   ├── common/
    │   │   │   ├── controller/
    │   │   │   │   └── HealthController.java        # GET /health
    │   │   │   ├── client/
    │   │   │   │   ├── AiServiceClient.java         # RestClient gọi /api/ai/analyze-image, /recipe-suggest, /chat
    │   │   │   │   └── AiServiceException.java
    │   │   │   ├── dto/
    │   │   │   │   ├── ApiResponse.java             # {success, message, data}
    │   │   │   │   ├── ErrorResponse.java           # {success, message, errors}
    │   │   │   │   ├── PaginatedResponse.java       # {success, message, data, pagination}
    │   │   │   │   └── PaginationMeta.java          # {total, page, per_page, total_pages}
    │   │   │   ├── enums/
    │   │   │   │   └── ErrorCode.java               # Mã lỗi chuẩn hóa + HttpStatus
    │   │   │   ├── exception/
    │   │   │   │   ├── AppException.java
    │   │   │   │   └── GlobalExceptionHandler.java  # Trả ErrorResponse thống nhất, không lộ stack trace
    │   │   │   └── util/
    │   │   │       ├── IngredientAmountFormatter.java
    │   │   │       ├── MediaUrlResolver.java
    │   │   │       └── TextNormalizer.java          # NFD bỏ dấu + SequenceSimilarity
    │   │   ├── config/
    │   │   │   ├── AiServiceProperties.java         # @ConfigurationProperties(prefix = "app.ai")
    │   │   │   ├── CacheConfig.java                 # Caffeine: ingredientLookup, categories, recipesForRag
    │   │   │   ├── CorsConfig.java                  # CORS /api/** (allowlist origins hoặc * ở dev)
    │   │   │   ├── JacksonConfig.java               # SNAKE_CASE, ISO-8601 dates
    │   │   │   ├── OpenApiConfig.java               # Swagger UI /swagger/ & /apispec.json
    │   │   │   ├── RestClientConfig.java            # Timeout 30s-60s cho AI Service
    │   │   │   └── WebMvcConfig.java                # Static handler /static/**
    │   │   ├── entity/
    │   │   │   ├── base/
    │   │   │   │   ├── BaseEntity.java              # String id (UUID 36 ký tự)
    │   │   │   │   ├── BaseCreatedEntity.java
    │   │   │   │   └── BaseCreatedUpdatedEntity.java
    │   │   │   ├── IngredientCategory.java
    │   │   │   ├── Ingredient.java
    │   │   │   ├── Recipe.java
    │   │   │   ├── RecipeIngredient.java
    │   │   │   ├── RecipeStep.java
    │   │   │   ├── PantryItem.java
    │   │   │   └── ScanSession.java
    │   │   ├── repository/
    │   │   │   ├── IngredientCategoryRepository.java
    │   │   │   ├── IngredientRepository.java
    │   │   │   ├── RecipeRepository.java            # findDistinctByIngredientNames(...)
    │   │   │   ├── RecipeIngredientRepository.java
    │   │   │   ├── RecipeStepRepository.java
    │   │   │   ├── PantryItemRepository.java        # Native SELECT ... FOR UPDATE
    │   │   │   └── ScanSessionRepository.java
    │   │   ├── security/
    │   │   │   └── UserIdResolver.java              # Đọc X-User-Id -> user_id query -> 'anonymous'
    │   │   └── module/
    │   │       ├── ingredient/
    │   │       │   ├── IngredientController.java    # /api/ingredients/**
    │   │       │   ├── CategoryController.java      # /api/categories/**
    │   │       │   ├── dto/ (IngredientDTO, CategoryDTO)
    │   │       │   ├── mapper/ (IngredientMapper)
    │   │       │   ├── request/ (CreateIngredientRequest, UpdateIngredientRequest, CreateCategoryRequest...)
    │   │       │   └── service/ (IngredientService, IngredientServiceImpl, CategoryService, CategoryServiceImpl)
    │   │       ├── recipe/
    │   │       │   ├── RecipeController.java        # /api/recipes/**
    │   │       │   ├── dto/ (RecipeDTO, RecipeIngredientDTO, RecipeStepDTO)
    │   │       │   ├── mapper/ (RecipeMapper)
    │   │       │   ├── request/ (CreateRecipeRequest, UpdateRecipeRequest, AddRecipeIngredientRequest, AddRecipeStepRequest...)
    │   │       │   └── service/ (RecipeService, RecipeServiceImpl)
    │   │       ├── scan/
    │   │       │   ├── ScanController.java          # /api/scan/**
    │   │       │   ├── dto/ (ScanSessionDTO, MatchedIngredientDTO)
    │   │       │   └── service/ (ScanService, ScanServiceImpl)
    │   │       ├── suggestion/
    │   │       │   ├── RecipeSuggestionController.java # /api/recipe/**
    │   │       │   ├── dto/ (RecipeSuggestionDTO, BestRecipeDTO, AlternativeRecipeDTO, AiRecipePayloadDTO)
    │   │       │   ├── request/ (RecipeSuggestRequest, PreferencesRequest)
    │   │       │   └── service/ (RecipeSuggestionService, RecipeSuggestionServiceImpl)
    │   │       ├── pantry/
    │   │       │   ├── PantryController.java        # /api/pantry/**
    │   │       │   ├── dto/ (PantryItemDTO)
    │   │       │   ├── request/ (AddPantryItemRequest)
    │   │       │   └── service/ (PantryService, PantryServiceImpl)
    │   │       └── chat/
    │   │           ├── ChatController.java          # /api/chat/**
    │   │           ├── dto/ (ChatSessionDTO, ChatMessageDTO, ChatSendResponseDTO)
    │   │           ├── request/ (CreateChatSessionRequest, SendChatMessageRequest)
    │   │           └── service/ (ChatService, ChatServiceImpl)
    │   └── resources/
    │       ├── application.properties               # Tự import .env, port 5000, SNAKE_CASE, GZIP, batch_fetch_size=50
    │       ├── application-prod.properties          # ddl-auto=validate, exact CORS origins
    │       └── static/                              # Ảnh tĩnh (nếu có)
    └── test/
        └── java/com/ctu/nckh/foodrecommendation/    # Unit test thuật toán & MockMvc contract tests
```

---

## 3. Bảng ánh xạ 1-1 từ Flask (`be_nckh/`) sang Spring Boot (`backend_recomendation_system/`)

| File trong `be_nckh/` | Thành phần tương ứng trong `backend_recomendation_system/` |
|---|---|
| `run.py`, `app/__init__.py` | `FoodRecommendationApplication.java`, `config/*` |
| `app/config.py` | `application.properties`, `AiServiceProperties.java` |
| `app/errors/handlers.py` | `GlobalExceptionHandler.java`, `AppException.java`, `ErrorCode.java` |
| `app/utils/response.py` | `ApiResponse.java`, `PaginatedResponse.java`, `ErrorResponse.java` |
| `app/utils/media_url.py` | `MediaUrlResolver.java` |
| `app/utils/ingredient_amount.py` | `IngredientAmountFormatter.java` |
| `app/models/ingredient.py` | `Ingredient.java`, `IngredientCategory.java` |
| `app/models/recipe.py`, `recipeIngredient.py`, `recipeStep.py` | `Recipe.java`, `RecipeIngredient.java`, `RecipeStep.java` |
| `app/models/pantry.py`, `scan.py` | `PantryItem.java`, `ScanSession.java` |
| `app/repositories/recipe_repository.py` | `RecipeRepository.java` (và các repository tách theo entity) |
| `app/clients/ai_service_client.py`, `app/services/vision_service.py` | `AiServiceClient.java` (gọi `/analyze-image`, `/recipe-suggest`, `/chat`) |
| `app/dto/ai_service_dto.py`, `ai_service_contract.py` | `AiRecipePayloadDTO.java`, `RecipeSuggestionDTO.java` |
| `app/api/ingredient_routes.py`, `app/services/ingredient_service.py` | `module/ingredient/` (`IngredientController`, `CategoryController`, `ServiceImpl`) |
| `app/api/recipe_routes.py`, `app/services/recipe_service.py` | `module/recipe/` (`RecipeController`, `RecipeServiceImpl`) |
| `app/api/scan_routes.py`, `app/services/scan_service.py` | `module/scan/` (`ScanController`, `ScanServiceImpl`) |
| `app/api/recipe_suggestion_routes.py`, `recipe_suggestion_service.py` | `module/suggestion/` (`RecipeSuggestionController`, `RecipeSuggestionServiceImpl`) |
| `app/api/pantry_routes.py`, `app/services/pantry_service.py` | `module/pantry/` (`PantryController`, `PantryServiceImpl`) |
| `app/api/chat_routes.py`, `app/services/chat_service.py` | `module/chat/` (`ChatController`, `ChatServiceImpl`) |

---

## 4. Cấu hình & Tối ưu Hiệu năng (Kinh nghiệm từ TOEIC E-Learning)

1. **`application.properties` mẫu (nạp `.env` tự động, không hardcode secret):**
   ```properties
   spring.application.name=food-recommendation-be
   spring.config.import=optional:file:.env[.properties],optional:file:backend_recomendation_system/.env[.properties]
   server.port=${SERVER_PORT:5000}

   # Database MySQL (nckh)
   spring.datasource.url=${DB_URL:jdbc:mysql://localhost:3306/nckh?useUnicode=true&characterEncoding=utf8&serverTimezone=Asia/Ho_Chi_Minh}
   spring.datasource.username=${DB_USERNAME:root}
   spring.datasource.password=${DB_PASSWORD:}
   spring.jpa.hibernate.ddl-auto=${JPA_DDL_AUTO:validate}
   spring.jpa.show-sql=${JPA_SHOW_SQL:false}
   spring.jpa.properties.hibernate.default_batch_fetch_size=50

   # JSON snake_case & Compression
   spring.jackson.property-naming-strategy=SNAKE_CASE
   server.compression.enabled=true
   server.compression.min-response-size=1024

   # Upload limit (/api/scan)
   spring.servlet.multipart.max-file-size=10MB
   spring.servlet.multipart.max-request-size=12MB

   # Swagger UI khớp URL Flask cũ
   springdoc.api-docs.path=/apispec.json
   springdoc.swagger-ui.path=/swagger/

   # AI Service & Public Media
   app.ai.base-url=${AI_SERVICE_BASE_URL:http://127.0.0.1:8000}
   app.ai.vision-endpoint=${VISION_API_ENDPOINT:}
   app.ai.api-key=${VISION_API_KEY:}
   app.ai.timeout-seconds=${AI_SERVICE_TIMEOUT:60}
   app.media.public-url=${API_PUBLIC_URL:http://127.0.0.1:5000}
   ```
2. **Caffeine Cache (`CacheConfig.java`):**
   - `ingredientLookup` (TTL 10 phút, max 100): cache map chuẩn hóa `name/aliases -> IngredientDTO` cho `ScanServiceImpl`; `@CacheEvict(allEntries = true)` khi CRUD `Ingredient`.
   - `categories` (TTL 30 phút): cache danh sách 5 danh mục.
   - `recipesForRag` (TTL 10 phút): cache 96 công thức đã format cho `ChatServiceImpl` & `RecipeSuggestionServiceImpl`; `@CacheEvict` khi CRUD `Recipe`.
3. **Tách Transaction khỏi HTTP Call:**
   - Trong `ScanServiceImpl` và `RecipeSuggestionServiceImpl`, **KHÔNG** đặt `@Transactional` bao trùm lệnh gọi `AiServiceClient` (`RestClient`), tránh giữ DB connection/lock trong 30–60 giây chờ AI Service.

---

## 5. Kế hoạch Triển khai 8 Mốc (Checklist)

- [ ] **Phase 0 — Khởi tạo project:** Tạo `backend_recomendation_system/` với `pom.xml`, `.env.example`, `.gitignore` (chặn `.env`, `target/`).
- [ ] **Phase 1 — Common, Config & Entities:** Tạo `ApiResponse`, `PaginatedResponse`, `GlobalExceptionHandler`, `JacksonConfig`, 7 Entities & 7 Repositories; chạy thử kết nối MySQL `nckh` (`ddl-auto=validate` pass).
- [ ] **Phase 2 — Module `ingredient` & `pantry`:** Hoàn thiện 18 endpoints (`/api/ingredients/**`, `/api/categories/**`, `/api/pantry/**`) + unit/MockMvc tests.
- [ ] **Phase 3 — Module `recipe`:** Hoàn thiện 14 endpoints (`/api/recipes/**` gồm sub-resources `ingredients` và `steps`).
- [ ] **Phase 4 — `AiServiceClient` & Module `suggestion`:** Port `TextNormalizer` + thuật toán DB ranking + gọi `/api/ai/recipe-suggest`; hoàn thiện 3 endpoints `/api/recipe/**`.
- [ ] **Phase 5 — Module `scan`:** Port `POST /api/scan` & `GET /api/scan/{id}` (kèm kiểm tra magic bytes ảnh upload).
- [ ] **Phase 6 — Module `chat`:** Port 5 endpoints `/api/chat/sessions/**`.
- [ ] **Phase 7 — Parity & E2E Verification:** Chạy `backend_recomendation_system` trên port `5000`, test toàn bộ 34 endpoints bằng Swagger/curl và chạy `fe_nckh` (Flutter) xác nhận mọi màn hình hoạt động 100% tương đương Flask.
