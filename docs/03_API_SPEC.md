# 03. Đặc tả API Contract (`backend_recomendation_system` ↔ `frontend_recomendation_system` ↔ `food-ai-service`)

> Đặc tả REST JSON contract giữa `backend_recomendation_system/` (Spring Boot) và `frontend_recomendation_system/` (Flutter) + `food-ai-service`. Mọi URL, HTTP method, status code, query param, header và JSON property đều tuân thủ **`snake_case`**.

---

## 1. Quy ước chung & JSON Envelopes

- **Base URL local:** `http://127.0.0.1:5000` (port `5000` để `frontend_recomendation_system` kết nối không cần sửa `ApiConfig`).
- **Naming strategy:** `snake_case` toàn bộ request/response JSON (`spring.jackson.property-naming-strategy=SNAKE_CASE`).
- **Định danh người dùng (`UserIdResolver`):** Đọc header `X-User-Id` → fallback query param `user_id` → fallback `'anonymous'`.

### 4 kiểu Response Envelope bắt buộc

1. **Thành công (`ApiResponse`):**
   ```json
   { "success": true, "message": "...", "data": {} }
   ```
2. **Phân trang (`PaginatedResponse`):**
   ```json
   {
     "success": true,
     "message": "...",
     "data": [],
     "pagination": { "total": 96, "page": 1, "per_page": 20, "total_pages": 5 }
   }
   ```
   *(Lưu ý: `page` là **1-based**; `per_page` mặc định `20`, giới hạn `1..100` — nếu ngoài khoảng thì fallback `20` như Flask).*
3. **Lỗi chuẩn (`ErrorResponse`):**
   ```json
   { "success": false, "message": "...", "errors": null }
   ```
4. **Ngoại lệ tương thích tại `/api/recipe/*` (`RecipeSuggestionController`):**
   - Thành công: `{ "success": true, "data": { ... } }` (riêng `/health` trả `{ "success": true, "service_status": { "status": "healthy", "message": "..." } }`).
   - Lỗi: Flask trả `{ "success": false, "error": "...", "detail": "..." }`. `backend_recomendation_system` **khuyến nghị trả cả `error` và `message`** (`{ "success": false, "error": "...", "message": "..." }`) để vừa tương thích `frontend_recomendation_system` (`body['error'] ?? body['message']`) vừa đồng nhất hệ thống.

---

## 2. Danh sách 34 Endpoints của Backend (`backend_recomendation_system`)

### 2.1. Swagger / Health
| Method | Path | Mô tả |
|---|---|---|
| `GET` | `/swagger/` | Swagger UI (`springdoc-openapi` cấu hình `springdoc.swagger-ui.path=/swagger/`) |
| `GET` | `/apispec.json` | OpenAPI JSON spec (`springdoc.api-docs.path=/apispec.json`) |
| `GET` | `/health` | *(Bổ sung mới cho Spring Boot)* Health check root trả `200` `{ "success": true, "status": "healthy" }` |

### 2.2. Module `ingredient` (`IngredientController` & `CategoryController`)
| Method | Path | Tham số / Body | Status | Mô tả |
|---|---|---|---|---|
| `GET` | `/api/ingredients` | Query: `page` (1), `per_page` (20), `category_id`, `is_popular`, `search` | `200` | Danh sách nguyên liệu có phân trang |
| `GET` | `/api/ingredients/{ingredientId}` | Path: `ingredientId` | `200`, `404` | Chi tiết nguyên liệu (kèm `category`) |
| `GET` | `/api/ingredients/popular` | Query: `limit` (10, max 100) | `200` | Nguyên liệu phổ biến |
| `GET` | `/api/ingredients/random` | Query: `limit` (10), `category_id` | `200` | Nguyên liệu ngẫu nhiên |
| `GET` | `/api/ingredients/category/{categoryId}` | Path: `categoryId`; Query: `limit` | `200` | Nguyên liệu theo danh mục |
| `POST` | `/api/ingredients` | `{name, icon, category_id, image_url?, is_popular?, aliases?}` | `201`, `400` | Tạo nguyên liệu |
| `PUT` | `/api/ingredients/{ingredientId}` | Các trường cập nhật | `200`, `400`, `404` | Cập nhật nguyên liệu |
| `DELETE` | `/api/ingredients/{ingredientId}` | Path: `ingredientId` | `200`, `404` | Xóa nguyên liệu |
| `POST` | `/api/ingredients/bulk/create` | `[{name, icon, category_id, ...}]` | `201`, `400` | Tạo hàng loạt nguyên liệu |
| `GET` | `/api/categories` | — | `200` | Danh sách 5 danh mục (`sort_order` tăng dần) |
| `GET` | `/api/categories/{categoryId}` | Path: `categoryId` | `200`, `404` | Chi tiết danh mục theo ID |
| `GET` | `/api/categories/slug/{slug}` | Path: `slug` | `200`, `404` | Chi tiết danh mục theo slug |
| `POST` | `/api/categories` | `{slug, name, icon?, sort_order?}` | `201`, `400` | Tạo danh mục |
| `PUT` | `/api/categories/{categoryId}` | `{slug?, name?, icon?, sort_order?}` | `200`, `400`, `404` | Cập nhật danh mục |
| `DELETE` | `/api/categories/{categoryId}` | Path: `categoryId` | `200`, `400`, `404` | Xóa danh mục |

