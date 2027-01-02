import 'package:flutter_test/flutter_test.dart';
import 'package:todos_app/features/horario/domain/schedule_block.dart';
import 'package:todos_app/features/horario/domain/schedule_overlap_layout.dart';

ScheduleBlock _block({
  required String id,
  required int start,
  required int end,
}) {
  final now = DateTime.now();
  return ScheduleBlock(
    id: id,
    title: id,
    groupId: 'g',
    daysOfWeek: const [DateTime.monday],
    startMinute: start,
    endMinute: end,
    noteIds: const [],
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  test('bloques traslapados se reparten en columnas lado a lado', () {
    final a = _block(id: 'a', start: 9 * 60, end: 11 * 60);
    final b = _block(id: 'b', start: 10 * 60, end: 12 * 60);
    final c = _block(id: 'c', start: 14 * 60, end: 15 * 60);

    final lanes = layoutScheduleBlockLanes([a, b, c]);
    expect(lanes, hasLength(3));

    final byId = {for (final lane in lanes) lane.block.id: lane};
    expect(byId['a']!.columnCount, 2);
    expect(byId['b']!.columnCount, 2);
    expect(byId['a']!.column, isNot(byId['b']!.column));
    expect(byId['c']!.columnCount, 1);
    expect(byId['c']!.column, 0);
  });
}
