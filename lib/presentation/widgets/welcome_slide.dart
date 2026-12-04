import 'dart:math' as math;

import 'package:cultiva_plus/config/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Portada final del onboarding: la pantalla de bienvenida de Cultiva+
/// (logo, planta y tarjeta blanca con el botón "Escanea").
///
/// Aunque el diseño es el original, la pantalla no es estática:
/// - las ilustraciones entran escalonadas cada vez que la diapositiva pasa a
///   estar visible ([isActive]);
/// - la planta sube desde abajo (como el texto) y luego **queda quieta**;
/// - las hojas blancas del fondo **se mecen y flotan**, y hay un halo verde
///   que respira;
/// - el botón "Escanea" aparece con la tarjeta, sin zoom ni latido.
class WelcomeSlide extends StatefulWidget {
  const WelcomeSlide({
    super.key,
    required this.onScanPressed,
    this.isActive = true,
  });

  final VoidCallback onScanPressed;

  /// true cuando esta diapositiva es la que se está viendo.
  final bool isActive;

  @override
  State<WelcomeSlide> createState() => _WelcomeSlideState();
}

class _WelcomeSlideState extends State<WelcomeSlide>
    with TickerProviderStateMixin {
  /// Entrada de los elementos (una vez por visita).
  late final AnimationController _entrada;

  /// Balanceo continuo (bucle).
  late final AnimationController _flotar;

  @override
  void initState() {
    super.initState();
    _entrada = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _flotar = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5000),
    );
    if (widget.isActive) {
      _entrada.forward();
      _flotar.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant WelcomeSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _entrada.forward(from: 0);
      _flotar.repeat();
    } else if (!widget.isActive && oldWidget.isActive) {
      _entrada.stop();
      _flotar.stop();
    }
  }

  @override
  void dispose() {
    _entrada.dispose();
    _flotar.dispose();
    super.dispose();
  }

  /// Tramo de la entrada (0..1) con curva de salida suave.
  Animation<double> _tramo(double begin, double end) => CurvedAnimation(
    parent: _entrada,
    curve: Interval(begin, end, curve: Curves.easeOutCubic),
  );

  /// Onda senoidal -1..1 a partir del progreso del controlador [t].
  /// [desfase] permite que cada elemento se mueva con un ritmo distinto.
  double _onda(double t, {double desfase = 0}) =>
      math.sin((t + desfase) * 2 * math.pi);

  @override
  Widget build(BuildContext context) {
    // Utilizado para conocer las dimensiones del dispositivo
    final size = MediaQuery.sizeOf(context);

    // Entradas escalonadas: logo → planta → tarjeta.
    final aLogo = _tramo(0.00, 0.55);
    final aPlanta = _tramo(0.15, 0.80);
    final aTarjeta = _tramo(0.30, 1.00);

    return Stack(
      children: [
        //?==== HALO VERDE QUE RESPIRA (fondo de la planta) ====
        Positioned(
          left: -size.width * 0.10,
          bottom: size.height * 0.16,
          child: AnimatedBuilder(
            animation: _flotar,
            builder: (context, _) {
              final escala = 1 + 0.07 * _onda(_flotar.value, desfase: 0.25);
              return Transform.scale(
                scale: escala,
                child: Container(
                  width: size.width * 0.95,
                  height: size.width * 0.95,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        kPrimaryColor.withValues(alpha: 0.10),
                        kPrimaryColor.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        //?==== HOJAS DECORATIVAS BLANCAS ====
        Positioned(
          bottom: size.height * 0.20,
          left: -14,
          child: AnimatedBuilder(
            animation: _flotar,
            builder: (context, child) {
              // Las hojas blancas se mecen y flotan (antes lo hacía la planta).
              final flotar = 6 * _onda(_flotar.value);
              final vaiven = 0.013 * _onda(_flotar.value, desfase: 0.1);
              return Transform.translate(
                offset: Offset(0, flotar),
                child: Transform.rotate(
                  angle: 0.25 + vaiven,
                  alignment: Alignment.bottomCenter,
                  child: child,
                ),
              );
            },
            child: Image.asset(
              'assets/images/plantita_verde.png',
              width: size.width,
              color: Colors.white,
            ),
          ),
        ),
        //?==== LOGO ====
        Positioned(
          top: 20,
          left: 30,
          child: FadeTransition(
            opacity: aLogo,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -0.20),
                end: Offset.zero,
              ).animate(aLogo),
              child: Image.asset(
                'assets/images/cultiva_+.png',
                width: size.width * 0.85,
              ),
            ),
          ),
        ),
        //?==== TARJETA INFERIOR ====
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: FadeTransition(
            opacity: aTarjeta,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.20),
                end: Offset.zero,
              ).animate(aTarjeta),
              child: Container(
                height: size.height * 0.36,
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 28,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(40),
                    topRight: Radius.circular(40),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x141B3A2B),
                      blurRadius: 24,
                      offset: Offset(0, -8),
                    ),
                  ],
                ),
                child: FittedBox(
                  // En pantallas muy bajas la tarjeta se queda sin alto: se
                  // reduce la escala en vez de desbordar (en un teléfono
                  // normal el factor es 1 y se ve igual que el diseño).
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    width: size.width - 56,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        const Text(
                          'Cuidar ¡Nunca fue tan fácil!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Olvídate de adivinar cuándo regar o abonar. Analiza las necesidades de cada una de tus plantas para cuidarlas.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 20),
                        //Boton Escanea (aparece con la tarjeta, sin zoom)
                        SizedBox(
                          width: size.width * 0.44,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: widget.onScanPressed,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                              backgroundColor: kPrimaryColor,
                            ),
                            // FittedBox: si el texto crece (fuente del sistema
                            // muy grande) se reduce en vez de desbordar.
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                spacing: 18,
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.photo_camera,
                                    size: 25,
                                    color: Colors.white,
                                  ),
                                  Text(
                                    'Escanea',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        //?==== PLANTA (sube desde abajo, como el texto; luego queda quieta) ====
        // Va DESPUÉS de la tarjeta para dibujarse por encima de ella, igual
        // que en el diseño original (la tierra queda sobre la tarjeta).
        Positioned(
          left: -size.width * 0.16,
          bottom: size.height * 0.22,
          child: FadeTransition(
            opacity: aPlanta,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.14),
                end: Offset.zero,
              ).animate(aPlanta),
              child: Image.asset(
                'assets/images/plantita.png',
                height: size.width * 1.30,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
