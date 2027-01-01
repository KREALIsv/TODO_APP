import 'package:flutter/material.dart';

import '../../../../global/themes/app_colors.dart';

/// Red "now" indicator across a day/week timeline.
class ScheduleNowLine extends StatelessWidget {
  const ScheduleNowLine({
    super.key,
    required this.top,
    this.remainingLabel,
    this.showBadge = true,
  });

  final double top;
  final String? remainingLabel;
  final bool showBadge;

  static const color = AppColors.error;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      top: top,
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final showLabel = showBadge &&
                remainingLabel != null &&
                remainingLabel!.isNotEmpty &&
                constraints.maxWidth >= 120;
            return Row(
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
                if (showLabel)
                  Flexible(
                    child: Container(
                      margin: const EdgeInsets.only(left: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$remainingLabel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
