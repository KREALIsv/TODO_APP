import 'schedule_block.dart';

/// Minutes from local midnight for [dateTime].
int minutesOfDay(DateTime dateTime) => dateTime.hour * 60 + dateTime.minute;

/// Formats minutes-from-midnight as `9:00` / `9:30`.
String formatScheduleTime(int minuteOfDay) {
  final clamped = minuteOfDay.clamp(0, 24 * 60);
  final hour = clamped ~/ 60;
  final minute = clamped % 60;
  final hourLabel = hour.toString();
  final minuteLabel = minute.toString().padLeft(2, '0');
  return '$hourLabel:$minuteLabel';
}

/// Human range like `9:00–10:00`.
String formatScheduleRange(int startMinute, int endMinute) =>
    '${formatScheduleTime(startMinute)}–${formatScheduleTime(endMinute)}';

/// Short Spanish weekday labels (Mon-first).
const scheduleWeekdayLabelsShort = <int, String>{
  DateTime.monday: 'Lun',
  DateTime.tuesday: 'Mar',
  DateTime.wednesday: 'Mié',
  DateTime.thursday: 'Jue',
  DateTime.friday: 'Vie',
  DateTime.saturday: 'Sáb',
  DateTime.sunday: 'Dom',
};

const scheduleWeekdayLabelsTiny = <int, String>{
  DateTime.monday: 'L',
  DateTime.tuesday: 'M',
  DateTime.wednesday: 'X',
  DateTime.thursday: 'J',
  DateTime.friday: 'V',
  DateTime.saturday: 'S',
  DateTime.sunday: 'D',
};

/// Ordered Mon→Sun weekdays.
const scheduleWeekdaysOrdered = <int>[
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
  DateTime.saturday,
  DateTime.sunday,
];

/// Monday of the week that contains [day] (local calendar).
DateTime mondayOfWeek(DateTime day) {
  final date = DateTime(day.year, day.month, day.day);
  return date.subtract(Duration(days: date.weekday - DateTime.monday));
}

/// Seven local dates Mon→Sun for the week of [day].
List<DateTime> weekDatesContaining(DateTime day) {
  final monday = mondayOfWeek(day);
  return List<DateTime>.generate(
    7,
    (index) => monday.add(Duration(days: index)),
    growable: false,
  );
}

bool scheduleTimesOverlap({
  required int startA,
  required int endA,
  required int startB,
  required int endB,
}) {
  return startA < endB && startB < endA;
}

/// True when [a] and [b] share a weekday and overlapping time ranges.
bool scheduleBlocksOverlap(ScheduleBlock a, ScheduleBlock b) {
  if (a.id == b.id) return false;
  final sharedDays = a.daysOfWeek.toSet().intersection(b.daysOfWeek.toSet());
  if (sharedDays.isEmpty) return false;
  return scheduleTimesOverlap(
    startA: a.startMinute,
    endA: a.endMinute,
    startB: b.startMinute,
    endB: b.endMinute,
  );
}

/// Other blocks that overlap [candidate] (optionally ignoring [ignoreId]).
List<ScheduleBlock> findOverlappingBlocks({
  required ScheduleBlock candidate,
  required Iterable<ScheduleBlock> existing,
  String? ignoreId,
}) {
  return existing
      .where((block) {
        if (ignoreId != null && block.id == ignoreId) return false;
        return scheduleBlocksOverlap(candidate, block);
      })
      .toList(growable: false);
}

/// Blocks that occur on [weekday] (1=Mon…7=Sun), sorted by start.
List<ScheduleBlock> blocksForWeekday(
  Iterable<ScheduleBlock> blocks,
  int weekday,
) {
  final result = blocks
      .where((block) => block.daysOfWeek.contains(weekday))
      .toList();
  result.sort((a, b) {
    final byStart = a.startMinute.compareTo(b.startMinute);
    if (byStart != 0) return byStart;
    return a.title.toLowerCase().compareTo(b.title.toLowerCase());
  });
  return result;
}

/// Block in progress at [now], if any (local time).
ScheduleBlock? currentBlockAt(
  Iterable<ScheduleBlock> blocks,
  DateTime now,
) {
  final minute = minutesOfDay(now);
  for (final block in blocksForWeekday(blocks, now.weekday)) {
    if (minute >= block.startMinute && minute < block.endMinute) {
      return block;
    }
  }
  return null;
}

/// Remaining duration inside [block] at [now], or null if not current.
Duration? remainingInBlock(ScheduleBlock block, DateTime now) {
  if (!block.daysOfWeek.contains(now.weekday)) return null;
  final minute = minutesOfDay(now);
  if (minute < block.startMinute || minute >= block.endMinute) return null;
  return Duration(minutes: block.endMinute - minute);
}

String formatRemaining(Duration remaining) {
  final totalMinutes = remaining.inMinutes;
  if (totalMinutes <= 0) return '0m';
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours == 0) return '${minutes}m';
  if (minutes == 0) return '${hours}h';
  return '${hours}h ${minutes}m';
}

/// Block that links [noteId], if any.
ScheduleBlock? blockForNoteId(
  Iterable<ScheduleBlock> blocks,
  String noteId,
) {
  for (final block in blocks) {
    if (block.noteIds.contains(noteId)) return block;
  }
  return null;
}

/// Validate block fields; returns Spanish error or null if ok.
String? validateScheduleBlock({
  required String title,
  required String groupId,
  required List<int> daysOfWeek,
  required int startMinute,
  required int endMinute,
}) {
  if (title.trim().isEmpty) return 'Escribí un título';
  if (groupId.trim().isEmpty) return 'Elegí un grupo';
  if (daysOfWeek.isEmpty) return 'Elegí al menos un día';
  for (final day in daysOfWeek) {
    if (day < DateTime.monday || day > DateTime.sunday) {
      return 'Día inválido';
    }
  }
  if (startMinute < 0 || startMinute >= 24 * 60) return 'Hora de inicio inválida';
  if (endMinute <= startMinute) return 'La hora de fin debe ser después del inicio';
  if (endMinute > 24 * 60) return 'Hora de fin inválida';
  return null;
}
