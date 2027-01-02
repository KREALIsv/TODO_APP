import 'package:flutter/material.dart';

import '../../../../core/theme/app_surface.dart';
import '../../domain/schedule_block.dart';
import '../../domain/schedule_group.dart';
import '../../domain/schedule_overlap_layout.dart';
import '../../domain/schedule_query.dart';
import 'schedule_block_chip.dart';
import 'schedule_now_line.dart';

class ScheduleDayColumn extends StatelessWidget {
  const ScheduleDayColumn({
    super.key,
    required this.date,
    required this.blocks,
    required this.groupsById,
    required this.startMinute,
    required this.endMinute,
    required this.pixelsPerMinute,
    required this.now,
    required this.onBlockTap,
    this.showHeader = true,
    this.highlightToday = true,
    this.timeGutterWidth = 0,
  });

  final DateTime date;
  final List<ScheduleBlock> blocks;
  final Map<String, ScheduleGroup> groupsById;
  final int startMinute;
  final int endMinute;
  final double pixelsPerMinute;
  final DateTime now;
  final ValueChanged<ScheduleBlock> onBlockTap;
  final bool showHeader;
  final bool highlightToday;
  final double timeGutterWidth;

  bool get _isToday {
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    final span = (endMinute - startMinute).clamp(60, 24 * 60);
    final height = span * pixelsPerMinute;
    final dayBlocks = blocksForWeekday(blocks, date.weekday);
    final lanes = layoutScheduleBlockLanes(dayBlocks);
    final current = _isToday ? currentBlockAt(dayBlocks, now) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader)
          SizedBox(
            height: 52,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    scheduleWeekdayLabelsShort[date.weekday] ?? '',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: highlightToday && _isToday
                              ? Theme.of(context).colorScheme.primary
                              : AppSurface.secondary(context),
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    '${date.day}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: highlightToday && _isToday
                              ? Theme.of(context).colorScheme.primary
                              : AppSurface.title(context),
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    height: 3,
                    width: 28,
                    decoration: BoxDecoration(
                      color: highlightToday && _isToday
                          ? Theme.of(context).colorScheme.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ],
              ),
            ),
          ),
        SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              const gutter = 3.0;
              const gap = 2.0;
              final usable = constraints.maxWidth - gutter * 2;
              final blockWidgets = <Widget>[
                for (final lane in lanes)
                  Positioned(
                    top: (lane.block.startMinute - startMinute) *
                            pixelsPerMinute +
                        2,
                    left: gutter +
                        lane.column *
                            (((usable - gap * (lane.columnCount - 1)) /
                                    lane.columnCount) +
                                gap),
                    width: (usable - gap * (lane.columnCount - 1)) /
                        lane.columnCount,
                    child: ScheduleBlockChip(
                      block: lane.block,
                      group: groupsById[lane.block.groupId],
                      height: ((lane.block.endMinute - lane.block.startMinute) *
                                  pixelsPerMinute)
                              .clamp(28.0, height) -
                          4,
                      isCurrent: current?.id == lane.block.id,
                      compact: true,
                      onTap: () => onBlockTap(lane.block),
                    ),
                  ),
              ];

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var minute = startMinute;
                      minute <= endMinute;
                      minute += 60)
                    Positioned(
                      top: (minute - startMinute) * pixelsPerMinute,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 1,
                        color:
                            AppSurface.divider(context).withValues(alpha: 0.7),
                      ),
                    ),
                  ...blockWidgets,
                  if (_isToday &&
                      minutesOfDay(now) >= startMinute &&
                      minutesOfDay(now) <= endMinute)
                    ScheduleNowLine(
                      top: (minutesOfDay(now) - startMinute) *
                              pixelsPerMinute -
                          4,
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class ScheduleTimeGutter extends StatelessWidget {
  const ScheduleTimeGutter({
    super.key,
    required this.startMinute,
    required this.endMinute,
    required this.pixelsPerMinute,
    this.topPadding = 0,
    this.nowTop,
    this.remainingLabel,
  });

  final int startMinute;
  final int endMinute;
  final double pixelsPerMinute;
  final double topPadding;

  /// Absolute top of the now line within this gutter (includes [topPadding]).
  final double? nowTop;

  /// Minutes remaining pill — kept in the hour gutter so it never covers cards.
  final String? remainingLabel;

  @override
  Widget build(BuildContext context) {
    final labels = <Widget>[];
    for (var minute = startMinute; minute <= endMinute; minute += 60) {
      final rawTop = topPadding + (minute - startMinute) * pixelsPerMinute - 8;
      final top = rawTop < 0 ? 0.0 : rawTop;
      labels.add(
        Positioned(
          top: top,
          left: 0,
          right: 4,
          child: Text(
            formatScheduleTime(minute),
            textAlign: TextAlign.right,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppSurface.secondary(context),
                ),
          ),
        ),
      );
    }
    if (nowTop != null &&
        remainingLabel != null &&
        remainingLabel!.isNotEmpty) {
      labels.add(
        Positioned(
          top: nowTop! - 2,
          left: 0,
          right: 2,
          child: Align(
            alignment: Alignment.centerRight,
            child: ScheduleNowRemainingBadge(label: remainingLabel!),
          ),
        ),
      );
    }
    final span = (endMinute - startMinute).clamp(60, 24 * 60);
    return SizedBox(
      width: 44,
      height: topPadding + span * pixelsPerMinute + 12,
      child: Stack(clipBehavior: Clip.none, children: labels),
    );
  }
}
