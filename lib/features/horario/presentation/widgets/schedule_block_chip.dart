import 'package:flutter/material.dart';

import '../../../../core/theme/app_surface.dart';
import '../../../notes/domain/tag_colors.dart';
import '../../domain/schedule_block.dart';
import '../../domain/schedule_group.dart';
import '../../domain/schedule_query.dart';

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

  @override
  Widget build(BuildContext context) {
    final pair = TagColors.pairForId(
      group?.colorId,
      fallbackTag: group?.name ?? block.title,
      opacity: isCurrent ? 0.55 : 0.35,
    );
    final border = TagColors.pairForId(
      group?.colorId,
      fallbackTag: group?.name ?? block.title,
      opacity: 1,
    ).background;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            color: pair.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isCurrent ? border : border.withValues(alpha: 0.35),
              width: isCurrent ? 2 : 1,
            ),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 6 : 8,
              vertical: compact ? 4 : 6,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  block.title.isEmpty ? 'Sin título' : block.title,
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: pair.foreground,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                ),
                if (height >= 34) ...[
                  const SizedBox(height: 2),
                  Text(
                    formatScheduleRange(block.startMinute, block.endMinute),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: pair.foreground.withValues(alpha: 0.85),
                        ),
                  ),
                ],
                if (!compact && group != null && height >= 54) ...[
                  const Spacer(),
                  Text(
                    group!.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppSurface.secondary(context),
                        ),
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
