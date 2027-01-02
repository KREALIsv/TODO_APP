import 'package:flutter/material.dart';

import '../../data/schedule_blocks_repository.dart';
import '../../domain/schedule_block.dart';
import '../../domain/schedule_group.dart';
import '../../domain/schedule_query.dart';
import 'horario_tap_target.dart';

Future<void> showScheduleBlockEditorSheet({
  required BuildContext context,
  required List<ScheduleGroup> groups,
  ScheduleBlock? existing,
  ScheduleBlocksRepository? blocksRepository,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: _ScheduleBlockEditorSheet(
          groups: groups,
          existing: existing,
          blocksRepository:
              blocksRepository ?? ScheduleBlocksRepository.instance,
        ),
      );
    },
  );
}

class _ScheduleBlockEditorSheet extends StatefulWidget {
  const _ScheduleBlockEditorSheet({
    required this.groups,
    required this.blocksRepository,
    this.existing,
  });

  final List<ScheduleGroup> groups;
  final ScheduleBlock? existing;
  final ScheduleBlocksRepository blocksRepository;

  @override
  State<_ScheduleBlockEditorSheet> createState() =>
      _ScheduleBlockEditorSheetState();
}

class _ScheduleBlockEditorSheetState extends State<_ScheduleBlockEditorSheet> {
  late final TextEditingController _title;
  late String _groupId;
  late Set<int> _days;
  late TimeOfDay _start;
  late TimeOfDay _end;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _title = TextEditingController(text: existing?.title ?? '');
    _groupId = existing?.groupId ??
        (widget.groups.isNotEmpty ? widget.groups.first.id : '');
    _days = {...(existing?.daysOfWeek ?? const [DateTime.monday])};
    _start = TimeOfDay(
      hour: (existing?.startMinute ?? 9 * 60) ~/ 60,
      minute: (existing?.startMinute ?? 9 * 60) % 60,
    );
    _end = TimeOfDay(
      hour: (existing?.endMinute ?? 10 * 60) ~/ 60,
      minute: (existing?.endMinute ?? 10 * 60) % 60,
    );
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  int get _startMinute => _start.hour * 60 + _start.minute;
  int get _endMinute => _end.hour * 60 + _end.minute;

  Future<void> _pickStart() async {
    final next = await showTimePicker(context: context, initialTime: _start);
    if (next != null) setState(() => _start = next);
  }

  Future<void> _pickEnd() async {
    final next = await showTimePicker(context: context, initialTime: _end);
    if (next != null) setState(() => _end = next);
  }

  Future<void> _save() async {
    final days = _days.toList()..sort();
    final error = validateScheduleBlock(
      title: _title.text,
      groupId: _groupId,
      daysOfWeek: days,
      startMinute: _startMinute,
      endMinute: _endMinute,
    );
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    final now = DateTime.now();
    final candidate = ScheduleBlock(
      id: widget.existing?.id ?? 'draft',
      title: _title.text.trim(),
      groupId: _groupId,
      daysOfWeek: days,
      startMinute: _startMinute,
      endMinute: _endMinute,
      noteIds: widget.existing?.noteIds ?? const [],
      createdAt: widget.existing?.createdAt ?? now,
      updatedAt: now,
    );
    final overlaps = findOverlappingBlocks(
      candidate: candidate,
      existing: widget.blocksRepository.getAll(),
      ignoreId: widget.existing?.id,
    );
    if (overlaps.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Se traslapa con ${overlaps.map((b) => b.title).join(', ')}',
          ),
        ),
      );
    }

    if (widget.existing == null) {
      await widget.blocksRepository.create(
        title: candidate.title,
        groupId: candidate.groupId,
        daysOfWeek: candidate.daysOfWeek,
        startMinute: candidate.startMinute,
        endMinute: candidate.endMinute,
        noteIds: candidate.noteIds,
      );
    } else {
      await widget.blocksRepository.update(candidate);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Borrar bloque'),
        content: Text('¿Borrar «${existing.title}» del horario?'),
        actions: [
          TextButton(
            style: HorarioTapTarget.textButton(),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: HorarioTapTarget.filledButton(),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.blocksRepository.delete(existing.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? 'Nuevo bloque' : 'Editar bloque',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Título',
                hintText: 'Ej. Química',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: widget.groups.any((g) => g.id == _groupId)
                  ? _groupId
                  : (widget.groups.isEmpty ? null : widget.groups.first.id),
              items: [
                for (final group in widget.groups)
                  DropdownMenuItem(value: group.id, child: Text(group.name)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _groupId = value);
              },
              decoration: const InputDecoration(labelText: 'Grupo'),
            ),
            const SizedBox(height: 16),
            Text(
              'Días',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final day in scheduleWeekdaysOrdered)
                  FilterChip(
                    visualDensity: HorarioTapTarget.chipDensity,
                    materialTapTargetSize: HorarioTapTarget.chipTapTarget,
                    label: Text(scheduleWeekdayLabelsTiny[day] ?? ''),
                    selected: _days.contains(day),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _days.add(day);
                        } else {
                          _days.remove(day);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: HorarioTapTarget.outlinedButton(),
                    onPressed: _pickStart,
                    child: Text('Inicio ${_start.format(context)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    style: HorarioTapTarget.outlinedButton(),
                    onPressed: _pickEnd,
                    child: Text('Fin ${_end.format(context)}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: HorarioTapTarget.filledButton(),
              onPressed: _save,
              child: const Text('Guardar'),
            ),
            if (widget.existing != null) ...[
              const SizedBox(height: 8),
              TextButton(
                style: HorarioTapTarget.textButton(),
                onPressed: _delete,
                child: const Text('Borrar bloque'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
