# Đặc tả Thiết kế Giao diện & Trải nghiệm — Bếp Quê (`TSV2026-122`)

> Tài liệu chuẩn hóa ngôn ngữ thiết kế **UI/UX** cho ứng dụng Flutter **Bếp Quê** (`frontend_recomendation_system/`), được tùy chỉnh riêng cho bài toán **ẩm thực truyền thống ĐBSCL kết hợp thị giác AI (`RF-DETR-Medium v5`) & RAG**, dựa trên hệ quy chiếu thực tiễn từ `mobile-app-ui-design` (60/30/10, 8pt grid, Thumb Zone, Peak-End Rule, Spotify Playbook) và đối chiếu trực tiếp với mã nguồn [`lib/core/theme/app_theme.dart`](../lib/core/theme/app_theme.dart).

---

## 1. Triết lý & Ngôn ngữ Thiết kế (Culinary Editorial + Subtle AI)

Trước khi thiết kế hoặc chỉnh sửa bất kỳ màn hình nào, luôn trả lời 3 câu hỏi cốt lõi:
1. **Người dùng đang muốn làm gì?** Giảm tối đa thao tác chạm để đi từ *nguyên liệu có sẵn / ảnh chụp* → *món ăn miền Tây phù hợp* → *hướng dẫn nấu từng bước*.
2. **Màn hình cần mang lại cảm giác gì?** **Ấm áp, gần gũi như sách nấu ăn gia đình**, đáng tin cậy nhưng thông minh và mượt mà.
3. **Điểm nhìn đầu tiên (Visual Focal Point) là gì?** Ảnh món ăn thật, khung ảnh quét nguyên liệu, hoặc thẻ món phù hợp nhất — **không phải** các huy hiệu kỹ thuật hay khung viền công nghiệp.

### Kết hợp quy ước ngành (Food / E-commerce + AI)
- **Từ ngành Ẩm thực (Food & E-commerce):** Ảnh món ăn chất lượng cao là tâm điểm; CTA chính rõ ràng; thông tin nấu nhanh (thời gian, độ khó, khẩu phần, số nguyên liệu khớp) dễ quét bằng mắt.
- **Từ sản phẩm AI/Tech:** Hiệu ứng chuyển cảnh mượt, vẽ bounding box trực quan trên ảnh gốc (`ScanBoundingBoxOverlay`), trạng thái xử lý có phản hồi rõ ràng nhưng **giấu sự phức tạp kỹ thuật** để không tạo cảm giác máy móc, khô cứng.

### 3 Nguyên tắc Chiến lược (Spotify Playbook) áp dụng cho Bếp Quê
1. **The Trojan Horse (Ẩn công nghệ phức tạp trong giao diện quen thuộc):** Người dùng chỉ thấy thao tác chụp ảnh / chọn nguyên liệu như nhật ký bếp quen thuộc, thay vì phải hiểu ngưỡng `conf=0.55`, `RF-DETR` hay `Hybrid RAG`.
2. **The Vanity Mirror (Phản hồi gắn với niềm vui nấu ăn):** Giao tiếp bằng ngôn ngữ thân thiện (*"Đang có X nguyên liệu sẵn trong bếp"*, *"Hoàn thành công thức! Chúc ngon miệng!"*) thay vì thông điệp hệ thống khô khan.
3. **The Comfort Trap (Nhất quán tuyệt đối trên toàn app):** Cả 5 tab (`Trang chủ`, `Công thức`, `Quét AI`, `Tủ lạnh`, `Chat AI`) và 4 màn hình chuyên sâu đều dùng chung 1 hệ thẻ (`AppDecorations.card`), 1 hệ header (`AppHeaderBar`), 1 ngôn ngữ chip/nút và 1 quy tắc điều hướng.

### Quy tắc tách bạch 2 góc nhìn (UI Lens vs UX Lens)
- **UX Lens (Cấu trúc trước):** Luồng màn hình trước/sau, thành phần MVP cần giữ, vị trí nút trong **Thumb Zone**, thứ tự đọc **F-Pattern**, giảm chi phí tương tác (hiện sẵn gợi ý thay vì giấu sau nhiều lần bấm).
- **UI Lens (Thị giác sau):** Tỷ lệ màu **60/30/10**, phân cấp chữ **Lora + Be Vietnam Pro**, lưới **8pt**, đổ bóng đồng tông ấm và hình ảnh. Không trộn lẫn 2 góc nhìn khi rà soát màn hình.

