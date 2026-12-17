# 04. Luồng Nghiệp vụ & Thuật toán cần Port 1-1 sang Java

> Tài liệu mô tả chính xác các thuật toán và luồng xử lý đang chạy trong `be_nckh/app/services/*.py` & `be_nckh/app/utils/*.py` để cài đặt tương đương 100% trong `backend_recomendation_system/`.

---

## 1. Chuẩn hóa chuỗi tiếng Việt (`TextNormalizer`)

Dùng chung cho cả `ScanServiceImpl` (khớp nhãn ảnh với DB) và `RecipeSuggestionServiceImpl` (chấm điểm gợi ý món):

```java
// Port từ ScanService._normalize_name và RecipeSuggestionService._normalize_text
public static String normalize(String input) {
    if (input == null) return "";
    String trimmed = input.trim().toLowerCase(Locale.ROOT);
    String nfd = Normalizer.normalize(trimmed, Normalizer.Form.NFD);
    String noAccents = nfd.replaceAll("\\p{InCombiningDiacriticalMarks}+", "")
                          .replace('đ', 'd'); // lưu ý 'đ' tiếng Việt không tách bởi NFD
    return noAccents.replaceAll("\\s+", " ").trim();
}
```
*(Ghi chú: Trong Python `unicodedata.normalize('NFD', ...)` không tách `'đ'` thành `'d'`, nhưng bổ sung `.replace('đ', 'd')` hoặc giữ đồng bộ tùy dữ liệu `ingredients` — cần test đối chiếu với 47 nguyên liệu trong `nckh`).*

---

## 2. Luồng Quét ảnh & Nhận diện Nguyên liệu (`ScanServiceImpl`)

```mermaid
sequenceDiagram
    participant App as fe_nckh
    participant Ctrl as ScanController
    participant Svc as ScanServiceImpl
    participant AI as AiServiceClient (RestClient)
    participant DB as MySQL (nckh)

    App->>Ctrl: POST /api/scan (image, X-User-Id, preferences)
    Ctrl->>Svc: createScan(bytes, filename, userId, preferences)
    Note over Svc,AI: Gọi HTTP NGOÀI @Transactional để không giữ DB lock
    Svc->>AI: POST /api/ai/analyze-image
    AI-->>Svc: detections [{name, confidence}]
    Svc->>DB: Lấy lookup ingredients (hoặc từ Caffeine Cache)
    Svc->>Svc: Khớp từng detection qua name + aliases (đã normalize)
    Svc->>Svc: Gọi RecipeSuggestionService (limitRecipes = 30)
    Svc->>DB: Lưu ScanSession vào scan_sessions
    Svc-->>Ctrl: ScanSessionDTO
    Ctrl-->>App: 201 Created
```

**Quy tắc khớp (`_match_ingredients`):**
- Xây dựng `Map<String, IngredientDTO>` từ bảng `ingredients` (nên cache bằng Caffeine, evict khi thêm/sửa/xóa `Ingredient`).
- Với mỗi `Ingredient`: đưa `normalize(ingredient.name)` và từng `normalize(alias)` trong `ingredient.aliases` vào map.
- Với mỗi detection từ AI:
  - `detected_name`: tên gốc từ AI.
  - `normalized_name`: `TextNormalizer.normalize(detected_name)`.
  - `matched`: `lookup.containsKey(normalized_name)`.
  - `ingredient`: `IngredientDTO` tương ứng (hoặc `null`).
  - `is_manual`: `false`.

---

## 3. Luồng Gợi ý Công thức & Thuật toán DB Fallback (`RecipeSuggestionServiceImpl`)

1. **Validate:** `user_ingredients` rỗng → ném `400` (`Danh sách nguyên liệu không được rỗng`).
2. **Query ứng viên (`_query_recipes`):**
   - Gọi `RecipeRepository.findDistinctByIngredientNames(userIngredients, PageRequest.of(0, limitOr50))`.
   - Nếu rỗng → fallback lấy `limitOr50` công thức đầu tiên (`findAll(PageRequest.of(0, limitOr50))`).
   - Áp dụng `preferences` (`difficulty`, `cook_time_max`, `cuisine_type`, `diet_tags` theo tập con không dấu). **Quan trọng:** nếu sau khi lọc theo `preferences` kết quả bị rỗng, hệ thống **fallback giữ lại danh sách trước khi lọc** (`return filtered.isEmpty() ? recipes : filtered`).
3. **Ưu tiên gọi AI Service RAG:**
   - Đóng gói danh sách ứng viên (kèm `ingredients` và `steps` đã format `Bước {n}: **{title}**{description} (Mẹo: {tip})`) gửi `POST /api/ai/recipe-suggest` (`top_k = 5`).
   - Nếu AI Service trả về object có `best_recipe` hoặc `recipe_id` → trả ngay kết quả đó.
