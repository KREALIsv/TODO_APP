import 'package:flutter/material.dart';

import '../../../notes/domain/tag_colors.dart';
import '../../domain/schedule_block.dart';
import '../../domain/schedule_group.dart';
import '../../domain/schedule_query.dart';
import '../../domain/wcag_contrast.dart';

/// Visual tokens for a schedule block card (Coursicle-like pastel fill).
@immutable
class ScheduleBlockCardColors {
  const ScheduleBlockCardColors({
    required this.fill,
    required this.title,
    required this.time,
  });

  final Color fill;
  final Color title;
  final Color time;

  /// Piso WCAG con margen para cuantización 8-bit (QA W-010).
  static const double minContrast = 4.6;

  /// Pastel fill from the group swatch + [ColorScheme], with WCAG AA text.
  static ScheduleBlockCardColors resolve(
    BuildContext context, {
    required String? colorId,
    String? fallbackTag,
    bool isCurrent = false,
  }) {
    return resolveForScheme(
      Theme.of(context).colorScheme,
      colorId: colorId,
      fallbackTag: fallbackTag,
      isCurrent: isCurrent,
    );
  }

  /// Scheme-only resolver (tests without a full [BuildContext] tree).
  static ScheduleBlockCardColors resolveForScheme(
    ColorScheme scheme, {
    required String? colorId,
    String? fallbackTag,
    bool isCurrent = false,
  }) {
    final brightness = scheme.brightness;
    final swatch = colorId == null ? null : TagColors.byId(colorId);
    final Color accent = swatch?.color ??
        (fallbackTag != null
            ? TagColors.byId(TagColors.defaultIdForTag(fallbackTag))!.color
            : TagColors.swatches.first.color);

    final surface = scheme.surfaceContainerHighest;
    final mix = brightness == Brightness.dark
        ? (isCurrent ? 0.52 : 0.40)
        : (isCurrent ? 0.48 : 0.38);
    var fill = Color.lerp(surface, accent, mix)!;

    // Always include pure black/white so mid-luminance pastels cannot strand
    // the picker on a low-contrast scheme ink (e.g. onSurfaceVariant).
    final inkCandidates = <Color>{
      scheme.onSurface,
      scheme.surface,
      scheme.onSurfaceVariant,
      scheme.inverseSurface,
      scheme.onInverseSurface,
      const Color(0xFF000000),
      const Color(0xFFFFFFFF),
    };

    var title = bestContrastingColor(fill, inkCandidates);
    fill = ensureFillSupportsInk(
      fill: fill,
      surface: surface,
      ink: title,
      minRatio: minContrast,
    );
    // Re-pick after any fill nudge (pastel kept, slightly closer to surface).
    title = bestContrastingColor(fill, inkCandidates);
    if (!meetsWcagAaQuantized(title, fill, minRatio: minContrast)) {
      fill = ensureFillSupportsInk(
        fill: fill,
        surface: scheme.surface,
        ink: title,
        minRatio: minContrast,
      );
      title = bestContrastingColor(fill, inkCandidates);
    }
    // Last resort: force absolute ink + pull fill to the page surface until AA.
    if (!meetsWcagAaQuantized(title, fill, minRatio: minContrast)) {
      title = bestContrastingColor(fill, const [
        Color(0xFF000000),
        Color(0xFFFFFFFF),
      ]);
      fill = ensureFillSupportsInk(
        fill: fill,
        surface: scheme.surface,
        ink: title,
        minRatio: minContrast,
      );
    }

    var time = softerContrastingColor(
      fill: fill,
      title: title,
      minRatio: minContrast,
    );
    if (!meetsWcagAaQuantized(time, fill, minRatio: minContrast)) {
      time = title;
    }

    // Entregar colores ya cuantizados: es lo que se pinta en pantalla.
    fill = quantizeTo8Bit(fill);
    title = quantizeTo8Bit(title);
    time = quantizeTo8Bit(time);
    if (!meetsWcagAa(time, fill, minRatio: minContrast)) {
      time = title;
    }

    assert(() {
      assert(meetsWcagAa(title, fill, minRatio: minContrast));
      assert(meetsWcagAa(time, fill, minRatio: minContrast));
      return true;
    }());

    return ScheduleBlockCardColors(fill: fill, title: title, time: time);
  }
}

class ScheduleBlockChip extends StatelessWidget {
  const ScheduleBlockChip({
    super.key,
    required this.block,
    required this.group,
    required this.height,
    this.isCurrent = false,
    this.compact = false,
    this.onTap,
  });

  final ScheduleBlock block;
  final ScheduleGroup? group;
  final double height;
  final bool isCurrent;
  final bool compact;
  final VoidCallback? onTap;

  static const double cornerRadius = 8;

  @override
  Widget build(BuildContext context) {
    final colors = ScheduleBlockCardColors.resolve(
      context,
      colorId: group?.colorId,
      fallbackTag: group?.name ?? block.title,
      isCurrent: isCurrent,
    );
    final textTheme = Theme.of(context).textTheme;
    final titleStyle = (compact
            ? textTheme.labelLarge
            : textTheme.titleSmall)
        ?.copyWith(
          color: colors.title,
          fontWeight: FontWeight.w700,
          height: 1.15,
        );
    final timeStyle = textTheme.labelSmall?.copyWith(
      color: colors.time,
      fontWeight: FontWeight.w500,
      height: 1.2,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(cornerRadius),
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            color: colors.fill,
            borderRadius: BorderRadius.circular(cornerRadius),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 7 : 9,
              compact ? 5 : 7,
              compact ? 6 : 8,
              compact ? 4 : 6,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  block.title.isEmpty ? 'Sin título' : block.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle,
                ),
                if (height >= 34) ...[
                  const SizedBox(height: 2),
                  Text(
                    formatScheduleRange(block.startMinute, block.endMinute),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: timeStyle,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
