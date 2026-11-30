import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Emblema do CryptoMega (cérebro roxo com o B), sem o nome.
class AppLogoMark extends StatelessWidget {
  const AppLogoMark({this.size = 44, super.key});

  static const assetPath = 'assets/logo_mark.png';

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        border: Border.all(color: appAccentStart.withValues(alpha: 0.45)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            appAccentStart.withValues(alpha: 0.22),
            appAccentEnd.withValues(alpha: 0.08),
          ],
        ),
      ),
      child: Image.asset(
        assetPath,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        cacheWidth: (size * 3).round(),
        semanticLabel: 'CryptoMega',
        // Se o asset faltar, mostra um ícone em vez de quebrar a tela.
        errorBuilder: (_, _, _) => Icon(
          Icons.currency_bitcoin_rounded,
          color: appAccentStart,
          size: size * 0.6,
        ),
      ),
    );
  }
}
