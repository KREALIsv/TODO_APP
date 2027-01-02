import 'package:flutter/material.dart';

import '../../../../core/theme/app_surface.dart';
import '../../../notes/data/notes_repository.dart';
import '../../../notes/domain/note_item.dart';
import '../../../notes/domain/tag_colors.dart';
import '../../../notes/presentation/note_editor_screen.dart';
import '../../data/schedule_blocks_repository.dart';
import '../../domain/schedule_block.dart';
import '../../domain/schedule_group.dart';
import '../../domain/schedule_query.dart';
import 'horario_tap_target.dart';

Future<void> showScheduleBlockDetailSheet({
  required BuildContext context,
  required ScheduleBlock block,
  required ScheduleGroup? group,
  ScheduleBlocksRepository? blocksRepository,
  NotesRepository? notesRepository,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      return _ScheduleBlockDetailSheet(
        initialBlock: block,
        group: group,
        blocksRepository: blocksRepository ?? ScheduleBlocksRepository.instance,
        notesRepository: notesRepository ?? NotesRepository.instance,
      );
    },
  );
}

class _ScheduleBlockDetailSheet extends StatefulWidget {
  const _ScheduleBlockDetailSheet({
    required this.initialBlock,
    required this.group,
    required this.blocksRepository,
    required this.notesRepository,
  });

  final ScheduleBlock initialBlock;
  final ScheduleGroup? group;
  final ScheduleBlocksRepository blocksRepository;
  final NotesRepository notesRepository;

  @override
  State<_ScheduleBlockDetailSheet> createState() =>
      _ScheduleBlockDetailSheetState();
}

class _ScheduleBlockDetailSheetState extends State<_ScheduleBlockDetailSheet> {
  late ScheduleBlock _block;

  @override
  void initState() {
    super.initState();
    _block = widget.initialBlock;
    widget.blocksRepository.changes.addListener(_reload);
  }

  @override
  void dispose() {
    widget.blocksRepository.changes.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    final next = widget.blocksRepository.getById(_block.id);
    if (next == null) {
      if (mounted) Navigator.of(context).maybePop();
      return;
    }
    setState(() => _block = next);
  }

  Future<void> _openNote(NoteItem item) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NoteEditorScreen(
          item: item,
          repository: widget.notesRepository,
        ),
      ),
    );
  }

  Future<void> _linkNote() async {
    final candidates = widget.notesRepository
        .getAll()
        .where((n) => n.archivedAt == null && !n.isSyncConflictCopy)
        .toList()
      ..sort((a, b) => a.displayTitle.toLowerCase().compareTo(
            b.displayTitle.toLowerCase(),
          ));
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay notas o tareas para vincular')),
      );
      return;
    }

    final selected = await showModalBottomSheet<NoteItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.6,
            child: ListView.separated(
              itemCount: candidates.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = candidates[index];
                final subtitle = item.type == NoteType.task ? 'Tarea' : 'Nota';
                return ListTile(
                  title: Text(item.displayTitle),
                  subtitle: Text(subtitle),
                  onTap: () => Navigator.pop(context, item),
                );
              },
            ),
          ),
        );
      },
    );
    if (selected == null) return;
    await widget.blocksRepository.linkNote(
      blockId: _block.id,
      noteId: selected.id,
    );
  }

  Future<void> _unlink(String noteId) async {
    final next = _block.noteIds.where((id) => id != noteId).toList();
    await widget.blocksRepository.setNoteIds(_block.id, next);
  }

  @override
  Widget build(BuildContext context) {
    final pair = TagColors.pairForId(
      widget.group?.colorId,
      fallbackTag: widget.group?.name ?? _block.title,
      opacity: 0.3,
    );
    final days = _block.daysOfWeek
        .map((d) => scheduleWeekdayLabelsShort[d] ?? '')
        .join(', ');
    final linked = <NoteItem>[];
    for (final id in _block.noteIds) {
      final item = widget.notesRepository.getById(id);
      if (item != null) linked.add(item);
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: pair.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _block.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppSurface.title(context),
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${widget.group?.name ?? 'Sin grupo'} · $days',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppSurface.secondary(context),
                        ),
                  ),
                  Text(
                    formatScheduleRange(_block.startMinute, _block.endMinute),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Notas y tareas',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            if (linked.isEmpty)
              Text(
                'Todavía no hay vínculos.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppSurface.secondary(context),
                    ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: linked.length,
                  itemBuilder: (context, index) {
                    final item = linked[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        item.type == NoteType.task
                            ? Icons.check_circle_outline
                            : Icons.sticky_note_2_outlined,
                      ),
                      title: Text(item.displayTitle),
                      trailing: IconButton(
                        tooltip: 'Desvincular',
                        style: HorarioTapTarget.iconButton(),
                        icon: const Icon(Icons.link_off),
                        onPressed: () => _unlink(item.id),
                      ),
                      onTap: () => _openNote(item),
                    );
                  },
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: HorarioTapTarget.outlinedButton(),
              onPressed: _linkNote,
              icon: const Icon(Icons.link),
              label: const Text('Vincular nota o tarea'),
            ),
          ],
        ),
      ),
    );
  }
}