---

## 2. Hệ thống Thị giác — UI Lens (`lib/core/theme/app_theme.dart`)

### 2.1. Quy tắc màu 60 / 30 / 10 ("Ấm áp Miền Tây")

| Tỷ lệ | Nhóm màu | Token trong `AppColors` | Mã Hex | Vai trò sử dụng |
|---|---|---|---|---|
| **60%** | Nền & bề mặt trung tính ấm | `canvas`, `surface`, `surfaceMuted`, `border` | `#FAF6EF`, `#FFFDF9`, `#F3ECE1`, `#E8DFD1` | Nền giấy gạo toàn app (`AppScreenBackground`), thẻ nội dung trắng ngà, ô lót icon, viền linen mảnh `0.9px` |
| **30%** | Chữ & cấu trúc tương phản | `ink`, `inkSecondary`, `inkMuted` | `#261E18`, `#6B5E52`, `#9A8D80` | Tiêu đề `100%` (`ink`), nội dung phụ `~70%` (`inkSecondary`), metadata/placeholder (`inkMuted`) |
| **10%** | Thương hiệu & điểm nhấn | `primary`, `primaryDark`, `accent` | `#2D5A3D`, `#1B3A27`, `#C86D3B` | **Xanh lá dứa trầm** cho CTA chính & tab active; **Cam đất nung** cho badge `Phù hợp nhất`, `Nổi bật`, `Thiếu`, `Thủ công`, link hành động |

- **Biến thể nền nhẹ (5–10% opacity):** `primarySoft` (`#E7F0E9`), `primaryBorder` (`#C5DACB`), `accentSoft` (`#F9ECE3`), `accentBorder` (`#EBCBB6`) dùng cho badge, chip đã chọn và nút phụ.
- **Màu ngữ nghĩa (Semantic):** Chỉ dùng `warning` (`#B47420` / `#FBF3E4`) cho lưu ý/mẹo và `danger` (`#B43C2F` / `#FCECE9`) cho lỗi hoặc hành động xóa — không lạm dụng màu đỏ gây căng thẳng.

### 2.2. Typography Hierarchy (`GoogleFonts.lora` + `GoogleFonts.beVietnamPro`)
Giới hạn **2 họ chữ**, **4 bậc kích thước chính** và **2 độ đậm chủ đạo** (`w500/w400` cho nội dung, `w600/w700` cho tiêu đề/nhãn):

1. **Display / Header (`GoogleFonts.lora`, `w700`):** `21–25px` — Tên thương hiệu trên `AppHeaderBar`, tiêu đề Hero Banner, tên món ở `DetailRecipeScreen`, tiêu đề bước ở `DetailStepScreen`.
2. **Section / Dish Title (`GoogleFonts.lora`, `w700`):** `15–19px` — Tiêu đề mục (`_SectionTitle`), tên món trên card (`RecipeScreen`, `HomeScreen`, `ScanRecipeSuggestionSection`, `ChatMessageBubble`).
3. **Body & Controls (`GoogleFonts.beVietnamPro`, `w400`/`w600`):** `13.5–15px` — Mô tả món, các bước nấu, bong bóng chat, nút bấm CTA (`w600`).
4. **Caption & Metadata (`GoogleFonts.beVietnamPro`, `w500`/`w600`):** `11–12.5px` — Thời gian nấu, khẩu phần, độ khó, nguồn RAG, telemetry AI.

> **Quy tắc nhấn giá trị:** Với thẻ thống kê (`SettingsStatPill`, bước nấu `DetailStepScreen`), **giá trị số phải lớn và đậm hơn nhãn mô tả** (vd: số `96` cỡ `19px w700`, nhãn `Công thức` cỡ `11.5px`).

