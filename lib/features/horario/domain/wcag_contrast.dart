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

/// Among [candidates], pick the color with the highest contrast vs [background].
Color bestContrastingColor(Color background, Iterable<Color> candidates) {
  Color? best;
  var bestRatio = -1.0;
  for (final candidate in candidates) {
    final ratio = wcagContrastRatio(candidate, background);
    if (ratio > bestRatio) {
      bestRatio = ratio;
      best = candidate;
    }
  }
  return best!;
}

/// Soften [title] toward [fill] while keeping contrast ≥ [minRatio].
Color softerContrastingColor({
  required Color fill,
  required Color title,
  double minRatio = 4.5,
}) {
  // Tiny epsilon avoids float edge cases around exactly 4.5:1.
  final floor = minRatio - 1e-6;
  var lo = 0.0;
  var hi = 1.0;
  var best = title;
  for (var i = 0; i < 18; i++) {
    final mid = (lo + hi) / 2;
    final candidate = Color.lerp(title, fill, mid)!;
    if (wcagContrastRatio(candidate, fill) >= floor) {
      best = candidate;
      lo = mid;
    } else {
      hi = mid;
    }
  }
  if (wcagContrastRatio(best, fill) < minRatio) return title;
  return best;
}

/// Nudge a pastel [fill] toward [surface] until [ink] reaches [minRatio].
Color ensureFillSupportsInk({
  required Color fill,
  required Color surface,
  required Color ink,
  double minRatio = 4.5,
}) {
  var result = fill;
  for (var i = 0; i < 24; i++) {
    if (wcagContrastRatio(ink, result) >= minRatio) return result;
    result = Color.lerp(result, surface, 0.08)!;
  }
  return result;
}
