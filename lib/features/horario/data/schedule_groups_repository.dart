import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/storage/hive_repo_notifier.dart';
import '../domain/schedule_group.dart';

class ScheduleGroupsRepository {
  ScheduleGroupsRepository._();

  static final ScheduleGroupsRepository instance = ScheduleGroupsRepository._();

  static const String boxName = 'schedule_groups';
  static const _uuid = Uuid();

  late Box<Map> _box;
  final _changes = HiveRepoNotifier();
  var _seeded = false;

  Future<void> init() async {
    _box = await Hive.openBox<Map>(boxName);
    _changes.bind(_box.listenable());
    await ensureDefaultGroups();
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
  Future<void> initWithBox(Box<Map> box, {bool seedDefaults = true}) async {
    _box = box;
    _seeded = false;
    _changes.bind(_box.listenable());
    if (seedDefaults) await ensureDefaultGroups();
  }

  Future<void> ensureDefaultGroups() async {
    if (_seeded || _box.isNotEmpty) {
      _seeded = true;
      return;
    }
    final now = DateTime.now();
    for (final group in defaultScheduleGroups(now: now)) {
      await _box.put(group.id, group.toMap());
    }
    _seeded = true;
  }

  List<ScheduleGroup> getAll() {
    final groups = _box.values
        .map((raw) => ScheduleGroup.fromMap(Map<dynamic, dynamic>.from(raw)))
        .toList();
    groups.sort((a, b) {
      final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      if (byName != 0) return byName;
      return a.id.compareTo(b.id);
    });
    return groups;
  }

  ScheduleGroup? getById(String id) {
    final raw = _box.get(id);
    if (raw == null) return null;
    return ScheduleGroup.fromMap(Map<dynamic, dynamic>.from(raw));
  }

  Future<ScheduleGroup> upsert(ScheduleGroup group) async {
    final cleaned = group.copyWith(name: group.name.trim());
    await _box.put(cleaned.id, cleaned.toMap());
    return cleaned;
  }

  Future<ScheduleGroup> create({
    required String name,
    required String colorId,
  }) async {
    final now = DateTime.now();
    final group = ScheduleGroup(
      id: _uuid.v4(),
      name: name.trim(),
      colorId: colorId,
      createdAt: now,
      updatedAt: now,
    );
    return upsert(group);
  }

  Future<ScheduleGroup> update(ScheduleGroup group) {
    return upsert(group.copyWith(updatedAt: DateTime.now()));
  }

  Future<void> delete(String id) => _box.delete(id);

  Future<void> saveFromSync(Map<String, dynamic> map) async {
    final group = ScheduleGroup.fromMap(map);
    await _box.put(group.id, group.toMap());
  }

  Future<void> deleteFromSync(String id) => _box.delete(id);

  List<Map<String, dynamic>> exportAllMaps() {
    return getAll().map((group) => group.toMap()).toList(growable: false);
  }

  Future<void> replaceAllFromMaps(List<Map<String, dynamic>> maps) async {
    await _box.clear();
    _seeded = true;
    for (final map in maps) {
      final group = ScheduleGroup.fromMap(map);
      await _box.put(group.id, group.toMap());
    }
    if (_box.isEmpty) {
      _seeded = false;
      await ensureDefaultGroups();
    }
  }

  Future<void> resetAll() async {
    await _box.clear();
    _seeded = false;
    await ensureDefaultGroups();
  }
}
