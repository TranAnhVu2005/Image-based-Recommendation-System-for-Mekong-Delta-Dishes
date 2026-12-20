---
name: bep-que-gradient-ui
description: Hệ thống thiết kế UI/UX theo ngôn ngữ Gradient chuyển sắc dành riêng cho ứng dụng Flutter Bếp Quê (TSV2026-122 — Ẩm thực truyền thống ĐBSCL + AI RF-DETR + Trợ lý Opop). Áp dụng khi thiết kế hoặc viết lại màn hình, widget, nút bấm, thẻ món ăn, progress bar và trạng thái tương tác trên mobile Flutter.
---

# Bếp Quê — Gradient UI Design Skill (Flutter Mobile Edition)

> Bản tùy biến từ **Gradient Design Skill (Web)** sang ứng dụng di động **Flutter — Bếp Quê** (`frontend_recomendation_system/`). Mọi thành phần giao diện sử dụng **chuyển sắc màu (gradient) làm ngôn ngữ thị giác chính**, kết hợp bản sắc ẩm thực miền Tây Nam Bộ, linh vật chú ếch **Opop**, ảnh món ăn thật và tính dễ đọc trên màn hình điện thoại.

---

## 1. Triết lý cốt lõi ("Gradient as Primitive — Bếp Quê Edition")

Giữ nguyên 5 nguyên tắc nền tảng của Gradient Skill nhưng tối ưu cho **Mobile App Ẩm thực + AI**:

1. **Gradient là ngôn ngữ thị giác chính (không phải trang trí phụ):**
   - Nút hành động chính (`CTA`), nút Camera trung tâm, thanh tiến độ nấu ăn, thẻ nổi bật (`Phù hợp nhất`, thẻ quét ảnh, thẻ chào Opop) và tiêu đề lớn đều dùng chuyển sắc mượt thay vì mảng màu phẳng đơn điệu.
2. **Trục 2 token tạo trải nghiệm 3 màu không bị đục:**
   - Hai đầu mút màu được chọn có khoảng cách góc màu (hue) vừa đủ để **điểm giữa tự nhiên tươi và ấm**, tránh vùng chuyển sắc xám đục.
3. **Màu đặc (Solid) chỉ dùng làm fallback cho chi tiết nhỏ:**
   - Nhãn text nội dung, icon nhỏ (`≤ 20dp`), chip chữ nhỏ, đường kẻ mảnh (`≤ 1dp`) dùng màu solid để đảm bảo sắc nét. Mọi bề mặt đủ lớn (`≥ 44dp`) để nhìn rõ chuyển sắc đều dùng gradient.
4. **Nhịp điệu 2 họ chữ + 1 Mono (tối ưu tiếng Việt):**
   - Display font cá tính làm nền cho hiệu ứng chữ gradient (`ShaderMask`), body font sạch và thoáng lùi lại để màu chuyển sắc và ảnh món ăn tỏa sáng.
5. **Lưới 8pt làm bộ ổn định thị giác:**
   - Khi màu sắc luôn chuyển động mượt, khoảng cách chuẩn theo bội số `8px` giữ cho bố cục hiện đại, nhịp nhàng và không bị rối mắt trên màn hình điện thoại.

### Vì sao thay trục Tím–Hồng web (`#990FFA → #E60076`)?
Trục tím–hồng rất hợp với web sáng tạo/SaaS công nghệ, nhưng trên app ẩm thực có **ảnh món ăn thật (cá kho tộ, canh chua, rau xanh)** và linh vật **Opop xanh lá**, sắc tím–hồng dễ gây cảm giác lạnh, giảm độ "ngon miệng" (appetite appeal). Vì vậy bản Bếp Quê giữ nguyên cơ chế **trục 2 token tạo 3 sắc mượt** nhưng chuyển sang 2 trục màu ẩm thực:
- **Lá Dứa → Ngọc Bích** (bản sắc Bếp Quê & Opop).
- **Lửa Bếp → Mật Đường** (năng lượng ẩm thực & điểm nhấn nổi bật).

