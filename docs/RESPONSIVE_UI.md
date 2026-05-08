# Responsive UI (Android release / all devices)

## App-wide

- **`main.dart`** wraps the app with **`clampAppTextScale()`** to limit very large system text scaling (common on some OEM skins), which often causes **RenderFlex overflow** next to fixed-height rows.
- Adjust caps in `lib/presentation/widgets/responsive_layout.dart` (`minScale` / `maxScale`) if you need stricter or looser limits.

## Images

- Prefer **`LayoutBuilder`** or **`MediaQuery.sizeOf(context)`** so width/height derive from the parent or screen, not hard-coded pixels.
- **Posters / hero fills:** `ResponsiveAspectImage` → width from constraints, height = width ÷ `aspectRatio`, **`BoxFit.cover`**.
- **Logos / full image visible:** `ResponsiveContainImage` → **`BoxFit.contain`** inside bounded `SizedBox`.
- Avoid `Image.network`/`CachedNetworkImage` with **only** intrinsic size inside an unbounded `Row`/`Column` without `Expanded`/`Flexible`.

## Layout rules

- **`Expanded` / `Flexible`** in `Row`/`Column` when children compete for space.
- **`FittedBox`** for text that must shrink inside a tight chip (use `minScale` / `maxLines`).
- **`SingleChildScrollView`** for long forms on short screens or landscape.
- **`SafeArea`** where notches / gesture bars eat insets.

## Sample (copy-paste)

```dart
import 'package:anajak_app/presentation/widgets/responsive_layout.dart';

// Full-width banner, 16:9, crops to fill
ResponsiveAspectImage(
  imageUrl: 'https://example.com/banner.jpg',
  aspectRatio: 16 / 9,
  borderRadius: BorderRadius.circular(12),
)

// Poster 2:3 inside a padded column
Padding(
  padding: const EdgeInsets.symmetric(horizontal: 16),
  child: ResponsiveAspectImage(
    imageUrl: posterUrl,
    aspectRatio: 2 / 3,
  ),
)
```
