import 'schedule_block.dart';
import 'schedule_query.dart';

/// Column placement for overlapping blocks on a single day.
class ScheduleBlockLane {
  const ScheduleBlockLane({
    required this.block,
    required this.column,
    required this.columnCount,
  });

  final ScheduleBlock block;
  final int column;
  final int columnCount;

  double get leftFraction => column / columnCount;
  double get widthFraction => 1 / columnCount;
}

/// Assigns side-by-side lanes so overlapping blocks share the column width.
List<ScheduleBlockLane> layoutScheduleBlockLanes(List<ScheduleBlock> dayBlocks) {
  if (dayBlocks.isEmpty) return const [];

  final sorted = List<ScheduleBlock>.from(dayBlocks)
    ..sort((a, b) {
      final byStart = a.startMinute.compareTo(b.startMinute);
      if (byStart != 0) return byStart;
      final byEnd = a.endMinute.compareTo(b.endMinute);
      if (byEnd != 0) return byEnd;
      return a.id.compareTo(b.id);
    });

  final columnById = <String, int>{};
  final columnEnds = <int>[];

  for (final block in sorted) {
    for (var i = 0; i < columnEnds.length; i++) {
      if (columnEnds[i] <= block.startMinute) {
        columnEnds[i] = -1;
      }
    }
    var column = columnEnds.indexWhere((end) => end < 0);
    if (column < 0) {
      column = columnEnds.length;
      columnEnds.add(block.endMinute);
    } else {
      columnEnds[column] = block.endMinute;
    }
    columnById[block.id] = column;
  }

  final byId = {for (final block in sorted) block.id: block};
  final clusterWidthById = <String, int>{};

  for (final block in sorted) {
    final cluster = <String>{block.id};
    var grew = true;
    while (grew) {
      grew = false;
      for (final other in sorted) {
        if (cluster.contains(other.id)) continue;
        final overlapsCluster = cluster.any((id) {
          final member = byId[id]!;
          return scheduleTimesOverlap(
            startA: member.startMinute,
            endA: member.endMinute,
            startB: other.startMinute,
            endB: other.endMinute,
          );
        });
        if (overlapsCluster) {
          cluster.add(other.id);
          grew = true;
        }
      }
    }
    var maxColumn = 0;
    for (final id in cluster) {
      final column = columnById[id]!;
      if (column > maxColumn) maxColumn = column;
    }
    final width = maxColumn + 1;
    for (final id in cluster) {
      final previous = clusterWidthById[id];
      if (previous == null || width > previous) {
        clusterWidthById[id] = width;
      }
    }
  }

  return [
    for (final block in sorted)
      ScheduleBlockLane(
        block: block,
        column: columnById[block.id]!,
        columnCount: clusterWidthById[block.id]!,
      ),
  ];
}

/// Convenience: lanes for one weekday from a mixed week list.
List<ScheduleBlockLane> layoutLanesForWeekday(
  Iterable<ScheduleBlock> blocks,
  int weekday,
) {
  return layoutScheduleBlockLanes(blocksForWeekday(blocks, weekday));
}
