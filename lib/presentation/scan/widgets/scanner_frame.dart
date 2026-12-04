import 'package:flutter/material.dart';

/// Caja del capturador (PNG con las esquinas) + línea del escáner.
///
/// La caja se dibuja siempre; la línea solo aparece cuando [scanning] es
/// `true`, y barre de arriba a abajo siguiendo [lineAnimation] (0 → 1).
class ScannerFrame extends StatelessWidget {
  const ScannerFrame({
    super.key,
    required this.scanning,
    required this.lineAnimation,
  });

  /// Muestra la línea del escáner (solo mientras hay un análisis en curso).
  final bool scanning;

  /// Animación 0..1 de la línea del escáner.
  final Animation<double> lineAnimation;

  /// PNG con las cuatro esquinas de la caja de captura.
  static const String boxImage = 'assets/images/capturador_delgado.png';

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1) Las esquinas de la caja.
        Positioned.fill(child: Image.asset(boxImage, fit: BoxFit.fill)),

        // 2) La linea del escaner, recortada a la caja.
        if (scanning)
          Positioned.fill(
            child: ClipRect(
              child: AnimatedBuilder(
                animation: lineAnimation,
                builder: (context, child) {
                  // 0.0 = arriba · 1.0 = abajo
                  final y = lineAnimation.value;
                  return Align(
                    alignment: Alignment(0, y * 2 - 1),
                    child: child,
                  );
                },
                child: Container(
                  height: 5,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFFFBFCFB).withValues(alpha: 0.0),
                        const Color(0xFFB0F1CB).withValues(alpha: 0.35),
                        const Color(0xFFFDFFFE),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFDFFFE).withValues(alpha: 0.9),
                        blurRadius: 18,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
