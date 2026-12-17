# 02. Mô hình Dữ liệu (`nckh`) & Đặc tả Ánh xạ JPA

> Tài liệu mô tả schema MySQL `nckh` ([`backend_recomendation_system/database/init_database.sql`](../backend_recomendation_system/database/init_database.sql)) và quy tắc ánh xạ 1-1 sang **Spring Data JPA / Hibernate** cho `backend_recomendation_system/`.

---

## 1. Tổng quan Database `nckh`

| Thuộc tính | Giá trị |
|---|---|
| Tên database | `nckh` |
| Engine / Charset | `InnoDB` / `utf8mb4` (`utf8mb4_unicode_ci`) |
| Nguồn dữ liệu | [`backend_recomendation_system/database/data_book.json`](../backend_recomendation_system/database/data_book.json) (`96` công thức, `47` nguyên liệu + đủ `32` RF-DETR aliases, `498` `recipe_ingredients`, `148` `recipe_steps`, `5` `ingredient_categories`) |
| File SQL khởi tạo chuẩn (end-to-end) | [`backend_recomendation_system/database/init_database.sql`](../backend_recomendation_system/database/init_database.sql) (sinh tự động bằng [`generate_init_sql.py`](../backend_recomendation_system/database/generate_init_sql.py); bật `STRICT_TRANS_TABLES`, composite/covering indexes, domain `CHECK`, `FOREIGN_KEY_CHECKS = 1` trong `START TRANSACTION ... COMMIT`, `ANALYZE TABLE`) |
| Ảnh món ăn tĩnh | `backend_recomendation_system/static/images/` (`96` ảnh `.jpg`, phục vụ tại `/static/images/<file>.jpg`) |

```mermaid
erDiagram
    ingredient_categories ||--o{ ingredients : "category_id"
    ingredients ||--o{ recipe_ingredients : "ingredient_id (ON DELETE SET NULL)"
    recipes ||--o{ recipe_ingredients : "recipe_id (ON DELETE CASCADE)"
    recipes ||--o{ recipe_steps : "recipe_id (ON DELETE CASCADE)"
    ingredients ||--o{ pantry_items : "ingredient_id (ON DELETE CASCADE)"
```

*(Bảng `scan_sessions` lưu độc lập lịch sử quét ảnh kèm cột JSON `raw_detections`, `matched_ingredients`, `ai_suggestion`, `recipe_suggestion`.)*

---

## 2. Đặc tả 7 Bảng & Ánh xạ JPA Entity

> **Quy ước chung (tham chiếu TOEIC E-Learning):**
> - Dùng `BaseEntity` (`@Id @Column(length = 36) private String id;` sinh UUID nếu chưa có), `BaseCreatedEntity` (`created_at`), `BaseCreatedUpdatedEntity` (`created_at`, `updated_at`).
> - Các cột JSON trong MySQL ánh xạ bằng `@JdbcTypeCode(SqlTypes.JSON)` (Hibernate 6/7 tích hợp sẵn trong Spring Boot 3.4+/4.x).
> - Toàn bộ tên bảng và tên cột dùng **`snake_case`** khớp 100% `database.sql`.

### 2.1. `ingredient_categories` → `IngredientCategory`
| Cột SQL | Kiểu SQL | Field Java | Ghi chú |
|---|---|---|---|
| `id` | `VARCHAR(36)` PK | `String id` | UUID hoặc `c1`..`c5` |
| `slug` | `VARCHAR(50)` UNIQUE NOT NULL | `String slug` | `uq_ingredient_categories_slug` |
| `name` | `VARCHAR(100)` NOT NULL | `String name` | Tên danh mục |
| `icon` | `VARCHAR(10)` NULL | `String icon` | Emoji |
| `sort_order` | `INT` DEFAULT 0 | `Integer sortOrder` | `ix_ingredient_categories_sort_order`, `CHECK (sort_order >= 0)` |

### 2.2. `ingredients` → `Ingredient`
| Cột SQL | Kiểu SQL | Field Java | Ghi chú |
|---|---|---|---|
| `id` | `VARCHAR(36)` PK | `String id` | `ing-book-*` hoặc UUID |
| `name` | `VARCHAR(100)` UNIQUE NOT NULL | `String name` | `uq_ingredients_name` |
| `icon` | `VARCHAR(10)` NOT NULL | `String icon` | Emoji riêng theo từng nguyên liệu |
| `category_id` | `VARCHAR(36)` FK NOT NULL | `@ManyToOne IngredientCategory category` | `ON DELETE RESTRICT ON UPDATE CASCADE`; composite index `(category_id, name)` |
| `image_url` | `TEXT` NULL | `String imageUrl` | `NULL` nếu chưa có file ảnh trong `static/images/`; qua `MediaUrlResolver` khi trả JSON |
| `is_popular` | `TINYINT(1)` DEFAULT 0 | `Boolean isPopular` | Composite index `(is_popular, category_id)` |
| `aliases` | `LONGTEXT` (`JSON_VALID`) NULL | `List<String> aliases` | `@Convert(JsonStringListConverter)` — chứa đủ `32` tên lớp RF-DETR + đồng nghĩa Nam Bộ |
| `created_at` | `DATETIME` | `LocalDateTime createdAt` | Giãn cách 1s khi seed cho phân trang tất định |

