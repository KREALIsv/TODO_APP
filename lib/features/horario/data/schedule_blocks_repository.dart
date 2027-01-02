import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/storage/hive_repo_notifier.dart';
import '../domain/schedule_block.dart';
import '../domain/schedule_query.dart';

class ScheduleBlocksRepository {
  ScheduleBlocksRepository._();

  static final ScheduleBlocksRepository instance = ScheduleBlocksRepository._();

  static const String boxName = 'schedule_blocks';
  static const _uuid = Uuid();

  late Box<Map> _box;
  final _changes = HiveRepoNotifier();

  Future<void> init() async {
    _box = await Hive.openBox<Map>(boxName);
    _changes.bind(_box.listenable());
  }

  Future<void> reloadFromPeerTab() async {
    if (!Hive.isBoxOpen(boxName)) return;
    await _box.close();
    _box = await Hive.openBox<Map>(boxName);
    _changes.bind(_box.listenable());
    _changes.reloadComplete();
  }

  Listenable get changes => _changes;

  bool get isReady {
    try {
      return _box.isOpen;
    } on Error {
      return false;
    }
  }

  @visibleForTesting
  Future<void> initWithBox(Box<Map> box) async {
    _box = box;
    _changes.bind(_box.listenable());
  }

  List<ScheduleBlock> getAll() {
    final blocks = _box.values
        .map((raw) => ScheduleBlock.fromMap(Map<dynamic, dynamic>.from(raw)))
        .toList();
    blocks.sort((a, b) {
      final byStart = a.startMinute.compareTo(b.startMinute);
      if (byStart != 0) return byStart;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return blocks;
  }

  ScheduleBlock? getById(String id) {
    final raw = _box.get(id);
    if (raw == null) return null;
    return ScheduleBlock.fromMap(Map<dynamic, dynamic>.from(raw));
  }

  Future<ScheduleBlock> upsert(ScheduleBlock block) async {
    final days = [...block.daysOfWeek]..sort();
    final cleaned = block.copyWith(
      title: block.title.trim(),
      daysOfWeek: List<int>.unmodifiable(days),
    );
    await _box.put(cleaned.id, cleaned.toMap());
    return cleaned;
  }

  Future<ScheduleBlock> create({
    required String title,
    required String groupId,
    required List<int> daysOfWeek,
    required int startMinute,
    required int endMinute,
    List<String> noteIds = const [],
  }) async {
    final error = validateScheduleBlock(
      title: title,
      groupId: groupId,
      daysOfWeek: daysOfWeek,
      startMinute: startMinute,
      endMinute: endMinute,
    );
    if (error != null) {
      throw ArgumentError(error);
    }
    final now = DateTime.now();
    final block = ScheduleBlock(
      id: _uuid.v4(),
      title: title.trim(),
      groupId: groupId,
      daysOfWeek: daysOfWeek,
      startMinute: startMinute,
      endMinute: endMinute,
      noteIds: noteIds,
      createdAt: now,
      updatedAt: now,
    );
    return upsert(block);
  }

  Future<ScheduleBlock> update(ScheduleBlock block) {
    final error = validateScheduleBlock(
      title: block.title,
      groupId: block.groupId,
      daysOfWeek: block.daysOfWeek,
      startMinute: block.startMinute,
      endMinute: block.endMinute,
    );
    if (error != null) {
      throw ArgumentError(error);
    }
    return upsert(block.copyWith(updatedAt: DateTime.now()));
  }

  Future<void> delete(String id) => _box.delete(id);

  Future<ScheduleBlock> setNoteIds(String blockId, List<String> noteIds) async {
    final existing = getById(blockId);
    if (existing == null) {
      throw StateError('Bloque no encontrado');
    }
    final unique = <String>[];
    for (final id in noteIds) {
      final trimmed = id.trim();
      if (trimmed.isEmpty || unique.contains(trimmed)) continue;
      unique.add(trimmed);
    }
    return update(existing.copyWith(noteIds: unique));
  }

  /// Links [noteId] to [blockId] and removes it from any other block.
  Future<ScheduleBlock> linkNote({
    required String blockId,
    required String noteId,
  }) async {
    final trimmed = noteId.trim();
    if (trimmed.isEmpty) throw ArgumentError('noteId vacío');

    for (final block in getAll()) {
      if (block.id == blockId) continue;
      if (!block.noteIds.contains(trimmed)) continue;
      final next = block.noteIds.where((id) => id != trimmed).toList();
      await update(block.copyWith(noteIds: next));
    }

    final target = getById(blockId);
    if (target == null) throw StateError('Bloque no encontrado');
    if (target.noteIds.contains(trimmed)) return target;
    return update(
      target.copyWith(noteIds: [...target.noteIds, trimmed]),
    );
  }

  Future<void> unlinkNote(String noteId) async {
    final trimmed = noteId.trim();
    if (trimmed.isEmpty) return;
    for (final block in getAll()) {
      if (!block.noteIds.contains(trimmed)) continue;
      final next = block.noteIds.where((id) => id != trimmed).toList();
      await update(block.copyWith(noteIds: next));
    }
  }

  Future<void> saveFromSync(Map<String, dynamic> map) async {
    final block = ScheduleBlock.fromMap(map);
    await _box.put(block.id, block.toMap());
  }

  Future<void> deleteFromSync(String id) => _box.delete(id);

  List<Map<String, dynamic>> exportAllMaps() {
    return getAll().map((block) => block.toMap()).toList(growable: false);
  }

  Future<void> replaceAllFromMaps(List<Map<String, dynamic>> maps) async {
    await _box.clear();
    for (final map in maps) {
      final block = ScheduleBlock.fromMap(map);
      await _box.put(block.id, block.toMap());
    }
  }

  Future<void> resetAll() async {
    await _box.clear();
  }
}
