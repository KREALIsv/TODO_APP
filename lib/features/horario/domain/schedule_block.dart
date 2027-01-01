const Object _unset = Object();

/// Recurring weekly activity block (same days/hours every week).
class ScheduleBlock {
  const ScheduleBlock({
    required this.id,
    required this.title,
    required this.groupId,
    required this.daysOfWeek,
    required this.startMinute,
    required this.endMinute,
    required this.createdAt,
    required this.updatedAt,
    this.noteIds = const [],
  });

  final String id;
  final String title;
  final String groupId;

  /// ISO weekday numbers: Monday=1 … Sunday=7 ([DateTime.monday]…[DateTime.sunday]).
  final List<int> daysOfWeek;

  /// Minutes from local midnight [0, 24*60).
  final int startMinute;

  /// Minutes from local midnight; must be > [startMinute] (same-day only).
  final int endMinute;

  /// Linked note/task ids (order preserved).
  final List<String> noteIds;

  final DateTime createdAt;
  final DateTime updatedAt;

  Duration get duration => Duration(minutes: endMinute - startMinute);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'groupId': groupId,
      'daysOfWeek': daysOfWeek,
      'startMinute': startMinute,
      'endMinute': endMinute,
      'noteIds': noteIds,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory ScheduleBlock.fromMap(Map<dynamic, dynamic> map) {
    final rawDays = map['daysOfWeek'];
    final days = <int>[];
    if (rawDays is List) {
      for (final value in rawDays) {
        final day = value is int ? value : int.tryParse('$value');
        if (day != null && day >= DateTime.monday && day <= DateTime.sunday) {
          days.add(day);
        }
      }
    }
    days.sort();

    final rawNotes = map['noteIds'];
    final notes = <String>[];
    if (rawNotes is List) {
      for (final value in rawNotes) {
        final id = value?.toString().trim() ?? '';
        if (id.isNotEmpty && !notes.contains(id)) notes.add(id);
      }
    }

    return ScheduleBlock(
      id: map['id'] as String,
      title: (map['title'] as String?)?.trim() ?? '',
      groupId: (map['groupId'] as String?) ?? '',
      daysOfWeek: List<int>.unmodifiable(days),
      startMinute: (map['startMinute'] as num?)?.toInt() ?? 0,
      endMinute: (map['endMinute'] as num?)?.toInt() ?? 0,
      noteIds: List<String>.unmodifiable(notes),
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  ScheduleBlock copyWith({
    String? id,
    String? title,
    String? groupId,
    List<int>? daysOfWeek,
    int? startMinute,
    int? endMinute,
    Object? noteIds = _unset,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ScheduleBlock(
      id: id ?? this.id,
      title: title ?? this.title,
      groupId: groupId ?? this.groupId,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      startMinute: startMinute ?? this.startMinute,
      endMinute: endMinute ?? this.endMinute,
      noteIds: identical(noteIds, _unset)
          ? this.noteIds
          : List<String>.unmodifiable(noteIds as List<String>),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