### 2.3. `recipes` → `Recipe`
| Cột SQL | Kiểu SQL | Field Java | Ghi chú |
|---|---|---|---|
| `id` | `VARCHAR(36)` PK | `String id` | `recipe-book-*` hoặc UUID |
| `name` | `VARCHAR(200)` NOT NULL | `String name` | `ix_recipes_name` |
| `description` | `TEXT` NOT NULL | `String description` | |
| `image_url` | `TEXT` NOT NULL | `String imageUrl` | Khớp 1-1 với 96 ảnh `.jpg` trong `static/images/` |
| `cook_time_minutes` | `INT` NOT NULL | `Integer cookTimeMinutes` | `ix_recipes_cook_time`, `CHECK (cook_time_minutes > 0)` |
| `difficulty` | `VARCHAR(20)` NOT NULL | `String difficulty` | `ix_recipes_difficulty` + composite `(is_featured, difficulty)` |
| `servings` | `INT` NOT NULL DEFAULT 2 | `Integer servings` | `CHECK (servings > 0)` |
| `cuisine_type` | `VARCHAR(50)` NULL | `String cuisineType` | |
| `diet_tags` | `LONGTEXT` (`JSON_VALID`) NULL | `List<String> dietTags` | `@Convert(JsonStringListConverter)` |
| `source` | `TEXT` NULL | `String source` | Trích dẫn sách nguồn |
| `is_featured` | `TINYINT(1)` DEFAULT 0 | `Boolean isFeatured` | Composite index `(is_featured, difficulty)` |
| `total_favorites` | `INT` DEFAULT 0 | `Integer totalFavorites` | `CHECK (total_favorites >= 0)` |
| `total_views` | `INT` DEFAULT 0 | `Integer totalViews` | `CHECK (total_views >= 0)` |
| `created_at` / `updated_at` | `DATETIME` | `LocalDateTime` | `ix_recipes_created_at`; giãn cách 1s khi seed cho `ORDER BY created_at DESC` |

### 2.4. `recipe_ingredients` → `RecipeIngredient`
| Cột SQL | Kiểu SQL | Field Java | Ghi chú |
|---|---|---|---|
| `id` | `VARCHAR(36)` PK | `String id` | |
| `recipe_id` | `VARCHAR(36)` FK NOT NULL | `@ManyToOne Recipe recipe` | `ON DELETE CASCADE ON UPDATE CASCADE`; composite index `(recipe_id, sort_order)` |
| `ingredient_id` | `VARCHAR(36)` FK NULL | `@ManyToOne Ingredient ingredient` | `ON DELETE SET NULL ON UPDATE CASCADE`; covering index `(ingredient_id, recipe_id)` |
| `quantity` | `VARCHAR(50)` NOT NULL DEFAULT `''` | `String quantity` | |
| `unit` | `VARCHAR(50)` NOT NULL DEFAULT `''` | `String unit` | |
| `is_optional` | `TINYINT(1)` DEFAULT 0 | `Boolean isOptional` | |
| `sort_order` | `INT` DEFAULT 0 | `Integer sortOrder` | `CHECK (sort_order >= 0)`, sắp xếp tăng dần |

### 2.5. `recipe_steps` → `RecipeStep`
| Cột SQL | Kiểu SQL | Field Java | Ghi chú |
|---|---|---|---|
| `id` | `VARCHAR(36)` PK | `String id` | |
| `recipe_id` | `VARCHAR(36)` FK NOT NULL | `@ManyToOne Recipe recipe` | `ON DELETE CASCADE ON UPDATE CASCADE`; phủ bởi `uq_recipe_steps_recipe_step (recipe_id, step_number)` |
| `step_number` | `INT` NOT NULL | `Integer stepNumber` | `UNIQUE(recipe_id, step_number)`, `CHECK (step_number > 0)` |
| `title` | `VARCHAR(200)` NULL | `String title` | |
| `description` | `TEXT` NOT NULL | `String description` | |
| `image_url` | `TEXT` NULL | `String imageUrl` | |
| `duration_minutes` | `INT` NULL | `Integer durationMinutes` | `CHECK (duration_minutes IS NULL OR duration_minutes >= 0)` |
| `tip` | `TEXT` NULL | `String tip` | |

