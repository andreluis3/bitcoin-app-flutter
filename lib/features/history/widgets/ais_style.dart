import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../data/models/anomaly_event.dart';

Color classificationColor(AnomalyClassification classification) {
  return switch (classification) {
    AnomalyClassification.normal => appSuccess,
    AnomalyClassification.attention => appWarning,
    AnomalyClassification.strong => appCaution,
    AnomalyClassification.critical => appDanger,
  };
}

Color directionColor(AnomalyDirection direction) {
  return switch (direction) {
    AnomalyDirection.up => appSuccess,
    AnomalyDirection.down => appDanger,
    AnomalyDirection.neutral => appWarning,
  };
}

IconData directionIcon(AnomalyDirection direction) {
  return switch (direction) {
    AnomalyDirection.up => Icons.arrow_drop_up_rounded,
    AnomalyDirection.down => Icons.arrow_drop_down_rounded,
    AnomalyDirection.neutral => Icons.remove_rounded,
  };
}

/// Selo "8/11" colorido pela classificação.
class AisBadge extends StatelessWidget {
  const AisBadge({required this.score, required this.classification, super.key});

  final int score;
  final AnomalyClassification classification;

  @override
  Widget build(BuildContext context) {
    final color = classificationColor(classification);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        '$score/${AisIndicator.maxScore}',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 15,
        ),
      ),
    );
  }
}