---

## 2. Hệ thống Design Tokens (`AppColors` & `AppGradients`)

### 2.1. Bảng màu chuẩn

| Token | Mã Hex | Vai trò trong Bếp Quê |
|---|---|---|
| `brandStart` | `#155E3F` | Đầu trục chính — xanh lá dứa đậm (CTA, header accent, link, text gradient start) |
| `brandMid` *(tự sinh)* | `#227F53` | Điểm giữa mượt của trục chính |
| `brandEnd` | `#2E9E66` | Cuối trục chính — xanh ngọc bích tươi (hover/pressed, nút Camera, progress fill) |
| `energyStart` | `#D94E28` | Đầu trục điểm nhấn — đỏ đất nung / lửa bếp (badge `Phù hợp nhất`, `Nổi bật`, streak Opop) |
| `energyMid` *(tự sinh)* | `#E8761A` | Điểm giữa ấm mượt của trục điểm nhấn |
| `energyEnd` | `#F59E0B` | Cuối trục điểm nhấn — vàng mật đường (highlight, ngôi sao hoàn thành) |
| `surface` | `#FFFFFF` | Nền thẻ nội dung, bottom sheet, dialog |
| `surfaceWarm` | `#FFFDF9` | Đầu gradient nền màn hình |
| `surfaceWarmEnd` | `#F5EDE2` | Cuối gradient nền màn hình (dịu mắt, tôn ảnh món ăn) |
| `textPrimary` | `#111827` | Tiêu đề, tên món, nhãn chính |
| `textSecondary` | `#4B5563` | Mô tả, hướng dẫn bước nấu |
| `textMuted` | `#6B7280` | Metadata phụ, placeholder, chú thích |
| `success` | `#16A34A` | Xác nhận, đã có nguyên liệu, hoàn tất bước |
| `warning` | `#D97706` | Lưu ý, nguyên liệu sắp hết / mẹo nấu |
| `danger` | `#DC2626` | Lỗi, thiếu nguyên liệu quan trọng, hành động xóa |
| `borderSubtle` | `#E8DFD1` | Viền mảnh mặc định cho thẻ không dùng gradient border |

### 2.2. Định nghĩa `AppGradients` chuẩn trong Flutter

```dart
abstract final class AppGradients {
  /// Trục thương hiệu chính: Lá Dứa → Ngọc Bích (dùng cho CTA, tab Camera, progress, display text).
  static const LinearGradient brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFF155E3F), Color(0xFF227F53), Color(0xFF2E9E66)],
  );

  /// Trục năng lượng ẩm thực: Lửa Bếp → Mật Đường (dùng cho badge Phù hợp nhất, Peak-End, nhấn Quét ảnh).
  static const LinearGradient energy = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[Color(0xFFD94E28), Color(0xFFE8761A), Color(0xFFF59E0B)],
  );

  /// Nền chuyển sắc nhẹ cho toàn bộ màn hình — giúp ảnh món ăn thật nổi bật mà không rối mắt.
  static const LinearGradient ambientSurface = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[Color(0xFFFFFDF9), Color(0xFFF5EDE2)],
  );

  /// Scrim tối phủ dưới ảnh món ăn để chữ trắng luôn đạt độ tương phản AA.
  static const LinearGradient imageScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[Colors.transparent, Color(0xCC111827)],
  );
}
```

---

## 3. Typography (Chuẩn 100% tiếng Việt + Thang 7 bậc)

