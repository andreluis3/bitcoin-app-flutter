import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Substitui a tela vermelha de erro do Flutter por um aviso discreto no tema
/// do app. O erro continua sendo registrado no console (FlutterError.onError).
class SafeErrorWidget extends StatelessWidget {
  const SafeErrorWidget({this.details, super.key});

  final FlutterErrorDetails? details;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: appSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: appWarning.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded, color: appWarning),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Não foi possível exibir esta seção agora. '
                'Seus dados continuam salvos; tente atualizar.',
                style: const TextStyle(
                  color: appTextSecondary,
                  fontSize: 13,
                  decoration: TextDecoration.none,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
