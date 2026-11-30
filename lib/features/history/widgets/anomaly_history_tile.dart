import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/anomaly_event.dart';
import 'ais_style.dart';

class AnomalyHistoryTile extends StatelessWidget {
  const AnomalyHistoryTile({
    required this.event,
    required this.onTap,
    super.key,
  });

  final AnomalyEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dirColor = directionColor(event.direction);
    final classColor = classificationColor(event.classification);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 4, color: dirColor),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 74,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  formatDayMonthShort(event.detectedAt),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatTime(event.detectedAt),
                                  style: const TextStyle(
                                    color: appTextSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      directionIcon(event.direction),
                                      color: dirColor,
                                      size: 26,
                                    ),
                                    Flexible(
                                      child: Text(
                                        event.direction.label,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: dirColor,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  event.classification.label,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: classColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AisBadge(
                            score: event.aisScore,
                            classification: event.classification,
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: appTextSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
