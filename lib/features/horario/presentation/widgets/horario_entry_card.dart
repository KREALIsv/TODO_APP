import 'package:flutter/material.dart';

import '../../../../core/theme/app_surface.dart';
import '../../../notes/domain/tag_colors.dart';
import '../../data/schedule_blocks_repository.dart';
import '../../data/schedule_groups_repository.dart';
import '../../domain/schedule_block.dart';
import '../../domain/schedule_query.dart';

/// Compact entry to open Horario (placed under the month calendar on desktop).
class HorarioEntryCard extends StatelessWidget {
  const HorarioEntryCard({
    super.key,
    required this.onTap,
    this.blocksRepository,
    this.groupsRepository,
  });

  final VoidCallback onTap;
  final ScheduleBlocksRepository? blocksRepository;
  final ScheduleGroupsRepository? groupsRepository;

  @override
  Widget build(BuildContext context) {
    final blocksRepo = blocksRepository ?? ScheduleBlocksRepository.instance;
    final groupsRepo = groupsRepository ?? ScheduleGroupsRepository.instance;

    if (!blocksRepo.isReady || !groupsRepo.isReady) {
      return _HorarioEntryCardBody(onTap: onTap);
    }

    return ListenableBuilder(
      listenable: blocksRepo.changes,
      builder: (context, _) {
        return ListenableBuilder(
          listenable: groupsRepo.changes,
          builder: (context, _) {
            final now = DateTime.now();
            final blocks = blocksRepo.getAll();
            final highlight = _highlightBlock(blocks, now);
            final group = highlight == null
                ? null
                : groupsRepo.getById(highlight.block.groupId);
            final pair = TagColors.pairForId(
              group?.colorId,
              fallbackTag: group?.name ?? 'Horario',
              opacity: 0.28,
            );

            return _HorarioEntryCardBody(
              onTap: onTap,
              highlightSubtitle: highlight?.subtitle,
              iconBackground: pair.background,
            );
          },
        );
      },
    );
  }
}

class _HorarioEntryCardBody extends StatelessWidget {
  const _HorarioEntryCardBody({
    required this.onTap,
    this.highlightSubtitle,
    this.iconBackground,
  });

  final VoidCallback onTap;
  final String? highlightSubtitle;
  final Color? iconBackground;

  @override
  Widget build(BuildContext context) {
    final pairFallback = TagColors.pairForId(
      null,
      fallbackTag: 'Horario',
      opacity: 0.28,
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('horario-entry-card'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          decoration: AppSurface.cardDecoration(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: iconBackground ?? pairFallback.background,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.calendar_view_week_outlined,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Horario',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: AppSurface.title(context),
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      if (highlightSubtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          highlightSubtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppSurface.secondary(context),
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: AppSurface.mutedIcon(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Highlight {
  const _Highlight({required this.block, required this.subtitle});
  final ScheduleBlock block;
  final String subtitle;
}

_Highlight? _highlightBlock(List<ScheduleBlock> blocks, DateTime now) {
  final current = currentBlockAt(blocks, now);
  if (current != null) {
    final left = remainingInBlock(current, now);
    final suffix = left == null ? '' : ' · ${formatRemaining(left)}';
    return _Highlight(
      block: current,
      subtitle: 'Ahora: ${current.title}$suffix',
    );
  }

  final today = blocksForWeekday(blocks, now.weekday);
  final minute = minutesOfDay(now);
  for (final block in today) {
    if (block.startMinute >= minute) {
      return _Highlight(
        block: block,
        subtitle:
            'Próximo: ${block.title} · ${formatScheduleTime(block.startMinute)}',
      );
    }
  }
  return null;
}
