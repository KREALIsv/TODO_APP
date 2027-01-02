import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/layout/adaptive_breakpoints.dart';
import '../../../core/theme/app_surface.dart';
import '../../settings/data/settings_repository.dart';
import '../../settings/presentation/widgets/list_background_layer.dart';
import '../data/schedule_blocks_repository.dart';
import '../data/schedule_groups_repository.dart';
import '../domain/schedule_block.dart';
import '../domain/schedule_group.dart';
import '../domain/schedule_query.dart';
import 'widgets/horario_tap_target.dart';
import 'widgets/schedule_block_detail_sheet.dart';
import 'widgets/schedule_block_editor_sheet.dart';
import 'widgets/schedule_day_column.dart';
import 'widgets/schedule_groups_editor.dart';
import 'widgets/schedule_week_grid.dart';

class HorarioScreen extends StatefulWidget {
  const HorarioScreen({
    super.key,
    this.blocksRepository,
    this.groupsRepository,
    this.settings,
  });

  final ScheduleBlocksRepository? blocksRepository;
  final ScheduleGroupsRepository? groupsRepository;
  final SettingsRepository? settings;

  @override
  State<HorarioScreen> createState() => _HorarioScreenState();
}

class _HorarioScreenState extends State<HorarioScreen> {
  var _editing = false;
  late DateTime _selectedDay;
  late DateTime _now;
  Timer? _clock;
  late final Listenable _reposListenable;

