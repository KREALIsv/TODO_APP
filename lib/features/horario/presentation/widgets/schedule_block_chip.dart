import 'package:flutter/material.dart';

import '../../../notes/domain/tag_colors.dart';
import '../../domain/schedule_block.dart';
import '../../domain/schedule_group.dart';
import '../../domain/schedule_query.dart';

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

  /// Pastel fill from the group swatch + [ColorScheme], readable in light/dark.
  static ScheduleBlockCardColors resolve(
    BuildContext context, {
    required String? colorId,
    String? fallbackTag,
    bool isCurrent = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final swatch = colorId == null ? null : TagColors.byId(colorId);
    final Color accent = swatch?.color ??
        (fallbackTag != null
            ? TagColors.byId(TagColors.defaultIdForTag(fallbackTag))!.color
            : TagColors.swatches.first.color);

    // Blend accent into a scheme surface so each group reads as a distinct
    // pastel without hard-coded hex fills. Slightly stronger when current.
    final surface = scheme.surfaceContainerHighest;
    final mix = brightness == Brightness.dark
        ? (isCurrent ? 0.52 : 0.40)
        : (isCurrent ? 0.48 : 0.38);
    final fill = Color.lerp(surface, accent, mix)!;

    final title = _contrastingOn(fill, scheme);
    // Softer secondary line: pull title toward the fill.
    final time = Color.lerp(title, fill, 0.32)!;

    return ScheduleBlockCardColors(fill: fill, title: title, time: time);
  }

  static Color _contrastingOn(Color fill, ColorScheme scheme) {
    // Scheme-derived ink: dark text on light pastels, light text on dark ones.
    final inkOnLight = scheme.brightness == Brightness.light
        ? scheme.onSurface
        : scheme.surface;
    final inkOnDark = scheme.brightness == Brightness.light
        ? scheme.surface
        : scheme.onSurface;
    return fill.computeLuminance() > 0.55 ? inkOnLight : inkOnDark;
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
                  maxLines: compact ? 1 : 2,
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
