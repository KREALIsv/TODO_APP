import 'dart:math' as math;
import 'dart:ui';

/// WCAG 2.x relative luminance + contrast helpers for schedule chips.
double wcagContrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

bool meetsWcagAa(Color foreground, Color background, {double minRatio = 4.5}) {
  return wcagContrastRatio(foreground, background) >= minRatio;
}

/// Round channels to 8-bit sRGB (what Flutter paints on screen).
Color quantizeTo8Bit(Color color) {
  return Color.fromARGB(
    (color.a * 255.0).round().clamp(0, 255),
    (color.r * 255.0).round().clamp(0, 255),
    (color.g * 255.0).round().clamp(0, 255),
    (color.b * 255.0).round().clamp(0, 255),
  );
}

bool meetsWcagAaQuantized(
  Color foreground,
  Color background, {
  double minRatio = 4.5,
}) {
  return meetsWcagAa(
    quantizeTo8Bit(foreground),
    quantizeTo8Bit(background),
    minRatio: minRatio,
  );
}

/// Among [candidates], pick the color with the highest contrast vs [background].
Color bestContrastingColor(Color background, Iterable<Color> candidates) {
  Color? best;
  var bestRatio = -1.0;
  final bg = quantizeTo8Bit(background);
  for (final candidate in candidates) {
    final ratio = wcagContrastRatio(quantizeTo8Bit(candidate), bg);
    if (ratio > bestRatio) {
      bestRatio = ratio;
      best = candidate;
    }
  }
  return best!;
}

/// Soften [title] toward [fill] while keeping quantized contrast ≥ [minRatio].
Color softerContrastingColor({
  required Color fill,
  required Color title,
  double minRatio = 4.5,
}) {
  final qFill = quantizeTo8Bit(fill);
  var lo = 0.0;
  var hi = 1.0;
  var best = title;
  for (var i = 0; i < 20; i++) {
    final mid = (lo + hi) / 2;
    final candidate = Color.lerp(title, fill, mid)!;
    if (wcagContrastRatio(quantizeTo8Bit(candidate), qFill) >= minRatio) {
      best = candidate;
      lo = mid;
    } else {
      hi = mid;
    }
  }
  if (!meetsWcagAaQuantized(best, fill, minRatio: minRatio)) return title;
  return best;
}

/// Nudge a pastel [fill] toward [surface] until quantized [ink] reaches [minRatio].
Color ensureFillSupportsInk({
  required Color fill,
  required Color surface,
  required Color ink,
  double minRatio = 4.5,
}) {
  var result = fill;
  for (var i = 0; i < 32; i++) {
    if (meetsWcagAaQuantized(ink, result, minRatio: minRatio)) return result;
    result = Color.lerp(result, surface, 0.08)!;
  }
  return result;
}
