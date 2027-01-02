import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todos_app/features/horario/domain/schedule_block.dart';
import 'package:todos_app/features/horario/domain/schedule_group.dart';
import 'package:todos_app/features/horario/presentation/widgets/schedule_block_chip.dart';

ScheduleBlock _block(String title) {
  final now = DateTime.now();
  return ScheduleBlock(
    id: 'b-$title',
    title: title,
    groupId: 'g-$title',
    daysOfWeek: const [DateTime.monday],
    startMinute: 9 * 60,
    endMinute: 10 * 60,
    noteIds: const [],
    createdAt: now,
    updatedAt: now,
  );
}

ScheduleGroup _group(String id, String name, String colorId) {
  final now = DateTime.now();
  return ScheduleGroup(
    id: id,
    name: name,
    colorId: colorId,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  testWidgets('pasteles distintos por grupo y tipografía título/horario',
      (tester) async {
    final cursos = _group('g1', 'Cursos', 'sky');
    final trabajo = _group('g2', 'Trabajo', 'amber');
    final acts = _group('g3', 'Actividades', 'frog_mint');

    late ScheduleBlockCardColors skyColors;
    late ScheduleBlockCardColors amberColors;
    late ScheduleBlockCardColors mintColors;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(colorSchemeSeed: const Color(0xFF2DA44E)),
        home: Builder(
          builder: (context) {
            skyColors = ScheduleBlockCardColors.resolve(
              context,
              colorId: cursos.colorId,
            );
            amberColors = ScheduleBlockCardColors.resolve(
              context,
              colorId: trabajo.colorId,
            );
            mintColors = ScheduleBlockCardColors.resolve(
              context,
              colorId: acts.colorId,
            );
            return Scaffold(
              body: Column(
                children: [
                  ScheduleBlockChip(
                    block: _block('Química'),
                    group: cursos,
                    height: 72,
                  ),
                  ScheduleBlockChip(
                    block: _block('Standup'),
                    group: trabajo,
                    height: 72,
                  ),
                  ScheduleBlockChip(
                    block: _block('Gym'),
                    group: acts,
                    height: 72,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
    await tester.pump();

    expect(skyColors.fill, isNot(amberColors.fill));
    expect(amberColors.fill, isNot(mintColors.fill));
    expect(skyColors.fill, isNot(mintColors.fill));

    expect(find.text('Química'), findsOneWidget);
    expect(find.textContaining('9:00'), findsWidgets);

    final title = tester.widget<Text>(find.text('Química'));
    expect(title.style?.fontWeight, FontWeight.w700);

    // Dark theme still yields distinct fills from ColorScheme surfaces.
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          colorSchemeSeed: const Color(0xFF2DA44E),
          brightness: Brightness.dark,
        ),
        home: Builder(
          builder: (context) {
            final darkSky = ScheduleBlockCardColors.resolve(
              context,
              colorId: 'sky',
            );
            final darkAmber = ScheduleBlockCardColors.resolve(
              context,
              colorId: 'amber',
            );
            expect(darkSky.fill, isNot(darkAmber.fill));
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  });
}