### 2.3. Hệ lưới khoảng cách (8-Point Grid) & Vùng chạm
- Mọi khoảng cách ưu tiên bội số của **4 và 8**: `4, 8, 12, 16, 20, 24, 32`.
  - Khoảng cách nội bộ cùng nhóm (icon ↔ chữ, dòng tiêu đề ↔ metadata): `4–8px`.
  - Khoảng cách giữa các phần tử trong card: `12–16px`.
  - Khoảng cách tách nhóm / section trên màn hình: `16–24px` (quy tắc gấp đôi khoảng cách liên quan).
  - Padding lề ngang chuẩn màn hình: `20px`; padding bên trong thẻ: `16px`.
- **Kích thước chạm tối thiểu:** Mọi nút, chip hoặc icon tương tác tối thiểu **`44×44pt`** (các CTA chính dùng chiều cao `46–50px`).

### 2.4. Đổ bóng đồng tông (Tinted Shadows) & Hình ảnh
- **Tinted Shadow chuẩn:** Dùng `AppDecorations.softShadow` (`Color(0x0D3D2B1F)`, `blurRadius: 16`, `offset: Offset(0, 6)`) — sắc nâu ấm đồng bộ nền giấy gạo, **không dùng đen/xám thuần**.
- **Bo góc thống nhất:** Nút & chip nhỏ (`14px` hoặc pill `999`), card nội dung (`18–20px`), hero banner & bottom sheet (`24–26px`).
- **Hình ảnh & Bounding Box:** Ảnh món ăn thật (`banan.jpg`, ảnh món từ Backend) chỉ đặt trong các khối nội dung/hero banner bên dưới (`AppFeastBannerCard`), **không đặt ảnh nền phức tạp ở `AppHeaderBar`** (header giữ nền trắng ngà `#FFFDF9` sạch sẽ, logo `logo.png` bo góc `13px`, chữ `Lora` sắc nét). Khung AI trong `ScanBoundingBoxOverlay` dùng bảng 6 màu đất-ẩm thực (`#2D5A3D`, `#C86D3B`, `#B47420`, `#3B6E8C`, `#7A4E6D`, `#5B7A3B`) hài hòa trên nền ảnh thực phẩm.

---

## 3. Cấu trúc Trải nghiệm — UX Lens & Bản đồ Màn hình

### Nguyên tắc bố cục cốt lõi
1. **Thumb Zone (1/3 dưới màn hình):** Đặt toàn bộ hành động chính trong tầm ngón cái:
   - `AppBottomNavBar` (tab `Quét AI` nổi bật ở chính giữa).
   - Thanh CTA dính đáy `Bắt đầu nấu` ở `DetailRecipeScreen`.
   - Thanh điều hướng dính đáy `Bước trước / Bước tiếp` ở `DetailStepScreen`.
   - Thanh nhập câu hỏi dính đáy ở `ChatScreen` và `FAB` `Thêm nguyên liệu` ở `PantryScreen`.
2. **F-Pattern & Giảm chi phí tương tác:**
   - Đưa thẳng 32 nguyên liệu AI ra lưới Trang chủ, đưa câu hỏi mẫu ra Chat khi trống, đưa chip định lượng nhanh (`200g`, `500g`, `1 kg`, `2 quả`, `1 bó`) vào sheet thêm tủ lạnh thay vì bắt người dùng gõ mọi thứ.
3. **Màn hình chuyên sâu không hiện Bottom Nav:** `DetailRecipeScreen`, `DetailStepScreen`, `HistoryRecognizeScreen`, `SettingsScreen` ẩn `AppBottomNavBar` để giữ tập trung tuyệt đối.

### Bản đồ 5 Tab + 4 Màn hình (Kèm 4 trạng thái chuẩn)

