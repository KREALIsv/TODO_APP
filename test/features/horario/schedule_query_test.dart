import 'package:flutter_test/flutter_test.dart';
import 'package:todos_app/features/horario/domain/schedule_block.dart';
import 'package:todos_app/features/horario/domain/schedule_query.dart';

void main() {
  ScheduleBlock block({
    String id = 'b1',
    String title = 'Clase',
    List<int> days = const [DateTime.monday, DateTime.wednesday, DateTime.friday],
    int start = 9 * 60,
    int end = 10 * 60,
    List<String> noteIds = const [],
  }) {
    final now = DateTime(2026, 1, 1);
    return ScheduleBlock(
      id: id,
      title: title,
      groupId: 'g1',
      daysOfWeek: days,
      startMinute: start,
      endMinute: end,
      noteIds: noteIds,
      createdAt: now,
      updatedAt: now,
    );
  }

  group('weekly repetition', () {
    test('L-M-V block appears on those weekdays only', () {
      final item = block();
      expect(blocksForWeekday([item], DateTime.monday).map((e) => e.id), ['b1']);
      expect(blocksForWeekday([item], DateTime.tuesday), isEmpty);
      expect(blocksForWeekday([item], DateTime.wednesday).map((e) => e.id), [
        'b1',
      ]);
      expect(blocksForWeekday([item], DateTime.friday).map((e) => e.id), ['b1']);
      expect(blocksForWeekday([item], DateTime.sunday), isEmpty);
    });

    test('weekDatesContaining returns Mon-Sun of the same week', () {
      // Wednesday 2026-01-07
      final week = weekDatesContaining(DateTime(2026, 1, 7, 15));
      expect(week.length, 7);
      expect(week.first, DateTime(2026, 1, 5)); // Monday
      expect(week.last, DateTime(2026, 1, 11)); // Sunday
      expect(week.map((d) => d.weekday).toList(), scheduleWeekdaysOrdered);
    });
  });

  group('current block', () {
    test('finds in-progress block by local weekday and minute', () {
      final items = [
        block(id: 'early', start: 8 * 60, end: 9 * 60),
        block(id: 'current', start: 9 * 60, end: 10 * 60),
        block(id: 'later', start: 11 * 60, end: 12 * 60),
      ];
      // Monday 9:30
      final now = DateTime(2026, 1, 5, 9, 30);
      expect(currentBlockAt(items, now)?.id, 'current');
      expect(remainingInBlock(items[1], now), const Duration(minutes: 30));
      expect(formatRemaining(const Duration(minutes: 30)), '30m');
      expect(formatRemaining(const Duration(hours: 1, minutes: 21)), '1h 21m');
    });

    test('returns null outside block window or wrong weekday', () {
      final item = block();
      expect(currentBlockAt([item], DateTime(2026, 1, 5, 10, 0)), isNull);
      expect(currentBlockAt([item], DateTime(2026, 1, 6, 9, 30)), isNull); // Tue
    });
  });

  group('overlaps', () {
    test('detects same-day overlapping ranges', () {
      final a = block(id: 'a', start: 9 * 60, end: 10 * 60);
      final b = block(id: 'b', start: 9 * 60 + 30, end: 10 * 60 + 30);
      expect(scheduleBlocksOverlap(a, b), isTrue);
      expect(findOverlappingBlocks(candidate: a, existing: [a, b]).map((e) => e.id), [
        'b',
      ]);
    });

    test('ignores different days or adjacent ranges', () {
      final a = block(id: 'a', days: const [DateTime.monday], start: 9 * 60, end: 10 * 60);
      final b = block(
        id: 'b',
        days: const [DateTime.tuesday],
        start: 9 * 60,
        end: 10 * 60,
      );
      final c = block(id: 'c', days: const [DateTime.monday], start: 10 * 60, end: 11 * 60);
      expect(scheduleBlocksOverlap(a, b), isFalse);
      expect(scheduleBlocksOverlap(a, c), isFalse);
    });
  });

  group('note link', () {
    test('blockForNoteId finds owning block', () {
      final items = [
        block(id: 'a', noteIds: const ['n1']),
        block(id: 'b', noteIds: const ['n2', 'n3']),
      ];
      expect(blockForNoteId(items, 'n2')?.id, 'b');
      expect(blockForNoteId(items, 'missing'), isNull);
    });
  });

  group('model roundtrip', () {
    test('ScheduleBlock toMap/fromMap preserves fields', () {
      final original = block(noteIds: const ['n1', 'n2']);
      final restored = ScheduleBlock.fromMap(original.toMap());
      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.groupId, original.groupId);
      expect(restored.daysOfWeek, original.daysOfWeek);
      expect(restored.startMinute, original.startMinute);
      expect(restored.endMinute, original.endMinute);
      expect(restored.noteIds, original.noteIds);
    });

    test('validateScheduleBlock catches empty title and inverted times', () {
      expect(
        validateScheduleBlock(
          title: '',
          groupId: 'g',
          daysOfWeek: const [1],
          startMinute: 60,
          endMinute: 120,
        ),
        isNotNull,
      );
      expect(
        validateScheduleBlock(
          title: 'Ok',
          groupId: 'g',
          daysOfWeek: const [1],
          startMinute: 120,
          endMinute: 60,
        ),
        isNotNull,
      );
      expect(
        validateScheduleBlock(
          title: 'Ok',
          groupId: 'g',
          daysOfWeek: const [DateTime.monday, DateTime.friday],
          startMinute: 9 * 60,
          endMinute: 10 * 60,
        ),
        isNull,
      );
    });
  });
}
