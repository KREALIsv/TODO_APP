import 'package:flutter_test/flutter_test.dart';
import 'package:todos_app/features/horario/domain/wcag_contrast.dart';
import 'package:todos_app/features/horario/presentation/widgets/schedule_block_chip.dart';
import 'package:todos_app/features/notes/domain/tag_colors.dart';
import 'package:todos_app/global/themes/color_scheme.dart';

void main() {
  test('todos los colores de grupo cumplen WCAG AA 4.5:1', () {
    // Usa los ColorScheme reales de la app (no fromSeed): el pastel se mezcla
    // con surfaceContainerHighest del tema.
    final schemes = {
      'claro': appColorScheme,
      'oscuro': appDarkColorScheme,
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