### 3.1. Ba họ chữ
| Vai trò | Font (`google_fonts`) | Lý do chọn thay bản web |
|---|---|---|
| **Display / Headings** | `Plus Jakarta Sans` (`w700`–`w800`) *(hoặc `Bricolage Grotesque`)* | Cá tính hiện đại, nét đậm đẹp khi đổ màu gradient (`ShaderMask`); **hỗ trợ đầy đủ dấu kép tiếng Việt** (thay cho `Space Grotesk` vốn hay lệch dấu `ệ`, `ộ`, `ử`). |
| **Body / UI Controls** | `Be Vietnam Pro` (`w400`–`w600`) | Thiết kế riêng cho tiếng Việt, mở chữ rộng, đọc cực nhanh trên màn hình nhỏ thay cho `Montserrat`. |
| **Numeric / Technical** | `JetBrains Mono` (`w500`–`w700`) | Dùng cho định lượng (`200g`, `15 phút`), phần trăm khớp (`96%`), số bước (`01/05`), bộ đếm thời gian. |

### 3.2. Thang kích thước 7 bậc (từ Gradient Skill)

| Bậc | Cỡ chữ | Weight gợi ý | Ứng dụng trong Bếp Quê |
|---|---:|---|---|
| **xs** | `12px` | `w500` | Fine print, metadata phụ, số đếm nhỏ trên badge |
| **sm** | `14px` | `w400`–`w500` | Caption, helper text, nhãn chip, thời gian nấu |
| **base** | `16px` | `w400`–`w500` | Body mặc định, nội dung bước nấu, tin nhắn Chat Opop |
| **lg** | `18px` | `w600` | Lead text, tên món trên thẻ lớn, tiêu đề card |
| **xl** | `24px` | `w700` | Tiêu đề mục (h3), tiêu đề trong modal/sheet |
| **2xl** | `30px` | `w700`–`w800` | Tiêu đề trang (h2), tên món tại `DetailRecipeScreen` |
| **3xl** | `36px` | `w800` | Hero heading ngắn (h1), khoảnh khắc hoàn tất Peak-End |

---

## 4. Lưới khoảng cách 8pt & Quy tắc bố cục Mobile

- **Baseline grid:** Mọi margin, padding và gap là bội số của **`8dp`** (`8, 16, 24, 32, 40, 48`). Chỉ dùng `4dp` cho vi chi tiết gắn chặt (icon ↔ text trong 1 pill).
- **Lề ngang màn hình:** `16dp` (hoặc `20dp` trên màn hình lớn `≥ 400dp`).
- **Padding trong thẻ:** `16dp` cho thẻ thường, `24dp` cho hero card và bottom sheet.
- **Vùng chạm tối thiểu (Touch Target):** Mọi nút, icon button, chip lọc ≥ **`44×44dp`**; nút CTA chính trong **Thumb Zone** (1/3 dưới màn hình) cao **`48–56dp`**.
- **Bo góc thống nhất:** Chip/pill (`999`), nút & input (`16dp`), thẻ món (`20dp`), hero card & bottom sheet (`24dp`).

---

## 5. Kỹ thuật cài đặt Gradient chuẩn trong Flutter

### 5.1. Gradient Button (nút chính có hiệu ứng nhấn)
- Dùng `DecoratedBox(decoration: BoxDecoration(gradient: AppGradients.brand, borderRadius: BorderRadius.circular(16)))` bọc `Material(color: Colors.transparent)` + `InkWell` để giữ hiệu ứng ripple.
- Khi nhấn (`pressed`): scale nhẹ `0.97` (`AnimatedScale` 120ms). Khi `disabled`: giảm `opacity: 0.45`.

### 5.2. Display Gradient Text (`ShaderMask`)
- **Chỉ dùng cho tiêu đề ngắn 1–2 dòng** (`24px`–`36px`, `w700–w800`, như tên app **Bếp Quê**, tiêu đề *"Hôm nay nấu gì?"*, chữ *"Hoàn tất!"*).
- **Không dùng** `ShaderMask` cho đoạn văn dài, body text hoặc nhãn metadata.
```dart
ShaderMask(
  blendMode: BlendMode.srcIn,
  shaderCallback: (Rect bounds) => AppGradients.brand.createShader(bounds),
  child: Text(title, style: displayStyle),
)
```

