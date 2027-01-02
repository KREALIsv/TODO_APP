import 'package:flutter/material.dart';

/// Estilos táctiles ≥44×44 para controles del módulo Horario.
///
/// En desktop/web Flutter compacta botones si no se fija
/// [VisualDensity.standard]; `minimumSize` solo no alcanza.
abstract final class HorarioTapTarget {
  static const double min = 44;

  static const Size minSize = Size(min, min);

  static const EdgeInsetsGeometry _pad =
      EdgeInsets.symmetric(horizontal: 12, vertical: 10);

  static ButtonStyle textButton() => ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(minSize),
        tapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
        padding: const WidgetStatePropertyAll(_pad),
      );

  static ButtonStyle outlinedButton() => ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(minSize),
        tapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
        padding: const WidgetStatePropertyAll(_pad),
      );

  static ButtonStyle filledButton() => ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(minSize),
        tapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
        padding: const WidgetStatePropertyAll(_pad),
      );

  static ButtonStyle iconButton() => const ButtonStyle(
        minimumSize: WidgetStatePropertyAll(minSize),
        fixedSize: WidgetStatePropertyAll(minSize),
        tapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
      );

  /// Chips (Choice/Filter/Action) también se compactan en desktop.
  static const VisualDensity chipDensity = VisualDensity.standard;
  static const MaterialTapTargetSize chipTapTarget =
      MaterialTapTargetSize.padded;
}
