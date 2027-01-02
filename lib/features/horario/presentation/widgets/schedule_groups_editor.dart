import 'package:flutter/material.dart';

import '../../../../core/theme/app_surface.dart';
import '../../../notes/domain/tag_colors.dart';
import '../../../notes/presentation/widgets/tag_color_picker_sheet.dart';
import '../../data/schedule_blocks_repository.dart';
import '../../data/schedule_groups_repository.dart';
import '../../domain/schedule_group.dart';
import 'horario_tap_target.dart';

class ScheduleGroupsEditor extends StatelessWidget {
  const ScheduleGroupsEditor({
    super.key,
    required this.groups,
    required this.groupsRepository,
    required this.blocksRepository,
  });

  final List<ScheduleGroup> groups;
  final ScheduleGroupsRepository groupsRepository;
  final ScheduleBlocksRepository blocksRepository;

  Future<void> _create(BuildContext context) async {
    final nameController = TextEditingController();
    var colorId = 'brand_green';
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return AlertDialog(
              title: const Text('Nuevo grupo'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Nombre'),
                    textCapitalization: TextCapitalization.sentences,
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ActionChip(
                      visualDensity: HorarioTapTarget.chipDensity,
                      materialTapTargetSize: HorarioTapTarget.chipTapTarget,
                      label: const Text('Elegir color'),
                      avatar: CircleAvatar(
                        backgroundColor:
                            TagColors.pairForId(colorId).background,
                      ),
                      onPressed: () async {
                        final next = await showTagColorPickerSheet(
                          context,
                          initialTitle: nameController.text,
                          initialColorId: colorId,
                          sheetTitle: 'Color del grupo',
                          confirmLabel: 'Usar',
                        );
                        if (next != null && !next.deleted) {
                          setLocal(() => colorId = next.colorId);
                        }
                      },
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  style: HorarioTapTarget.textButton(),
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  style: HorarioTapTarget.filledButton(),
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Crear'),
                ),
              ],
            );
          },
        );
      },
    );
    final name = nameController.text.trim();
    nameController.dispose();
    if (saved != true || name.isEmpty) return;
    await groupsRepository.create(name: name, colorId: colorId);
  }

  Future<void> _edit(BuildContext context, ScheduleGroup group) async {
    final nameController = TextEditingController(text: group.name);
    var colorId = group.colorId;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return AlertDialog(
              title: const Text('Editar grupo'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Nombre'),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ActionChip(
                      visualDensity: HorarioTapTarget.chipDensity,
                      materialTapTargetSize: HorarioTapTarget.chipTapTarget,
                      label: const Text('Elegir color'),
                      avatar: CircleAvatar(
                        backgroundColor:
                            TagColors.pairForId(colorId).background,
                      ),
                      onPressed: () async {
                        final next = await showTagColorPickerSheet(
                          context,
                          initialTitle: nameController.text,
                          initialColorId: colorId,
                          sheetTitle: 'Color del grupo',
                          confirmLabel: 'Usar',
                        );
                        if (next != null && !next.deleted) {
                          setLocal(() => colorId = next.colorId);
                        }
                      },
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  style: HorarioTapTarget.textButton(),
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  style: HorarioTapTarget.filledButton(),
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
    final name = nameController.text.trim();
    nameController.dispose();
    if (saved != true || name.isEmpty) return;
    await groupsRepository.update(
      group.copyWith(name: name, colorId: colorId),
    );
  }

  Future<void> _delete(BuildContext context, ScheduleGroup group) async {
    final inUse = blocksRepository
        .getAll()
        .any((block) => block.groupId == group.id);
    if (inUse) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se puede borrar: hay bloques en este grupo'),
        ),
      );
      return;
    }
    await groupsRepository.delete(group.id);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppSurface.cardDecoration(context),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Grupos',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              TextButton.icon(
                style: HorarioTapTarget.textButton(),
                onPressed: () => _create(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Grupo'),
              ),
            ],
          ),
          for (final group in groups)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor:
                    TagColors.pairForId(group.colorId, opacity: 0.5).background,
                radius: 12,
              ),
              title: Text(group.name),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Editar',
                    style: HorarioTapTarget.iconButton(),
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _edit(context, group),
                  ),
                  IconButton(
                    tooltip: 'Borrar',
                    style: HorarioTapTarget.iconButton(),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(context, group),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
