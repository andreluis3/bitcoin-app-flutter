import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/anomaly_event.dart';
import '../../../data/models/bitcoin_price.dart';
import '../../history/widgets/ais_style.dart';

class AnomalyFeedTile extends StatelessWidget {
  const AnomalyFeedTile({required this.event, required this.onTap, super.key});

  final AnomalyEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = directionColor(event.direction);

    return Material(
      color: appSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: appBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(directionIcon(event.direction), color: color, size: 32),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.direction.eventLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'BTC ${formatPrice(event.price, currency: MarketCurrency.usd)}',
                      style: const TextStyle(color: appTextSecondary),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Origem: Detector inteligente',
                      style: TextStyle(color: appTextSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatDateTime(event.detectedAt),
                    style: const TextStyle(color: appTextSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  AisBadge(
                    score: event.aisScore,
                    classification: event.classification,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
