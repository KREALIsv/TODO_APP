import 'package:flutter/material.dart';

import '../../../core/theme/app_surface.dart';
import '../../../global/widgets/activity_stat_card.dart';
import '../../horario/presentation/widgets/horario_entry_card.dart';
import '../../notes/data/notes_repository.dart';
import '../../notes/domain/activity_stats.dart';
import '../../notes/domain/notes_filter.dart';
import 'profile_navigation.dart';

export 'profile_navigation.dart';
import '../../notes/presentation/widgets/activity_heatmap.dart';
import '../../notes/presentation/widgets/activity_month_calendar.dart';
import '../../notes/presentation/widgets/monthly_activity_bars.dart';
import '../../settings/data/settings_repository.dart';
import '../../settings/presentation/widgets/list_background_layer.dart';
import '../../shell/presentation/desktop_column_header.dart';
import 'profile_account_section.dart';

enum ProfilePanelDensity {
  /// Full-width fluid layout (mobile profile screen).
  fullScreen,

  /// Fixed cell size, scroll horizontally for more weeks (desktop sidebar).
  sidebar,
}

/// Profile stats and navigation — used in the profile route and desktop sidebar.
class ProfilePanel extends StatelessWidget {
  const ProfilePanel({
    super.key,
    this.repository,
    this.settings,
    this.density = ProfilePanelDensity.fullScreen,
    this.onFilterSelected,
    this.onOpenSettings,
    this.onOpenHorario,
    this.onNavigateToDay,
    this.selectedDay,
  });

  final NotesRepository? repository;
  final SettingsRepository? settings;
  final ProfilePanelDensity density;
  final ValueChanged<NotesFilter>? onFilterSelected;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenHorario;
  final ValueChanged<DateTime>? onNavigateToDay;
  final DateTime? selectedDay;

  NotesRepository get _repo => repository ?? NotesRepository.instance;
  SettingsRepository get _settings => settings ?? SettingsRepository.instance;

  static const heatmapGap = 3.0;
  /// Mobile fluid layout: floor cell size; width is filled by expanding cells.
  static const minCellWithNumbers = 10.0;
  static const minCellCompact = 10.0;
  static const mobileWeeksMax = 26;
  static const mobileWeeksMid = 20;
  /// Desktop sidebar: GitHub-sized squares; fill width with more weeks + scroll.
  static const sidebarCellCompact = 11.0;
  static const sidebarCellWithNumbers = 12.0;
  static const sidebarWeeksMax = 52;
  static const sidebarWeeksMid = 39;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isSidebar = density == ProfilePanelDensity.sidebar;

    final scrollContent = SafeArea(
      top: false,
      child: ListenableBuilder(
        listenable: _settings,
        builder: (context, _) {
          return ListenableBuilder(
            listenable: _repo.changes,
            builder: (context, _) {
              final items = _repo.getAll();
              final counts = contentCounts(items);
              final metrics = activityMetricsFrom(items);
              final baseStats = ActivityStats.fromNotes(items, weeks: 1);
              final isEmpty = items.isEmpty;

              return ListView(
                padding: EdgeInsets.fromLTRB(
                  isSidebar ? 12 : 16,
                  isSidebar ? 12 : 16,
                  isSidebar ? 12 : 16,
                  24,
                ),
                children: [
                  ProfileAccountSection(density: density),
                  const SizedBox(height: 16),
                  ProfileActivityHero(
                    textTheme: textTheme,
                    eventCounts: metrics.eventCounts,
                    isEmpty: isEmpty,
                    showDayNumbers: _settings.showHeatmapDayNumbers,
                    density: density,
                    selectedDay: selectedDay,
                    onNavigateToDay: onNavigateToDay,
                  ),
                  // Desktop sidebar already shows the month calendar — one
                  // Horario card under it. Mobile profile uses heatmap, so
                  // we don't force a card there (Horario stays in the rows).
                  if (isSidebar && onOpenHorario != null) ...[
                    const SizedBox(height: 12),
                    HorarioEntryCard(onTap: onOpenHorario!),
                  ],
                  const SizedBox(height: 16),
                  ProfileSecondaryStats(
                    bestStreak: baseStats.bestStreak,
                    activeDayCount: baseStats.activeDayCount,
                  ),
                  if (!isSidebar) ...[
                    const SizedBox(height: 16),
                    MonthlyActivityBars(
                      bars: monthlyEventBars(
                        eventCounts: metrics.eventCounts,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  ProfileContentRows(
                    textTheme: textTheme,
                    noteCount: counts.notes,
                    taskCount: counts.tasks,
                    pendingTasks: counts.pendingTasks,
                    onFilterSelected: onFilterSelected,
                    onOpenHorario: onOpenHorario,
                  ),
                  if (onOpenSettings != null) ...[
                    const SizedBox(height: 12),
                    ProfileSettingsAccessRow(
                      textTheme: textTheme,
                      onTap: onOpenSettings!,
                    ),
                  ],
                ],
              );
            },
          );
        },
      ),
    );

    if (isSidebar) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DesktopColumnHeader(title: 'Perfil'),
          Expanded(child: scrollContent),
        ],
      );
    }

