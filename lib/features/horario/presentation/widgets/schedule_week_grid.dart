import 'package:flutter/material.dart';

import '../../domain/schedule_block.dart';
import '../../domain/schedule_group.dart';
import '../../domain/schedule_query.dart';
import 'schedule_day_column.dart';

class ScheduleWeekGrid extends StatelessWidget {
  const ScheduleWeekGrid({
    super.key,
    required this.weekDates,
    required this.blocks,
    required this.groupsById,
    required this.startMinute,
    required this.endMinute,
    required this.now,
    required this.onBlockTap,
    this.pixelsPerMinute = 1.1,
    this.minColumnWidth = 96,
  });

  final List<DateTime> weekDates;
  final List<ScheduleBlock> blocks;
  final Map<String, ScheduleGroup> groupsById;
  final int startMinute;
  final int endMinute;
  final DateTime now;
  final ValueChanged<ScheduleBlock> onBlockTap;
  final double pixelsPerMinute;
  final double minColumnWidth;

  static const _gutterWidth = 44.0;
  static const _padLeft = 4.0;
  static const _padRight = 8.0;
  static const _headerHeight = 52.0;

  bool _isToday(DateTime date) =>
      date.year == now.year && date.month == now.month && date.day == now.day;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth =
            (constraints.maxWidth - _padLeft - _padRight).clamp(0.0, double.infinity);
        final columnsWidth =
            (contentWidth - _gutterWidth).clamp(0.0, contentWidth);
        final ideal = columnsWidth / 7;
        final needsScroll = ideal < minColumnWidth;
        final colWidth = needsScroll ? minColumnWidth : ideal;
        final gridWidth = colWidth * 7;

        final todayVisible = weekDates.any(_isToday);
        final todayBlocks =
            todayVisible ? blocksForWeekday(blocks, now.weekday) : const <ScheduleBlock>[];
        final current =
            todayVisible ? currentBlockAt(todayBlocks, now) : null;
        final remaining =
            current == null ? null : remainingInBlock(current, now);
        final nowMinute = minutesOfDay(now);
        final showNowBadge = todayVisible &&
            current != null &&
            remaining != null &&
            nowMinute >= startMinute &&
            nowMinute <= endMinute;

        final grid = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final date in weekDates)
              SizedBox(
                width: colWidth,
                child: ScheduleDayColumn(
                  date: date,
                  blocks: blocks,
                  groupsById: groupsById,
                  startMinute: startMinute,
                  endMinute: endMinute,
                  pixelsPerMinute: pixelsPerMinute,
                  now: now,
                  onBlockTap: onBlockTap,
                ),
              ),
          ],
        );

        return SingleChildScrollView(
          scrollDirection: Axis.vertical,
          padding: const EdgeInsets.fromLTRB(_padLeft, 8, _padRight, 24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScheduleTimeGutter(
                startMinute: startMinute,
                endMinute: endMinute,
                pixelsPerMinute: pixelsPerMinute,
                topPadding: _headerHeight,
                nowTop: showNowBadge
                    ? _headerHeight +
                        (nowMinute - startMinute) * pixelsPerMinute -
                        4
                    : null,
                remainingLabel:
                    showNowBadge ? formatRemaining(remaining!) : null,
              ),
              SizedBox(
                width: needsScroll ? columnsWidth : gridWidth,
                child: needsScroll
                    ? SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(width: gridWidth, child: grid),
                      )
                    : grid,
              ),
            ],
          ),
        );
      },
    );
  }
}
