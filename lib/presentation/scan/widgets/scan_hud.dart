import 'package:cultiva_plus/presentation/common/widgets/buttons/button_common.dart';
import 'package:cultiva_plus/presentation/common/widgets/cards/cristal_card.dart';
import 'package:flutter/material.dart';

/// HUD del escáner: panel de cristal inferior, botones de volver/información
/// y, opcionalmente, la barra de captura.
///
/// Se oculta/muestra con [animation] (0 = oculto · 1 = visible): se desvanece,
/// baja un 12 % de la pantalla y deja de recibir toques.
class ScanHud extends StatelessWidget {
  const ScanHud({
    super.key,
    required this.animation,
    required this.visible,
    required this.onBack,
    required this.onInfo,
    this.captureBar,
  });

  /// Animación del HUD (0 = oculto · 1 = visible).
  final Animation<double> animation;

  /// Estado actual del HUD (para `IgnorePointer`).
  final bool visible;

  /// Cierra la cámara y vuelve atrás.
  final VoidCallback onBack;

  /// Abre los consejos para tomar la foto.
  final VoidCallback onInfo;

  /// Barra inferior de captura. Null = no se dibuja (cámara sin abrir).
  final Widget? captureBar;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    // Capas de dentro hacia fuera:
    //   AnimatedBuilder -> escucha la animacion
    //   Opacity + Transform.translate -> se desvanece y baja
    //   IgnorePointer -> deja de recibir toques al estar oculto
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = animation.value; // 0 = oculto · 1 = visible
        return Opacity(
          opacity: t,
          child: Transform.translate(
            // El HUD baja un 12% de la pantalla al ocultarse.
            offset: Offset(0, (1 - t) * size.height * 0.12),
            child: child,
          ),
        );
      },
      // El hijo se construye una sola vez y se reutiliza en cada frame.
      child: IgnorePointer(
        // CRITICO: sin esto, con el HUD invisible los botones siguen
        // recibiendo pulsaciones.
        ignoring: !visible,
        child: Stack(
          children: [
            // Panel de cristal difuminado detrás de la barra de captura.
            Positioned(
              bottom: 0,
              left: -30,
              right: -30,
              child: TarjetaCristal(
                child: Container(height: size.height * 0.17),
              ),
            ),
            // Botón de volver, flotando sobre el preview.
            Positioned(
              top: 15,
              left: 10,
              child: SafeArea(
                child: CustomButton(
                  icon: Icons.arrow_back_ios_new,
                  backgroundColor: Colors.transparent,
                  sizeIcon: 25,
                  sizeButton: 55,
                  onPressed: onBack,
                ),
              ),
            ),
            // Botón de información (consejos para fotos).
            Positioned(
              top: 15,
              left: size.width * 0.85,
              child: SafeArea(
                child: CustomButton(
                  icon: Icons.info,
                  backgroundColor: Colors.transparent,
                  sizeIcon: 30,
                  sizeButton: 55,
                  onPressed: onInfo,
                ),
              ),
            ),
            // Barra inferior con el disparador.
            if (captureBar != null)
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: captureBar,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