### 2.3. Module `recipe` (`RecipeController`)
| Method | Path | Tham số / Body | Status | Mô tả |
|---|---|---|---|---|
| `GET` | `/api/recipes` | Query: `page` (1), `per_page` (20), `search`, `difficulty`, `is_featured` | `200` | Danh sách công thức có phân trang |
| `GET` | `/api/recipes/{recipeId}` | Query: `include_ingredients` (`true`), `include_steps` (`true`) | `200`, `404` | Chi tiết công thức |
| `GET` | `/api/recipes/random` | Query: `limit` (4, max 100) | `200` | Lấy ngẫu nhiên công thức |
| `POST` | `/api/recipes` | `{name, description, image_url, cook_time_minutes, difficulty, servings?, cuisine_type?, diet_tags?, is_featured?, ingredients?, steps?}` | `201`, `400` | Tạo công thức mới |
| `PUT` | `/api/recipes/{recipeId}` | Các trường cập nhật (có thể thay `ingredients`/`steps`) | `200`, `400`, `404` | Cập nhật công thức |
| `DELETE` | `/api/recipes/{recipeId}` | Path: `recipeId` | `200`, `404` | Xóa công thức |
| `GET` | `/api/recipes/{recipeId}/ingredients` | Path: `recipeId` | `200`, `404` | Danh sách nguyên liệu của món |
| `POST` | `/api/recipes/{recipeId}/ingredients` | `{ingredient_id, quantity, unit?, is_optional?, sort_order?}` | `201`, `400`, `404` | Thêm nguyên liệu vào món |
| `PUT` | `/api/recipes/{recipeId}/ingredients/{recipeIngredientId}` | `{ingredient_name?, quantity?, unit?, ingredient_id?, is_optional?, sort_order?, amount?}` | `200`, `400`, `404` | Cập nhật nguyên liệu của món |
| `DELETE` | `/api/recipes/{recipeId}/ingredients/{recipeIngredientId}` | Path params | `200`, `404` | Xóa nguyên liệu khỏi món |
| `GET` | `/api/recipes/{recipeId}/steps` | Path: `recipeId` | `200`, `404` | Danh sách bước nấu |
| `POST` | `/api/recipes/{recipeId}/steps` | `{description, step_number?, title?, image_url?, duration_minutes?, tip?}` | `201`, `400`, `404` | Thêm bước nấu |
| `PUT` | `/api/recipes/{recipeId}/steps/{stepId}` | Các trường bước nấu | `200`, `400`, `404` | Cập nhật bước nấu |
| `DELETE` | `/api/recipes/{recipeId}/steps/{stepId}` | Path params | `200`, `404` | Xóa bước nấu |

### 2.4. Module `scan` (`ScanController`)
| Method | Path | Headers / FormData | Status | Mô tả |
|---|---|---|---|---|
| `POST` | `/api/scan` | Header `X-User-Id` (or query `user_id`).<br>`multipart/form-data`: `image` (file, **bắt buộc**), `difficulty?`, `cook_time_max?`, `cuisine_type?`, `diet_tags?` (comma-separated) | `201`, `400` | Quét ảnh nhận diện, khớp DB và gợi ý món |
| `GET` | `/api/scan/{scanId}` | Path: `scanId` | `200`, `404` | Xem lại phiên quét |