### 5.3. Gradient Border Card (thẻ nổi bật viền chuyển sắc)
- Dùng cho thẻ **Món phù hợp nhất**, **Thẻ quét nguyên liệu**, và **Thẻ chào của Opop**:
  - `Container` ngoài: `padding: const EdgeInsets.all(1.5)`, nền `AppGradients.brand` hoặc `AppGradients.energy`, `borderRadius: BorderRadius.circular(20)`.
  - `Container` trong: nền `Colors.white`, `borderRadius: BorderRadius.circular(18.5)`.

### 5.4. Animated Gradient Progress Bar
- Thanh tiến độ bước nấu (`DetailStepScreen`) và tỷ lệ khớp nguyên liệu (`X/Y`): dùng `AnimatedFractionallySizedBox` với nền `AppGradients.brand` (hoặc `AppGradients.energy` khi đạt `100%`).

---

## 6. Đặc tả áp dụng cho 5 Tab + 3 Màn hình chuyên sâu

| Màn hình | Ứng dụng Gradient đặc trưng | Trạng thái & Thumb Zone |
|---|---|---|
| **Trang chủ (`/home`)** | Tiêu đề ngắn `ShaderMask` (`brand`); **Hero CTA Card** 2 tầng dùng `brand` + viền phát sáng nhẹ; chip danh mục active đổ `brand`, inactive dùng `surface` + viền mảnh. | Thanh tìm kiếm trên; CTA quét ảnh và chip lọc nằm trong tầm tay. |
| **Kho công thức (`/recipe`)** | Thẻ món nền trắng với ảnh lớn phủ `imageScrim`; badge `Nổi bật` dùng `energy`; chip lọc độ khó active đổ `brand`. | Loading shimmer chuyển sắc nhẹ; Empty có nút `Xóa bộ lọc` gradient. |
| **Quét ảnh (`/scan` & `InAppCameraScreen`)** | Nút **Chụp ảnh** dùng `brand`; thẻ **Món phù hợp nhất** dùng **Gradient Border (`energy`)**; thanh độ khớp nguyên liệu dùng gradient progress. | Không hiển thị badge kỹ thuật (`ms`, `RAG`); nút `Tìm món` & `Lưu tủ bếp` nằm ngay dưới khung ảnh. |
| **Tủ bếp của tôi (`/pantry`)** | Card tổng quan chứa `shelf.png` với nền chuyển sắc ấm; nút **Tìm món nấu được ngay** & FAB `Thêm nguyên liệu` dùng `brand`. | Chip định lượng nhanh (`200g`, `500g`, `1 kg`) trong `PantryAddIngredientSheet`. |
| **Chatbox Opop (`/chat`)** | Header chào Opop dùng **Gradient Border (`brand`)**; bong bóng người dùng đổ `brand`; nút gửi dùng `brand`; hiệu ứng **typewriter streaming** mượt. | Chip câu hỏi nhanh phía trên ô nhập liệu; khi Opop suy nghĩ dùng ảnh `2.png` + shimmer nhẹ. |
| **Chi tiết món (`/detail-recipe/:id`)** | Ảnh `SliverAppBar` phủ `imageScrim`; tên món `Plus Jakarta Sans 30px`; chip *Đã có* (`success` solid), *Thiếu* (`energyStart` solid); thanh dính đáy `Bắt đầu nấu` dùng `brand`. | Chuyển đổi sang màn hình bước nấu 1 chạm. |
| **Từng bước (`/detail-step/:id`)** | Thanh tiến độ trên đỉnh dùng **Animated Gradient Progress Bar** (`brand` → `energy` ở bước cuối); minh họa Opop `step_1..step_5.png`; số bước dùng `JetBrains Mono`. | Hộp thoại chúc mừng Peak-End dùng viền `energy` + chữ gradient *"Hoàn tất!"*. |
| **Lịch sử quét (`/history-recognize`)** | Thẻ thống kê số lần quét với số `JetBrains Mono` đổ `brand`; viền thẻ phiên quét gần nhất nổi bật nhẹ. | Empty state có minh họa + CTA `Quét ngay` gradient. |

