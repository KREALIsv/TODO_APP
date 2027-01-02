import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todos_app/features/horario/domain/wcag_contrast.dart';
import 'package:todos_app/features/horario/presentation/widgets/schedule_block_chip.dart';
import 'package:todos_app/features/notes/domain/tag_colors.dart';

void main() {
  test('todos los colores de grupo cumplen WCAG AA 4.5:1', () {
    final schemes = {
      'claro': ColorScheme.fromSeed(
        seedColor: const Color(0xFF2DA44E),
        brightness: Brightness.light,
      ),
      'oscuro': ColorScheme.fromSeed(
        seedColor: const Color(0xFF2DA44E),
        brightness: Brightness.dark,
      ),
    };

    final failures = <String>[];
    final rows = <String>[];

    for (final schemeEntry in schemes.entries) {
      for (final swatch in TagColors.swatches) {
        for (final isCurrent in [false, true]) {
          final colors = ScheduleBlockCardColors.resolveForScheme(
            schemeEntry.value,
            colorId: swatch.id,
            isCurrent: isCurrent,
          );
          final titleRatio = wcagContrastRatio(colors.title, colors.fill);
          final timeRatio = wcagContrastRatio(colors.time, colors.fill);
          final state = isCurrent ? 'en curso' : 'normal';
          rows.add(
            '| ${swatch.id} | ${schemeEntry.key} | $state | '
            '${titleRatio.toStringAsFixed(2)} | '
            '${timeRatio.toStringAsFixed(2)} |',
          );
          if (titleRatio < ScheduleBlockCardColors.minContrast) {
            failures.add(
              '${swatch.id}/${schemeEntry.key}/$state title=$titleRatio',
            );
          }
          if (timeRatio < ScheduleBlockCardColors.minContrast) {
            failures.add(
              '${swatch.id}/${schemeEntry.key}/$state time=$timeRatio',
            );
          }
        }
      }
    }

    expect(
      failures,
      isEmpty,
      reason: 'Contraste insuficiente:\n${failures.join('\n')}\n\n'
          'Tabla:\n${rows.join('\n')}',
    );
  });
}