| Màn hình | Mục tiêu chính | Điểm nhấn đầu tiên | CTA chính (Thumb Zone) | Trạng thái bắt buộc |
|---|---|---|---|---|
| **Trang chủ (`/home`)** | Khám phá món & chọn nhanh nguyên liệu | Hero Banner `AppFeastBannerCard` | Tab `Quét AI` / nút `Quét ảnh AI` & `Tủ lạnh` | Loading skeleton, Empty hint, Error card + Pull-to-refresh, Loaded |
| **Công thức (`/recipe`)** | Tìm & lọc 96 món ăn ĐBSCL | Ảnh món ăn lớn `196px` trên từng card | Thẻ công thức & chip lọc độ khó | Loading indicator, Empty + `Xóa bộ lọc`, Error + `Thử lại`, Loaded + `Tải thêm` |
| **Quét AI (`/scan`)** | Chụp ảnh nhận diện `RF-DETR` & gợi ý món | Khung ảnh quét + Bounding Box + thẻ `Phù hợp nhất` | `Chụp ảnh` / `Thư viện` & `Gợi ý` / `Lưu tủ` | Scanning skeleton, Empty guide + `Thêm thủ công`, Inline Error, Results + RAG badge |
| **Tủ lạnh (`/pantry`)** | Quản lý nguyên liệu sẵn có & gợi ý 1 chạm | Banner tổng quan tủ lạnh | `Gợi ý món từ tủ lạnh` & FAB `Thêm nguyên liệu` | Loading, Empty illustration + CTA thêm đầu tiên, Error + `Thử lại`, Item list |
| **Chat AI (`/chat`)** | Hỏi đáp nấu ăn gắn ngữ cảnh Tủ lạnh | Bong bóng hướng dẫn + thẻ món gợi ý | Ô nhập liệu + nút gửi + chip câu hỏi nhanh | Loading sessions/messages, Typing indicator, Error + `Thử lại`, Conversation |
| **Chi tiết món (`/detail-recipe/:id`)** | Xem nguyên liệu (có/thiếu) & tổng quan bước | Ảnh món `SliverAppBar` + tên món `Lora` | Thanh dính đáy `Bắt đầu nấu (X bước)` | Loading, Error + `Thử lại`, Empty steps hint, Detail view |
| **Từng bước (`/detail-step/:id`)** | Nấu ăn tập trung không xao nhãng | Số bước lớn + thẻ hướng dẫn căn giữa | Thanh dính đáy `Bước trước / Bước tiếp (Hoàn tất)` | Loading, Error + `Thử lại`, Empty steps, Step progress |
| **Lịch sử quét (`/history-recognize`)** | Xem lại các phiên nhận diện cục bộ | Thẻ tổng hợp số phiên quét | Bộ lọc thời gian + nút đáy `Quét thêm` | Loading skeleton, Empty + `Quét ngay`, Error + `Thử lại`, History list |
| **Hệ thống (`/settings`)** | Giám sát 3 tầng & tiện ích đề tài | 3 `SettingsStatPill` (Tủ lạnh / Lần quét / Công thức) | `Kiểm tra kết nối hệ thống (/health)` | Checking spinner, Online telemetry card, Offline fallback notice, Confirm clear history |

---

## 4. Thiết kế Cảm xúc — Peak-End Rule & Vòng phản hồi

Theo nguyên lý **Peak-End Rule** (Daniel Kahneman), người dùng ghi nhớ rõ nhất **khoảnh khắc đỉnh (Peak)** và **khoảnh khắc kết thúc (End)**:

1. **Peak Moments (Khoảnh khắc ấn tượng nhất):**
   - **Tại `ScanScreen`:** Ngay sau khi chụp ảnh, khung nhận diện màu đất-ẩm thực hiện chính xác lên từng nguyên liệu cùng thẻ **Món phù hợp nhất** nổi bật bằng badge cam đất `Phù hợp nhất` và tỷ lệ khớp nguyên liệu (`X/Y nguyên liệu`).
   - **Tại `PantryScreen`:** Bấm 1 chạm `Gợi ý món từ tủ lạnh` mở ngay danh sách món xếp hạng khớp nhiều nguyên liệu sẵn có nhất.
2. **End Moments (Kết thúc trọn vẹn, có điểm tựa quay lại):**
   - **Tại `DetailStepScreen`:** Khi hoàn tất bước cuối cùng, nút chuyển thành `Hoàn tất` kèm SnackBar chúc mừng (*"Hoàn thành công thức! Chúc ngon miệng!"*) trước khi quay về chi tiết món.
   - **Tại `ScanScreen` → `PantryScreen`:** Lưu nguyên liệu quét được vào tủ lạnh có thông báo rõ số lượng đã lưu thành công.