### 6 trạng thái tương tác bắt buộc cho mỗi Component
1. **Default:** Đúng token `AppGradients` / `AppColors`.
2. **Pressed / Active:** Scale `0.97` + chuyển sắc tối hơn 10% (hoặc ripple trắng mờ).
3. **Focused (Web / Keyboard):** Viền `2dp` màu `brandStart` cách mép `2dp` (nhìn rõ cả trên nền solid lẫn gradient).
4. **Disabled:** `opacity: 0.45`, bỏ bóng và không phản hồi tap.
5. **Loading:** Shimmer chuyển sắc ấm `#F3ECE1 → #FFFFFF → #F3ECE1` (không dùng spinner đơn điệu che màn hình).
6. **Error / Empty:** Màu `danger` chỉ dùng cho lỗi; luôn có câu mô tả tự nhiên + nút `Thử lại` hoặc hành động tiếp theo.

---

## 7. Accessibility (WCAG 2.2 AA cho Gradient)

1. **Kiểm tra độ tương phản dọc toàn bộ dải gradient:** Mọi chữ trắng đặt trên `AppGradients.brand` hoặc `AppGradients.energy` phải đạt tỷ lệ tương phản **`≥ 4.5:1`** (chữ thường) hoặc **`≥ 3:1`** (chữ lớn `≥ 24px`) **tại cả 3 điểm đầu — giữa — cuối**, không chỉ ở 1 đầu mút.
   - *(Lưu ý riêng với `#F59E0B`: nếu dùng chữ trắng nhỏ trên nền vàng mật đường, chuyển sang nền đậm hơn `#D94E28 → #C2410C` hoặc dùng chữ tối `#111827` cho badge nhỏ.)*
2. **Không chỉ dùng màu/hướng gradient để truyền nghĩa:** Mọi trạng thái (*Đã có*, *Thiếu*, *Phù hợp nhất*, *Hoàn tất*) bắt buộc đi kèm **nhãn chữ hoặc icon**.
3. **Touch target & Semantic label:** Mọi nút tương tác ≥ `44×44dp` và có `Semantics` / `tooltip` rõ nghĩa cho trình đọc màn hình.
4. **Hỗ trợ giảm chuyển động:** Tôn trọng `MediaQuery.disableAnimations` cho các hiệu ứng shimmer, scale và progress bar.

---

## 8. Quality Gates (Checklist kiểm duyệt khi viết lại giao diện)

- [ ] Chỉ dùng đúng 2 trục gradient (`AppGradients.brand` và `AppGradients.energy`) + `ambientSurface` — không pha thêm gradient tím/xanh neon tùy hứng.
- [ ] Không còn mã màu hardcode rải rác; mọi token đi qua `AppColors` / `AppGradients`.
- [ ] Display font (`Plus Jakarta Sans`) chỉ dùng cho tiêu đề; `Be Vietnam Pro` cho body; `JetBrains Mono` cho số/định lượng/tiến độ.
- [ ] `ShaderMask` chỉ áp dụng lên tiêu đề ngắn (1–2 dòng), không đổ lên đoạn văn dài.
- [ ] Mọi khoảng cách đều bám lưới `8dp` (chỉ dùng `4dp` cho vi chi tiết icon–text).
- [ ] Chữ trên nền gradient đạt tương phản AA tại mọi điểm dọc dải màu.
- [ ] Tất cả nút chính nằm trong Thumb Zone, kích thước chạm ≥ `44×44dp`, có đủ 6 trạng thái tương tác.
- [ ] Chạy `flutter analyze --no-pub` (0 issues) và `flutter test --no-pub` (all passed) sau khi triển khai.