    return ListBackgroundScaffoldBody(
      settings: _settings,
      child: scrollContent,
    );
  }
}

class ProfileActivityHero extends StatelessWidget {
  const ProfileActivityHero({
    super.key,
    required this.textTheme,
    required this.eventCounts,
    required this.isEmpty,
    required this.showDayNumbers,
    required this.density,
    this.selectedDay,
    this.onNavigateToDay,
  });

  final TextTheme textTheme;
  final Map<DateTime, int> eventCounts;
  final bool isEmpty;
  final bool showDayNumbers;
  final ProfilePanelDensity density;
  final DateTime? selectedDay;
  final ValueChanged<DateTime>? onNavigateToDay;

  static const _dayLabelWidth = 14.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: AppSurface.cardDecoration(context),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isSidebar = density == ProfilePanelDensity.sidebar;

          if (isSidebar) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ActivityMonthCalendar(
                  eventCounts: eventCounts,
                  selectedDay: selectedDay,
                  onDaySelected: onNavigateToDay ??
                      (day) {
                        final messenger = ScaffoldMessenger.of(context);
                        messenger.hideCurrentSnackBar();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              heatmapCellTooltip(
                                day,
                                eventCounts[day] ?? 0,
                              ),
                            ),
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                ),
                if (isEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Captura tu primera nota para empezar a ver actividad.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppSurface.secondary(context),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            );
          }

          final gap = ProfilePanel.heatmapGap;
          final monthLabelHeight = showDayNumbers ? 14.0 : 12.0;

          late final int weeks;
          late final double maxCell;

          // Mobile / full-width Perfil: stretch cells to fill the card (no right gap).
          final minCell = showDayNumbers
              ? ProfilePanel.minCellWithNumbers
              : ProfilePanel.minCellCompact;
          maxCell = double.infinity;
          weeks = HeatmapLayout.weeksForMinCell(
            width: constraints.maxWidth,
            gap: gap,
            minCell: minCell,
            maxCellSize: double.infinity,
            preferredMax: ProfilePanel.mobileWeeksMax,
            preferredMid: ProfilePanel.mobileWeeksMid,
            dayLabelWidth: _dayLabelWidth,
          );

          final cells = weekCounts(counts: eventCounts, weeks: weeks);
          final rangeStart = heatmapRangeStart(weeks: weeks);
          final totalEvents = cells.fold<int>(0, (sum, count) => sum + count);

          final layout = HeatmapLayout.forConstraints(
            width: constraints.maxWidth,
            weeks: weeks,
            gap: gap,
            dayLabelWidth: _dayLabelWidth,
            maxCellSize: maxCell,
            monthLabelHeight: monthLabelHeight,
          );
          final height = layout?.totalHeight ??
              ActivityHeatmap.heightForWidth(
                width: constraints.maxWidth,
                weeks: weeks,
                gap: gap,
                dayLabelWidth: _dayLabelWidth,
                monthLabelHeight: monthLabelHeight,
              );

          final heatmap = SizedBox(
            width: double.infinity,
            height: height,
            child: ActivityHeatmap(
              cells: cells,
              weeks: weeks,
              rangeStart: rangeStart,
              gap: gap,
              dayLabelWidth: _dayLabelWidth,
              monthLabelHeight: monthLabelHeight,
              showAllWeekdayLabels: true,
              showDayNumbers: showDayNumbers,
              semanticsLabel:
                  'Actividad de las últimas $weeks semanas, $totalEvents registros',
              onCellTap: (day, count) {
                if (onNavigateToDay != null) {
                  onNavigateToDay!(day);
                  return;
                }
                final messenger = ScaffoldMessenger.of(context);
                messenger.hideCurrentSnackBar();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(heatmapCellTooltip(day, count)),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
            ),
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heatmap,
              const SizedBox(height: 12),
              ProfileHeatmapLegend(totalEvents: totalEvents),
              if (isEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Captura tu primera nota para empezar a ver actividad.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppSurface.secondary(context),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class ProfileSecondaryStats extends StatelessWidget {
  const ProfileSecondaryStats({
    super.key,
    required this.bestStreak,
    required this.activeDayCount,
  });

  final int bestStreak;
  final int activeDayCount;

  @override
  Widget build(BuildContext context) {
    final bestLabel = bestStreak == 1 ? '1 día' : '$bestStreak días';

    return Row(
      children: [
        Expanded(
          child: ActivityStatCard(
            value: bestLabel,
            label: 'Mejor racha',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ActivityStatCard(
            value: '$activeDayCount',
            label: 'Días activos',
          ),
        ),
      ],
    );
  }
}

class ProfileContentRows extends StatelessWidget {
  const ProfileContentRows({
    super.key,
    required this.textTheme,
    required this.noteCount,
    required this.taskCount,
    required this.pendingTasks,
    this.onFilterSelected,
    this.onOpenHorario,
  });

  final TextTheme textTheme;
  final int noteCount;
  final int taskCount;
  final int pendingTasks;
  final ValueChanged<NotesFilter>? onFilterSelected;
  final VoidCallback? onOpenHorario;

  void _selectFilter(BuildContext context, NotesFilter filter) {
    if (onFilterSelected != null) {
      onFilterSelected!(filter);
      return;
    }
    Navigator.of(context).pop(ProfileNavigationResult(filter: filter));
  }

  void _openHorario(BuildContext context) {
    if (onOpenHorario != null) {
      onOpenHorario!();
      return;
    }
    // Fallback for callers that only push ProfileScreen.
  }

  @override
  Widget build(BuildContext context) {
    final pendingLabel = pendingTasks == 1
        ? '1 pendiente'
        : '$pendingTasks pendientes';
    final accent = Theme.of(context).colorScheme.primary;

    return Container(
      decoration: AppSurface.cardDecoration(context),
      child: Column(
        children: [
          ProfileContentRow(
            textTheme: textTheme,
            icon: Icons.sticky_note_2_outlined,
            title: 'Notas',
            trailing: '$noteCount',
            accent: accent,
            onTap: () => _selectFilter(context, NotesFilter.notes),
          ),
          Divider(height: 1, color: AppSurface.divider(context)),
          ProfileContentRow(
            textTheme: textTheme,
            icon: Icons.check_circle_outline,
            title: 'Tareas',
            trailing: pendingTasks > 0
                ? '$taskCount · $pendingLabel'
                : '$taskCount',
            accent: accent,
            onTap: () => _selectFilter(context, NotesFilter.tasks),
          ),
          Divider(height: 1, color: AppSurface.divider(context)),
          ProfileContentRow(
            textTheme: textTheme,
            icon: Icons.calendar_view_week_outlined,
            title: 'Horario',
            accent: accent,
            onTap: () => _openHorario(context),
          ),
        ],
      ),
    );
  }
}

class ProfileSettingsAccessRow extends StatelessWidget {
  const ProfileSettingsAccessRow({
    super.key,
    required this.textTheme,
    required this.onTap,
  });

  final TextTheme textTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Container(
      decoration: AppSurface.cardDecoration(context),
      child: ProfileContentRow(
        textTheme: textTheme,
        icon: Icons.settings_outlined,
        title: 'Ajustes',
        accent: accent,
        onTap: onTap,
      ),
    );
  }
}

class ProfileContentRow extends StatelessWidget {
  const ProfileContentRow({
    super.key,
    required this.textTheme,
    required this.icon,
    required this.title,
    this.trailing,
    required this.onTap,
    required this.accent,
  });

  final TextTheme textTheme;
  final IconData icon;
  final String title;
  final String? trailing;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 22, color: accent),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: textTheme.titleSmall?.copyWith(
                  color: AppSurface.title(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (trailing != null) ...[
              Text(
                trailing!,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppSurface.secondary(context),
                ),
              ),
              const SizedBox(width: 4),
            ],
            Icon(
              Icons.chevron_right,
              size: 20,
              color: AppSurface.mutedIcon(context),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileHeatmapLegend extends StatelessWidget {
  const ProfileHeatmapLegend({super.key, required this.totalEvents});

  final int totalEvents;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppSurface.secondary(context),
        );
    final totalLabel = totalEvents == 1
        ? '1 registro'
        : '$totalEvents registros';

    return Row(
      children: [
        Flexible(
          child: Text(
            totalLabel,
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Text('Menos', style: style),
        const SizedBox(width: 6),
        for (final count in ActivityHeatmap.legendSampleCounts) ...[
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.only(right: 3),
            decoration: BoxDecoration(
              color: ActivityHeatmap.colorForCount(
                count,
                Theme.of(context).colorScheme,
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
        const SizedBox(width: 2),
        Text('Más', style: style),
      ],
    );
  }
}