3. **Giảm Negative Peaks (Chờ đợi, Trống, Lỗi):**
   - Luôn hiển thị skeleton / progress có ngữ cảnh (*"Đang gợi ý món phù hợp..."*, *"Bếp Quê đang tư vấn..."*, *"Đang kiểm tra 3 tầng..."*).
   - Mọi trạng thái trống đều hướng dẫn hành động tiếp theo (không để màn hình trắng trơn).
   - Mọi thao tác xóa lịch sử quét đều có hộp thoại xác nhận rõ ràng trước khi thực thi.

---

## 5. Mẫu Thông minh (Smart Patterns) & Quy tắc Chống lỗi (Anti-Patterns)

### Smart Patterns đang áp dụng
- **Tìm kiếm không bao giờ trống:** `_HomeSearchSheet` và `RecipeScreen` hiển thị sẵn danh sách nguyên liệu/món gợi ý ngay khi mở.
- **Chọn nhanh trước khi nhập tay:** Sheet thêm nguyên liệu ở `ScanScreen` có 10 nguyên liệu gợi ý nhanh; sheet thêm tủ lạnh ở `PantryScreen` có chip định lượng nhanh (`200g`, `500g`, `1 kg`...).
- **Thích ứng theo ngữ cảnh người dùng:** `DetailRecipeScreen` tự đổi màu xanh/cam (`Đã có` / `Thiếu`) khi đi từ `ScanScreen` hoặc `PantryScreen`, và hiển thị định lượng chuẩn khi mở từ `HomeScreen` / `RecipeScreen`.

### Anti-Patterns TUYỆT ĐỐI TRÁNH trong `frontend_recomendation_system/`
- **KHÔNG** dùng màu xanh neon Tailwind mặc định (`#16A34A`, `#22C55E`) hoặc nền xám-xanh lạnh (`#0F172A`, `#64748B`, `#F8FAFC`).
- **KHÔNG** dùng `GoogleFonts.inter` thay thế cho `AppTextStyles` (`Lora` + `Be Vietnam Pro`).
- **KHÔNG** gắn emoji máy móc (`🤖`, `✍️`, `⭐`, `🧊`, `🍳`) lên badge kỹ thuật hoặc prompt gợi ý; ưu tiên text sạch hoặc `Icons.*` nhất quán.
- **KHÔNG** dùng bóng đen/xám thuần (`Color(0x14000000)`) trên nền kem ấm; luôn dùng `AppDecorations.softShadow`.
- **KHÔNG** nhét tất cả widget vào một file Screen hàng nghìn dòng — tách widget con sang `features/<name>/presentation/widgets/`.
- **KHÔNG** tạo nút bấm hoặc vùng chạm nhỏ hơn `44×44pt`, và **KHÔNG** import ngược từ `core/` hoặc `shared/` vào `features/`.

---

## 6. Checklist kiểm tra nhanh khi chỉnh sửa UI

1. Đã dùng token từ `AppColors`, `AppTextStyles`, `AppDecorations` trong [`core/theme/app_theme.dart`](../lib/core/theme/app_theme.dart) chưa?
2. Có còn màu neon cũ (`#16A34A`/`#22C55E`) hoặc `GoogleFonts.inter` nào sót lại không?
3. Tiêu đề / tên món đã dùng serif `Lora`, còn nội dung / metadata dùng `Be Vietnam Pro` chưa?
4. Khoảng cách có theo lưới `4 / 8 / 12 / 16 / 20 / 24` và giữ tỷ lệ `60/30/10` không?
5. CTA chính có nằm trong vùng ngón cái (dưới 1/3 màn hình) và đạt tối thiểu `44×44pt` không?
6. Đã thiết kế đủ 4 trạng thái (Loading / Empty / Error / Success) với microcopy tự nhiên chưa?
7. Không vi phạm ranh giới Feature-First (`core/` & `shared/` độc lập, giao tiếp xuyên feature qua barrel).
8. Đã chạy `flutter analyze --no-pub` (0 issues) và `flutter test --no-pub` (all passed) sau khi sửa chưa?
