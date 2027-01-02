/// Named color group for schedule blocks (e.g. Cursos, Trabajo).
class ScheduleGroup {
  const ScheduleGroup({
    required this.id,
    required this.name,
    required this.colorId,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;

  /// Stable swatch id from [TagColors.swatches].
  final String colorId;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'colorId': colorId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory ScheduleGroup.fromMap(Map<dynamic, dynamic> map) {
    return ScheduleGroup(
      id: map['id'] as String,
      name: (map['name'] as String?)?.trim() ?? '',
      colorId: (map['colorId'] as String?) ?? 'brand_green',
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  ScheduleGroup copyWith({
    String? id,
    String? name,
    String? colorId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ScheduleGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      colorId: colorId ?? this.colorId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Default groups seeded when the catalog is empty.
List<ScheduleGroup> defaultScheduleGroups({required DateTime now}) {
  return [
    ScheduleGroup(
      id: 'default-cursos',
      name: 'Cursos',
      colorId: 'sky',
      createdAt: now,
      updatedAt: now,
    ),
    ScheduleGroup(
      id: 'default-trabajo',
      name: 'Trabajo',
      colorId: 'amber',
      createdAt: now,
      updatedAt: now,
    ),
    ScheduleGroup(
      id: 'default-actividades',
      name: 'Actividades',
      colorId: 'frog_mint',
      createdAt: now,
      updatedAt: now,
    ),
  ];
}