4. **Fallback DB Matching (`_rank_recipes`) khi AI Service lỗi/timeout/tắt:**
   - Tính độ tương đồng giữa `userName` và `recipeIngredientName`:
     - `userNorm.equals(recipeNorm)` → `1.0`
     - `userNorm.contains(recipeNorm) || recipeNorm.contains(userNorm)` → `0.92`
     - Ngược lại: `max(tokenOverlap, sequenceSimilarity)`:
       - `tokenOverlap = |tokens(user) ∩ tokens(recipe)| / max(1, |tokens(recipe)|)`
       - `sequenceSimilarity`: cài đặt Ratcliff/Obershelp (tương đương Python `difflib.SequenceMatcher.ratio()`).
   - Ngưỡng khớp: `bestSimilarity >= 0.72` → tính là **đã khớp**, ngược lại đưa vào `missing_ingredients`.
   - Công thức điểm cho mỗi công thức có ít nhất 1 nguyên liệu khớp:
     $$\text{coverage\_score} = \frac{\text{matched\_count}}{\text{total\_recipe\_ingredients}}, \quad \text{availability\_score} = \frac{\text{matched\_count}}{\text{len(normalized\_user)}}$$
     $$\text{match\_score} = \text{round}\big(0.8 \times \text{coverage\_score} + 0.2 \times \text{availability\_score},\ 4\big)$$
   - Sắp xếp giảm dần theo `(match_score, matched_count, -missing_count)`.
   - Top `1` là `best_recipe`; Top `2..4` (tối đa 3 món) là `alternative_recipes`.

---

## 4. Luồng Chat Trợ lý AI RAG (`ChatServiceImpl`)

- **Quản lý phiên (Phase 1 Parity):** Dùng `ConcurrentHashMap<String, ChatSessionState>` lưu danh sách session và message trong RAM (giống `ChatService._sessions` ở Flask), sắp xếp danh sách theo `updated_at` giảm dần.
- **Tự động cập nhật tiêu đề:** Nếu `title` vẫn là `"Cuộc trò chuyện mới"`, lấy 40 ký tự đầu của tin nhắn `user` đầu tiên (thêm `"..."` nếu dài hơn 40).
- **Gọi AI Service:**
  - Nạp toàn bộ 96 `Recipe` từ DB (có thể cache trong Caffeine `recipesForRag` để tránh query lặp lại mỗi tin nhắn), format kèm `ingredients` và `steps`.
  - Gửi `POST ${AI_SERVICE_BASE_URL}/api/ai/chat/sessions/{sessionId}/messages` với `{ "message": content, "recipes": recipes, "user_pantry": userPantry }`.
  - Nếu AI Service trả `404`, gọi `POST /api/ai/chat/sessions` tạo session rồi retry 1 lần.
  - Nếu AI Service lỗi kết nối/timeout, trả câu fallback thân thiện để UI không bị crash.

---

## 5. Luồng Tủ lạnh (`PantryServiceImpl`)

- `getPantry(userId)`: lấy danh sách `PantryItem` theo `userId`, sắp theo `created_at` giảm dần.
- `addItem(userId, ingredientId, quantity)`: kiểm tra `Ingredient` tồn tại (nếu không → `404`). Dùng native `SELECT ... FOR UPDATE` kiểm tra `(user_id, ingredient_id)`: nếu đã có thì cập nhật `quantity`, chưa có thì tạo mới với UUID.
- `deleteItem(userId, pantryItemId)`: tìm đúng `(id = pantryItemId AND user_id = userId)`; nếu không tìm thấy → `404`.

---

## 6. Resolve URL Ảnh (`MediaUrlResolver`) & Định lượng (`IngredientAmountFormatter`)

- **`MediaUrlResolver` (port từ `be_nckh/app/utils/media_url.py`):**
  1. Nếu `raw_url` là URL `http://`/`https://` hợp lệ (không phải `source.unsplash.com`, thuộc `images.unsplash.com`/`picsum.photos`/`dummyimage.com` hoặc kết thúc bằng đuôi ảnh `.jpg/.jpeg/.png/.webp/.gif/.bmp/.avif`) → trả nguyên `raw_url`.
  2. Chuẩn hóa đường dẫn tương đối (bỏ prefix `static/` nếu có): nếu file tồn tại trong thư mục `static/` trên đĩa → trả `{API_PUBLIC_URL}/static/{normalized}`.
  3. Nếu không có file tĩnh hoặc rỗng: tạo URL placeholder ổn định `https://picsum.photos/seed/{sha1(label)[:12]}/1200/800` (hoặc `DEFAULT_IMAGE_URL` nếu cả `name` lẫn `raw_url` đều rỗng).
- **`IngredientAmountFormatter`:** ghép `quantity` và `unit` bằng dấu cách; `parseLegacyAmount(amount)` tách chuỗi cũ theo khoảng trắng đầu tiên thành `(quantity, unit)` để hỗ trợ trường `amount` deprecated trong `PUT /api/recipes/{id}/ingredients/{riId}`.
