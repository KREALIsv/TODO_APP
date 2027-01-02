import 'package:flutter/material.dart';

import '../../../../global/themes/app_colors.dart';

/// Red "now" indicator across a day/week timeline.
///
/// La etiqueta de minutos vive en [ScheduleTimeGutter] para no tapar tarjetas.
class ScheduleNowLine extends StatelessWidget {
  const ScheduleNowLine({
    super.key,
    required this.top,
  });

  final double top;

  static const color = AppColors.error;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      top: top,
      child: IgnorePointer(
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            Expanded(
              child: Container(height: 2, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pill de minutos restantes, pensada para el margen de horas.
class ScheduleNowRemainingBadge extends StatelessWidget {
  const ScheduleNowRemainingBadge({
    super.key,
    required this.label,
  });

  final String label;

  static const color = AppColors.error;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('schedule-now-remaining'),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 10,
              height: 1.1,
            ),
      ),
    );
  }
}