  ScheduleBlocksRepository get _blocks =>
      widget.blocksRepository ?? ScheduleBlocksRepository.instance;
  ScheduleGroupsRepository get _groups =>
      widget.groupsRepository ?? ScheduleGroupsRepository.instance;
  SettingsRepository get _settings =>
      widget.settings ?? SettingsRepository.instance;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _now = now;
    _selectedDay = DateTime(now.year, now.month, now.day);
    _reposListenable = Listenable.merge([_blocks.changes, _groups.changes]);
    _scheduleClock();
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  void _scheduleClock() {
    _clock?.cancel();
    final now = DateTime.now();
    final nextMinute = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    ).add(const Duration(minutes: 1));
    final delay = nextMinute.difference(now) + const Duration(milliseconds: 200);
    _clock = Timer(delay, () {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
      _scheduleClock();
    });
  }

  (int, int) _visibleRange(List<ScheduleBlock> blocks) {
    // Keep a readable day window; expand if blocks fall outside.
    var start = 7 * 60;
    var end = 22 * 60;
    if (blocks.isEmpty) return (start, end);
    var minStart = blocks.first.startMinute;
    var maxEnd = blocks.first.endMinute;
    for (final block in blocks) {
      if (block.startMinute < minStart) minStart = block.startMinute;
      if (block.endMinute > maxEnd) maxEnd = block.endMinute;
    }
    if (minStart < start) {
      start = ((minStart ~/ 60) * 60).clamp(0, 20 * 60);
    }
    if (maxEnd > end) {
      end = (((maxEnd + 59) ~/ 60) * 60).clamp(start + 60, 24 * 60);
    }
    return (start, end);
  }

  Future<void> _onBlockTap(ScheduleBlock block, {required bool editing}) async {
    final group = _groups.getById(block.groupId);
    if (editing) {
      await showScheduleBlockEditorSheet(
        context: context,
        groups: _groups.getAll(),
        existing: block,
        blocksRepository: _blocks,
      );
      return;
    }
    await showScheduleBlockDetailSheet(
      context: context,
      block: block,
      group: group,
      blocksRepository: _blocks,
    );
  }

  Future<void> _addBlock() async {
    final groups = _groups.getAll();
    if (groups.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Creá un grupo antes de añadir bloques')),
      );
      return;
    }
    await showScheduleBlockEditorSheet(
      context: context,
      groups: groups,
      blocksRepository: _blocks,
    );
  }

  Widget _mobileDayPicker(List<DateTime> week) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          for (final day in week)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                visualDensity: HorarioTapTarget.chipDensity,
                materialTapTargetSize: HorarioTapTarget.chipTapTarget,
                label: Text(
                  '${scheduleWeekdayLabelsShort[day.weekday]} ${day.day}',
                ),
                selected: day.year == _selectedDay.year &&
                    day.month == _selectedDay.month &&
                    day.day == _selectedDay.day,
                onSelected: (_) {
                  setState(() {
                    _selectedDay = DateTime(day.year, day.month, day.day);
                  });
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody({
    required List<ScheduleBlock> blocks,
    required Map<String, ScheduleGroup> groupsById,
    required List<ScheduleGroup> groups,
    required bool compact,
  }) {
    final range = _visibleRange(blocks);
    final week = weekDatesContaining(_selectedDay);

    final dayBlocks = blocksForWeekday(blocks, _selectedDay.weekday);
    final isSelectedToday = _selectedDay.year == _now.year &&
        _selectedDay.month == _now.month &&
        _selectedDay.day == _now.day;
    final current =
        isSelectedToday ? currentBlockAt(dayBlocks, _now) : null;
    final remaining =
        current == null ? null : remainingInBlock(current, _now);
    final nowMinute = minutesOfDay(_now);
    final showNowBadge = isSelectedToday &&
        current != null &&
        remaining != null &&
        nowMinute >= range.$1 &&
        nowMinute <= range.$2;

    final timeline = compact
        ? SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(8, 8, 12, 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScheduleTimeGutter(
                  startMinute: range.$1,
                  endMinute: range.$2,
                  pixelsPerMinute: 1.4,
                  nowTop: showNowBadge
                      ? (nowMinute - range.$1) * 1.4 - 4
                      : null,
                  remainingLabel:
                      showNowBadge ? formatRemaining(remaining!) : null,
                ),
                Expanded(
                  child: ScheduleDayColumn(
                    date: _selectedDay,
                    blocks: blocks,
                    groupsById: groupsById,
                    startMinute: range.$1,
                    endMinute: range.$2,
                    pixelsPerMinute: 1.4,
                    now: _now,
                    showHeader: false,
                    onBlockTap: (block) =>
                        _onBlockTap(block, editing: _editing),
                  ),
                ),
              ],
            ),
          )
        : ScheduleWeekGrid(
            weekDates: week,
            blocks: blocks,
            groupsById: groupsById,
            startMinute: range.$1,
            endMinute: range.$2,
            now: _now,
            onBlockTap: (block) => _onBlockTap(block, editing: _editing),
          );

    final showEmpty = !_editing && blocks.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (compact) ...[
          const SizedBox(height: 8),
          _mobileDayPicker(week),
          const SizedBox(height: 8),
        ],
        if (_editing) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: ScheduleGroupsEditor(
              groups: groups,
              groupsRepository: _groups,
              blocksRepository: _blocks,
            ),
          ),
        ],
        Expanded(
          child: showEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      'Todavía no hay bloques. Creá el tuyo desde «Editar horario».',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: AppSurface.secondary(context),
                          ),
                    ),
                  ),
                )
              : timeline,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _reposListenable,
      builder: (context, _) {
        final blocks = _blocks.getAll();
        final groups = _groups.getAll();
        final groupsById = {
          for (final group in groups) group.id: group,
        };

        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Text(_editing ? 'Editar horario' : 'Horario'),
            backgroundColor: AppSurface.panelOverlay(context),
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              style: HorarioTapTarget.iconButton(),
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: TextButton(
                  style: HorarioTapTarget.textButton(),
                  onPressed: () => setState(() => _editing = !_editing),
                  child: Text(_editing ? 'Listo' : 'Editar horario'),
                ),
              ),
            ],
          ),
          floatingActionButton: _editing
              ? FloatingActionButton.extended(
                  onPressed: _addBlock,
                  icon: const Icon(Icons.add),
                  label: const Text('Bloque'),
                )
              : null,
          body: ListBackgroundScaffoldBody(
            settings: _settings,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = AdaptiveBreakpoints.layoutForWidth(
                      constraints.maxWidth,
                    ) ==
                    AdaptiveLayout.compact;
                return _buildBody(
                  blocks: blocks,
                  groupsById: groupsById,
                  groups: groups,
                  compact: compact,
                );
              },
            ),
          ),
        );
      },
    );
  }
}
