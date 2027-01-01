import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:todos_app/features/horario/data/schedule_blocks_repository.dart';
import 'package:todos_app/features/horario/data/schedule_groups_repository.dart';
import 'package:todos_app/features/horario/domain/schedule_query.dart';

void main() {
  late Directory tempDir;
  late ScheduleGroupsRepository groups;
  late ScheduleBlocksRepository blocks;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('schedule_repos_test_');
    Hive.init(tempDir.path);
    final stamp = DateTime.now().microsecondsSinceEpoch.toString();
    final groupsBox = await Hive.openBox<Map>('schedule_groups_test_$stamp');
    final blocksBox = await Hive.openBox<Map>('schedule_blocks_test_$stamp');
    groups = ScheduleGroupsRepository.instance;
    blocks = ScheduleBlocksRepository.instance;
    await groups.initWithBox(groupsBox);
    await blocks.initWithBox(blocksBox);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('seeds default groups when empty', () {
    expect(groups.getAll().map((g) => g.name), containsAll(['Cursos', 'Trabajo', 'Actividades']));
  });

  test('create L-M-V block and query weekdays', () async {
    final group = groups.getAll().first;
    final block = await blocks.create(
      title: 'Mate',
      groupId: group.id,
      daysOfWeek: const [
        DateTime.monday,
        DateTime.wednesday,
        DateTime.friday,
      ],
      startMinute: 9 * 60,
      endMinute: 10 * 60,
    );
    expect(block.daysOfWeek, [1, 3, 5]);
    expect(blocksForWeekday(blocks.getAll(), DateTime.monday).single.title, 'Mate');
    expect(blocksForWeekday(blocks.getAll(), DateTime.tuesday), isEmpty);
  });

  test('linkNote moves exclusive ownership between blocks', () async {
    final group = groups.getAll().first;
    final a = await blocks.create(
      title: 'A',
      groupId: group.id,
      daysOfWeek: const [DateTime.monday],
      startMinute: 8 * 60,
      endMinute: 9 * 60,
    );
    final b = await blocks.create(
      title: 'B',
      groupId: group.id,
      daysOfWeek: const [DateTime.tuesday],
      startMinute: 8 * 60,
      endMinute: 9 * 60,
    );

    await blocks.linkNote(blockId: a.id, noteId: 'task-1');
    expect(blocks.getById(a.id)!.noteIds, ['task-1']);
    expect(blockForNoteId(blocks.getAll(), 'task-1')?.id, a.id);

    await blocks.linkNote(blockId: b.id, noteId: 'task-1');
    expect(blocks.getById(a.id)!.noteIds, isEmpty);
    expect(blocks.getById(b.id)!.noteIds, ['task-1']);
  });

  test('saveFromSync / deleteFromSync roundtrip', () async {
    final now = DateTime(2026, 1, 1);
    await blocks.saveFromSync({
      'id': 'sync-1',
      'title': 'Remoto',
      'groupId': 'g',
      'daysOfWeek': [1],
      'startMinute': 60,
      'endMinute': 120,
      'noteIds': ['n'],
      'createdAt': now.toIso8601String(),
      'updatedAt': now.toIso8601String(),
    });
    expect(blocks.getById('sync-1')?.title, 'Remoto');
    await blocks.deleteFromSync('sync-1');
    expect(blocks.getById('sync-1'), isNull);
  });
}
