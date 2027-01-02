import 'package:flutter/material.dart';

import '../../../../core/theme/app_surface.dart';
import '../../../notes/domain/tag_colors.dart';
import '../../data/schedule_blocks_repository.dart';
import '../../data/schedule_groups_repository.dart';
import '../../domain/schedule_query.dart';

/// Shows which schedule block a note/task belongs to.
class ScheduleLinkBanner extends StatelessWidget {
  const ScheduleLinkBanner({
    super.key,
    required this.noteId,
    this.blocksRepository,
    this.groupsRepository,
  });

  final String noteId;
  final ScheduleBlocksRepository? blocksRepository;
  final ScheduleGroupsRepository? groupsRepository;

  @override
  Widget build(BuildContext context) {
    final blocksRepo = blocksRepository ?? ScheduleBlocksRepository.instance;
    final groupsRepo = groupsRepository ?? ScheduleGroupsRepository.instance;

    if (!blocksRepo.isReady || !groupsRepo.isReady) {
      return const SizedBox.shrink();
    }

    return ListenableBuilder(
      listenable: blocksRepo.changes,
      builder: (context, _) {
        return ListenableBuilder(
          listenable: groupsRepo.changes,
          builder: (context, _) {
            final block = blockForNoteId(blocksRepo.getAll(), noteId);
            if (block == null) return const SizedBox.shrink();
            final group = groupsRepo.getById(block.groupId);
            final pair = TagColors.pairForId(
              group?.colorId,
              fallbackTag: group?.name ?? block.title,
              opacity: 0.25,
            );
            final days = block.daysOfWeek
                .map((d) => scheduleWeekdayLabelsTiny[d] ?? '')
                .join('·');

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: pair.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: pair.foreground.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.schedule, size: 18, color: pair.foreground),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Horario: ${block.title} · $days · ${formatScheduleRange(block.startMinute, block.endMinute)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppSurface.title(context),
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
