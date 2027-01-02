import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../global/widgets/app_alerts.dart';
import '../../horario/presentation/widgets/schedule_link_banner.dart';
import '../../shell/presentation/desktop_column_header.dart';
import '../data/attachments_repository.dart';
import '../data/day_entries_repository.dart';
import '../data/notes_repository.dart';
import '../data/tags_repository.dart';
import '../domain/checklist_item.dart';
import '../domain/date_only.dart';
import '../domain/day_log.dart';
import '../domain/day_view_query.dart';
import '../domain/note_item.dart';
import '../domain/task_dates.dart';
import '../domain/task_groups.dart';
import '../domain/task_when_save_hint.dart';
import 'widgets/resolve_remove_from_day.dart';
import 'widgets/attachments_editor.dart';
import 'widgets/checklist_editor.dart';
import 'widgets/note_task_type_switch.dart';
import 'widgets/tags_editor.dart';
import 'widgets/task_day_history_section.dart';
import 'widgets/task_when_field.dart';
import 'widgets/task_when_save_hint_banner.dart';

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    super.key,
    this.item,
    this.initialType = NoteType.note,
    this.repository,
    this.tagsRepository,
    this.embedded = false,
    this.contextDay,
    this.onClose,
    this.onSaved,
  });

  final NoteItem? item;
  final NoteType initialType;
  final NotesRepository? repository;
  final TagsRepository? tagsRepository;
  final bool embedded;

  /// Home day selector when opened from a specific calendar day.
  final DateTime? contextDay;
  final VoidCallback? onClose;
  final ValueChanged<String>? onSaved;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _bodyController;
  late final FocusNode _titleFocus;
  late NoteType _type;
  late bool _pinned;
  late bool _completed;
  late List<String> _tags;
  DateTime? _dueAt;
  bool _dueHasTime = false;
  bool _todayOn = false;
  int? _reminderMinutesBefore;
  String? _coverAttachmentId;
  String? _checklistTitle;
  List<ChecklistItem> _checklistItems = const [];
  late final String _noteId;
  bool _discardUnsavedAttachments = true;
  final _sessionAddedAttachmentIds = <String>{};
  static const _uuid = Uuid();

  NotesRepository get _repo => widget.repository ?? NotesRepository.instance;
  TagsRepository get _tagsRepo =>
      widget.tagsRepository ?? TagsRepository.instance;
  AttachmentsRepository get _attachments => AttachmentsRepository.instance;

  bool get _isEditing => widget.item != null;

  bool get _showRemoveFromDay {
    final existing = widget.item;
    if (existing == null || existing.type != NoteType.task) return false;
    final day = widget.contextDay;
    if (day == null) return _todayOn || _dueAt != null;
    final entry =
        DayEntriesRepository.instance.findForNoteDay(existing.id, day);
    return DayViewQuery.canRemoveFromDay(existing, day, entry: entry);
  }

  String get _appBarTitle {
    final isTask = _type == NoteType.task;
    if (_isEditing) {
      return isTask ? 'Editar tarea' : 'Editar nota';
    }
    return isTask ? 'Nueva tarea' : 'Nueva nota';
  }

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _titleController = TextEditingController(text: item?.title ?? '');
    _bodyController = TextEditingController(text: item?.body ?? '');
    _titleFocus = FocusNode();
    _type = item?.type ?? widget.initialType;
    _pinned = item?.pinned ?? false;
    _completed = item?.completed ?? false;
    _tags = List<String>.from(item?.tags ?? const []);
    _dueAt = item?.dueAt;
    _dueHasTime = item?.dueHasTime ?? false;
    _todayOn = item?.isTodayCommitment() ??
        (!_isEditing && (item?.type ?? widget.initialType) == NoteType.task);
    _reminderMinutesBefore = item?.reminderMinutesBefore;
    _coverAttachmentId = item?.coverAttachmentId;
    _checklistTitle = item?.checklistTitle;
    _checklistItems = List<ChecklistItem>.from(item?.checklistItems ?? const []);
    _noteId = item?.id ?? _uuid.v4();
    _discardUnsavedAttachments = true;

    if (!_isEditing && !kIsWeb) {
      // Skip title autofocus on web — same Safari focus-scroll blanking as
      // checklist drafts. User taps the title field to start typing.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _titleFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    if (_discardUnsavedAttachments) {
      // Defer Hive writes so they don't contend with Home's first paint.
      final noteId = _noteId;
      final editing = _isEditing;
      final sessionIds = List<String>.from(_sessionAddedAttachmentIds);
      final attachments = _attachments;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future<void>(() async {
          if (!editing) {
            await attachments.deleteForNote(noteId);
          } else {
            for (final id in sessionIds) {
              await attachments.delete(id);
            }
          }
        });
      });
    }
    _titleController.dispose();
    _bodyController.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  String _todayProgressMessage({required bool isCreate}) {
    final tasks = _repo.getAll().where((n) => n.type == NoteType.task).toList();
    final progress = TaskGroupsQuery.from(tasks).progress;
    final prefix = isCreate ? 'Sumada a Hoy' : 'En Hoy';
    return '$prefix · ${progress.done}/${progress.total} done';
  }

  Future<void> _removeFromDay() async {
    final existing = widget.item;
    if (existing == null || existing.type != NoteType.task) return;

    final fromDay = await resolveRemoveFromDay(
      context,
      item: existing,
      preferredDay: widget.contextDay,
    );
    if (fromDay == null || !mounted) return;

    await _repo.cancelTaskOnDay(existing.id, fromDay: fromDay);
    if (!mounted) return;

    final updated = _repo.getById(existing.id);
    setState(() {
      _todayOn = updated?.isTodayCommitment() ?? false;
      _dueAt = updated?.dueAt;
      _dueHasTime = updated?.dueHasTime ?? false;
      _reminderMinutesBefore = updated?.reminderMinutesBefore;
    });
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();

    if (title.isEmpty) {
      await AppAlerts.show(
        context,
        message: 'Escribe un título',
        type: AppAlertType.warning,
      );
      return;
    }

    final now = DateTime.now();
    final existing = widget.item;
    final isTask = _type == NoteType.task;
    final isCreate = existing == null;

    await _tagsRepo.ensureTags(_tags);

    final checklistItems = isTask
        ? _checklistItems
            .where((item) => item.title.trim().isNotEmpty)
            .toList()
        : const <ChecklistItem>[];
    final checklistTitle = isTask ? _checklistTitle : null;

    DateTime? completedAt;
    if (isTask && _completed) {
      if (existing?.completedAt != null) {
        completedAt = existing!.completedAt;
      } else {
        final draft = existing ??
            NoteItem(
              id: _noteId,
              type: _type,
              title: title,
              body: body,
              pinned: _pinned,
              completed: _completed,
              createdAt: now,
              updatedAt: now,
              dueAt: _dueAt,
              dueHasTime: _dueHasTime,
              todayAt: _todayOn ? now : null,
            );
        final day = commitmentDayFor(
          draft,
          now,
          onDay: widget.contextDay,
        );
        completedAt = completionOutcomeAt(day, now);
      }
    }

    final NoteItem toSave;
    if (existing == null) {
      toSave = NoteItem(
        id: _noteId,
        type: _type,
        title: title,
        body: body,
        pinned: _pinned,
        completed: isTask ? _completed : false,
        createdAt: now,
        updatedAt: now,
        tags: _tags,
        dueAt: isTask ? _dueAt : null,
        dueHasTime: isTask ? _dueHasTime : false,
        todayAt: isTask && _todayOn ? now : null,
        completedAt: isTask ? completedAt : null,
        reminderMinutesBefore:
            isTask && _dueAt != null ? _reminderMinutesBefore : null,
        coverAttachmentId: _coverAttachmentId,
        checklistTitle: checklistTitle,
        checklistItems: checklistItems,
      );
      await _repo.add(toSave);
    } else {
      toSave = existing.copyWith(
        type: _type,
        title: title,
        body: body,
        pinned: _pinned,
        completed: isTask ? _completed : false,
        updatedAt: now,
        tags: _tags,
        dueAt: isTask ? _dueAt : null,
        dueHasTime: isTask ? _dueHasTime : false,
        todayAt: isTask
            ? (_todayOn
                ? (existing.isTodayCommitment(now) ? existing.todayAt : now)
                : null)
            : null,
        completedAt: isTask ? completedAt : null,
        reminderMinutesBefore:
            isTask && _dueAt != null ? _reminderMinutesBefore : null,
        coverAttachmentId: _coverAttachmentId,
        checklistTitle: checklistTitle,
        checklistItems: checklistItems,
      );
      await _repo.saveTaskFromEditor(previous: existing, next: toSave);
    }

    _discardUnsavedAttachments = false;

    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final showTodayToast =
        isTask && TaskGroupsQuery.belongsToToday(toSave, now: now);
    final toastMessage =
        showTodayToast ? _todayProgressMessage(isCreate: isCreate) : null;

    if (widget.embedded) {
      widget.onSaved?.call(toSave.id);
    } else {
      Navigator.of(context).pop();
    }

    if (toastMessage != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(toastMessage),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Future<void> _archive() async {
    final item = widget.item;
    if (item == null) return;

    await _repo.archive(item.id);
    if (!mounted) return;
    _closeAfterMutation();
  }

  Future<void> _delete() async {
    final item = widget.item;
    if (item == null) return;

    final confirmed = await AppAlerts.confirm(
      context,
      title: 'Eliminar',
      message: '¿Eliminar definitivamente? Esta acción no se puede deshacer.',
      confirmLabel: 'Eliminar',
      isDestructive: true,
    );

    if (!confirmed) return;
    await _repo.delete(item.id);
    _discardUnsavedAttachments = false;
    if (!mounted) return;
    _closeAfterMutation();
  }

  void _closeAfterMutation() {
    if (widget.embedded) {
      widget.onClose?.call();
    } else {
      Navigator.of(context).pop();
    }
  }

  List<Widget> _buildActions() {
    // Compact icon actions so "Guardar" stays fully visible at 390px
    // (default 48px IconButtons + label otherwise clip the trailing edge).
    const iconConstraints = BoxConstraints(minWidth: 40, minHeight: 40);
    return [
      IconButton(
        tooltip: _pinned ? 'Desfijar' : 'Fijar',
        onPressed: () => setState(() => _pinned = !_pinned),
        visualDensity: VisualDensity.compact,
        constraints: iconConstraints,
        icon: Icon(
          _pinned ? Icons.push_pin : Icons.push_pin_outlined,
          color: _pinned ? Theme.of(context).colorScheme.primary : null,
        ),
      ),
      if (_isEditing) ...[
        IconButton(
          tooltip: 'Archivar',
          onPressed: _archive,
          visualDensity: VisualDensity.compact,
          constraints: iconConstraints,
          icon: const Icon(Icons.archive_outlined),
        ),
        IconButton(
          tooltip: 'Eliminar',
          onPressed: _delete,
          visualDensity: VisualDensity.compact,
          constraints: iconConstraints,
          icon: const Icon(Icons.delete_outline),
        ),
      ],
      TextButton(
        onPressed: _save,
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          minimumSize: const Size(0, 40),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: const Text('Guardar'),
      ),
    ];
  }

  Widget _buildFields() {
    final isTask = _type == NoteType.task;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _titleController,
          focusNode: _titleFocus,
          textCapitalization: TextCapitalization.sentences,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          minLines: 1,
          maxLines: 8,
          // ≥16px avoids Safari auto-zoom when maximum-scale is not locked.
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontSize: (Theme.of(context).textTheme.bodyLarge?.fontSize ?? 16)
                    .clamp(16, 22)
                    .toDouble(),
              ),
          scrollPadding: kIsWeb
              ? EdgeInsets.zero
              : const EdgeInsets.only(bottom: 120),
          decoration: const InputDecoration(
            hintText: 'Escribe un título',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _bodyController,
          textCapitalization: TextCapitalization.sentences,
          minLines: 4,
          maxLines: 8,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontSize: (Theme.of(context).textTheme.bodyLarge?.fontSize ?? 16)
                    .clamp(16, 22)
                    .toDouble(),
              ),
          scrollPadding: kIsWeb
              ? EdgeInsets.zero
              : const EdgeInsets.only(bottom: 120),
          decoration: const InputDecoration(
            hintText: 'Añade detalles (opcional)',
            alignLabelWithHint: true,
          ),
        ),
        if (isTask) ...[
          const SizedBox(height: 24),
          TaskWhenField(
            dueAt: _dueAt,
            dueHasTime: _dueHasTime,
            todayOn: _todayOn,
            reminderMinutesBefore: _reminderMinutesBefore,
            onChanged: ({
              required bool todayOn,
              DateTime? dueAt,
              bool dueHasTime = false,
              int? reminderMinutesBefore,
            }) {
              setState(() {
                _todayOn = todayOn;
                _dueAt = dueAt;
                _dueHasTime = dueHasTime;
                _reminderMinutesBefore =
                    dueAt == null ? null : reminderMinutesBefore;
              });
            },
          ),
          if (_isEditing && widget.item != null)
            Builder(
              builder: (context) {
                final hint = taskWhenSaveHint(
                  previous: widget.item!,
                  nextTodayOn: _todayOn,
                  nextDueAt: _dueAt,
                );
                if (hint == null) return const SizedBox.shrink();
                return TaskWhenSaveHintBanner(message: hint);
              },
            ),
        ],
        if (_isEditing) ...[
          const SizedBox(height: 24),
          ScheduleLinkBanner(noteId: _noteId),
        ],
        const SizedBox(height: 24),
        TagsEditor(
          tags: _tags,
          suggestions: {
            ..._tagsRepo.getAllAsSet(),
            ..._repo.getAllTags(),
          },
          onChanged: (tags) => setState(() => _tags = tags),
        ),
        if (isTask) ...[
          const SizedBox(height: 24),
          ChecklistEditor(
            title: _checklistTitle,
            items: _checklistItems,
            onChanged: ({required title, required items}) {
              setState(() {
                _checklistTitle = title;
                _checklistItems = items;
              });
            },
          ),
        ],
        const SizedBox(height: 24),
        AttachmentsEditor(
          noteId: _noteId,
          coverAttachmentId: _coverAttachmentId,
          onCoverChanged: (id) => setState(() => _coverAttachmentId = id),
          onAttachmentAdded: (id) => _sessionAddedAttachmentIds.add(id),
        ),
        const SizedBox(height: 24),
        NoteTaskTypeSwitch(
          value: isTask,
          onChanged: (value) {
            setState(() {
              _type = value ? NoteType.task : NoteType.note;
              if (value) {
                if (!_isEditing) _todayOn = true;
              } else {
                _completed = false;
                _dueAt = null;
                _dueHasTime = false;
                _todayOn = false;
                _reminderMinutesBefore = null;
                _checklistTitle = null;
                _checklistItems = const [];
              }
            });
          },
        ),
        if (isTask && _isEditing) ...[
          const SizedBox(height: 24),
          const Divider(height: 1),
          const SizedBox(height: 8),
          TaskDayHistorySection(noteId: _noteId),
          if (_showRemoveFromDay) ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: _removeFromDay,
                child: Text(
                  widget.contextDay == null
                      ? 'Quitar del día'
                      : 'Quitar del ${formatDayMonth(widget.contextDay!)}',
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DesktopColumnHeader(
            title: _appBarTitle,
            leading: IconButton(
              tooltip: 'Cerrar editor',
              onPressed: widget.onClose,
              icon: const Icon(Icons.close),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: _buildActions(),
            ),
          ),
          Expanded(child: _buildFields()),
        ],
      );
    }

    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    // On mobile web Safari can pan the visual viewport and hide the AppBar
    // (and with it Guardar). Keep a save control above the keyboard.
    final showKeyboardSave = keyboardOpen;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        // Scale down on narrow widths (e.g. 390) so the full title stays
        // readable without pushing pin/archive/delete/Guardar off-layout.
        titleSpacing: 0,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            _appBarTitle,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        actions: _buildActions(),
      ),
      body: SafeArea(
        top: false,
        bottom: !showKeyboardSave,
        child: _buildFields(),
      ),
      bottomNavigationBar: showKeyboardSave
          ? Material(
              elevation: 6,
              color: Theme.of(context).colorScheme.surface,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _save,
                      child: const Text('Guardar'),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