### 2.5. Module `pantry` (`PantryController`)
| Method | Path | Headers / Body | Status | Mô tả |
|---|---|---|---|---|
| `GET` | `/api/pantry` | Header `X-User-Id` | `200` | Danh sách nguyên liệu trong tủ lạnh |
| `POST` | `/api/pantry` | Header `X-User-Id`; `{ingredient_id, quantity}` | `201`, `400`, `404` | Thêm hoặc cập nhật nguyên liệu trong tủ lạnh |
| `DELETE` | `/api/pantry/{pantryItemId}` | Header `X-User-Id`; Path: `pantryItemId` | `200`, `404` | Xóa nguyên liệu khỏi tủ lạnh |

### 2.6. Module `chat` (`ChatController`)
| Method | Path | Body / Params | Status | Mô tả |
|---|---|---|---|---|
| `POST` | `/api/chat/sessions` | `{title?}` | `201` | Tạo phiên chat mới |
| `GET` | `/api/chat/sessions` | — | `200` | Danh sách phiên chat (`updated_at` giảm dần) |
| `GET` | `/api/chat/sessions/{sessionId}/messages` | Path: `sessionId` | `200`, `404` | Danh sách tin nhắn trong phiên |
| `POST` | `/api/chat/sessions/{sessionId}/messages` | `{content, user_pantry?}` | `200`, `400`, `404` | Gửi tin nhắn & nhận phản hồi RAG (`{session, user_message, assistant_message}`) |
| `DELETE` | `/api/chat/sessions/{sessionId}` | Path: `sessionId` | `200`, `404` | Xóa phiên chat |

### 2.7. Module `suggestion` (`RecipeSuggestionController`)
| Method | Path | Body / Params | Status | Mô tả |
|---|---|---|---|---|
| `POST` | `/api/recipe/suggest` | `{ingredients: string[], preferences?: {...}, limit_recipes?: int}` | `200`, `400`, `500` | Gợi ý món ăn (ưu tiên AI RAG, fallback DB) |
| `GET` | `/api/recipe/detail/{recipeId}` | Path: `recipeId` | `200`, `404`, `500` | Chi tiết công thức (`steps` gộp thành string) |
| `GET` | `/api/recipe/health` | — | `200` | Trạng thái dịch vụ gợi ý |

---

## 3. Contract Backend (`backend_recomendation_system`) ↔ AI Service (`food-ai-service`)

1. **Vision (`POST ${AI_SERVICE_BASE_URL}/api/ai/analyze-image`):**
   - Gửi `multipart/form-data` gồm `image` (file bytes + MIME type) và optional `recipe_chunks` (JSON `preferences`); optional header `Authorization: Bearer <VISION_API_KEY>`.
   - Đọc linh hoạt cả 2 format phản hồi:
     - Format chuẩn mới: `{ "detections": [{ "label" | "label_en" | "name": "...", "confidence": 0.91 }] }`
     - Format legacy: `{ "success": true, "data": { "ingredients": [...], "ai_suggestion": ... } }`
2. **Recipe Suggest RAG (`POST ${AI_SERVICE_BASE_URL}/api/ai/recipe-suggest`):**
   - Request: `{ "user_ingredients": [...], "recipes": [...], "top_k": 5, "preferences": {...} }`.
   - Response hợp lệ khi có `best_recipe` hoặc `recipe_id` (xem xử lý chuẩn tại `RecipeSuggestionServiceImpl` và `AiServiceClient`).
3. **Chat RAG:**
   - Tạo session: `POST ${AI_SERVICE_BASE_URL}/api/ai/chat/sessions` (`{ "title": "..." }`).
   - Gửi tin nhắn: `POST ${AI_SERVICE_BASE_URL}/api/ai/chat/sessions/{session_id}/messages` (`{ "message": "...", "recipes": [...], "user_pantry": [...] }`).
   - Response: `{ "success": true, "data": { "assistant_message": { "content": "...", "suggested_recipes": [...] } } }`.