### 2.6. `pantry_items` → `PantryItem`
| Cột SQL | Kiểu SQL | Field Java | Ghi chú |
|---|---|---|---|
| `id` | `VARCHAR(36)` PK | `String id` | |
| `user_id` | `VARCHAR(64)` NOT NULL | `String userId` | `uq_pantry_user_ingredient (user_id, ingredient_id)` + `ix_pantry_items_user_created (user_id, created_at)` |
| `ingredient_id` | `VARCHAR(36)` FK NOT NULL | `@ManyToOne(fetch = EAGER) Ingredient ingredient` | `ON DELETE CASCADE ON UPDATE CASCADE`; `ix_pantry_items_ingredient_id` |
| `quantity` | `VARCHAR(50)` NOT NULL | `String quantity` | |
| `created_at` / `updated_at` | `DATETIME` | `LocalDateTime` | Phủ bởi composite index `(user_id, created_at)` |

### 2.7. `scan_sessions` → `ScanSession`
| Cột SQL | Kiểu SQL | Field Java | Ghi chú |
|---|---|---|---|
| `id` | `VARCHAR(36)` PK | `String id` | UUID |
| `user_id` | `VARCHAR(64)` NOT NULL | `String userId` | Composite index `ix_scan_sessions_user_created (user_id, created_at)` |
| `image_name` | `VARCHAR(255)` NOT NULL | `String imageName` | |
| `vision_provider` | `VARCHAR(50)` NOT NULL | `String visionProvider` | Mặc định `food_ai_service` |
| `raw_detections` | `LONGTEXT` (`JSON_VALID`) NOT NULL | `List<Map<String, Object>> rawDetections` | `@Convert(JsonMapListConverter)` |
| `matched_ingredients` | `LONGTEXT` (`JSON_VALID`) NOT NULL | `List<Map<String, Object>> matchedIngredients` | `@Convert(JsonMapListConverter)` |
| `ai_suggestion` | `LONGTEXT` (`JSON_VALID`) NULL | `Map<String, Object> aiSuggestion` | Legacy |
| `recipe_suggestion` | `LONGTEXT` (`JSON_VALID`) NULL | `Map<String, Object> recipeSuggestion` | Kết quả từ AI RAG hoặc DB ranking |
| `created_at` | `DATETIME` NOT NULL | `LocalDateTime createdAt` | Phủ bởi composite index `(user_id, created_at)` |

---

## 3. Quy ước Repository & Tối ưu Hibernate (Bài học từ TOEIC E-Learning)

1. **Khóa bi quan bằng Native SQL (`SELECT ... FOR UPDATE`):**
   - Với các thao tác cần khóa dòng (ví dụ upsert `pantry_items` tránh duplicate `(user_id, ingredient_id)`), dùng `@Query(value = "SELECT * FROM pantry_items WHERE user_id = :userId AND ingredient_id = :ingredientId FOR UPDATE", nativeQuery = true)`.
   - Không dùng `@Lock(LockModeType.PESSIMISTIC_WRITE)` trên JPQL để tránh lỗi `FOR UPDATE OF <alias>` nếu chạy trên MariaDB (như đã xử lý trong TOEIC E-Learning).
2. **Chống N+1 Query (`default_batch_fetch_size`):**
   - Bật `spring.jpa.properties.hibernate.default_batch_fetch_size=50` trong `application.properties` để khi tải 50–96 `Recipe` kèm `recipe_ingredients` và `steps` cho RAG/Chat không phát sinh hàng trăm query lẻ.
3. **Truy vấn tìm công thức theo nguyên liệu (`RecipeRepository`):**
   - Port chính xác `RecipeRepository.search_recipes_by_ingredients` từ Flask:
     ```java
     @Query("""
         SELECT DISTINCT r FROM Recipe r
         JOIN r.recipeIngredients ri
         JOIN ri.ingredient i
         WHERE i.name IN :ingredientNames
         """)
     List<Recipe> findDistinctByIngredientNames(@Param("ingredientNames") List<String> ingredientNames, Pageable pageable);
     ```
4. **Cấu hình DDL:**
   - Profile `dev`: `spring.jpa.hibernate.ddl-auto=validate` (hoặc `none`) vì bảng được khởi tạo từ `backend_recomendation_system/database/init_database.sql`.
   - Profile `prod`: bắt buộc `validate`. **Tuyệt đối không dùng `create-drop` hay `DROP DATABASE`.**

---

## 4. Đề xuất mở rộng Phase 2 (Chờ chủ dự án duyệt — chưa tạo bảng)

Nếu chuyển từ lưu phiên chat trong RAM (`ConcurrentHashMap`) sang lưu DB, có thể bổ sung 2 bảng qua migration SQL không phá hủy:
- `chat_sessions` (`id`, `user_id`, `title`, `created_at`, `updated_at`)
- `chat_messages` (`id`, `session_id` FK, `role`, `content`, `suggested_recipes` JSON, `created_at`)
