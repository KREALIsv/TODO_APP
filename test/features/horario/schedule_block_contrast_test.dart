import 'package:flutter_test/flutter_test.dart';
import 'package:todos_app/features/horario/domain/wcag_contrast.dart';
import 'package:todos_app/features/horario/presentation/widgets/schedule_block_chip.dart';
import 'package:todos_app/features/notes/domain/tag_colors.dart';
import 'package:todos_app/global/themes/color_scheme.dart';

void main() {
  test('todos los colores de grupo cumplen WCAG ≥4.6 tras cuantizar 8-bit', () {
    // QA W-010: recorrer la paleta completa de grupos.
    expect(TagColors.swatches.length, 36);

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
          final qFill = quantizeTo8Bit(colors.fill);
          final qTitle = quantizeTo8Bit(colors.title);
          final qTime = quantizeTo8Bit(colors.time);
          final titleRatio = wcagContrastRatio(qTitle, qFill);
          final timeRatio = wcagContrastRatio(qTime, qFill);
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
      reason: 'Contraste insuficiente (≥4.6 8-bit):\n${failures.join('\n')}\n\n'
          'Tabla:\n${rows.join('\n')}',
    );
  });
}
