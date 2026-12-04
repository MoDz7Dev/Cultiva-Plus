import 'package:cultiva_plus/config/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Diapositiva de presentación del onboarding (diapositivas 1 y 2).
///
/// Estructura: logo arriba, ilustración animada en el centro y texto corto
/// abajo (máximo dos líneas), igual que el onboarding de Placa+.
///
/// Cada vez que la diapositiva pasa a estar activa ([isActive]) se reproduce
/// una entrada escalonada: el logo baja, la ilustración crece y el texto
/// sube, todo con fundido.
class IntroSlide extends StatefulWidget {
  const IntroSlide({
    super.key,
    required this.title,
    required this.subtitle,
    required this.illustration,
    required this.isActive,
    this.accent = kPrimaryColor,
  });

  final String title;
  final String subtitle;
  final Widget illustration;
  final bool isActive;
  final Color accent;

  @override
  State<IntroSlide> createState() => _IntroSlideState();
}

class _IntroSlideState extends State<IntroSlide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrada;

  @override
  void initState() {
    super.initState();
    _entrada = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.isActive) _entrada.forward();
  }

  @override
  void didUpdateWidget(covariant IntroSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      // Al volver a esta página se repite la entrada desde el principio.
      _entrada.forward(from: 0);
    } else if (!widget.isActive && oldWidget.isActive) {
      _entrada.value = 0;
    }
  }

  @override
  void dispose() {
    _entrada.dispose();
    super.dispose();
  }

  /// Tramo de la entrada (de 0 a 1) con curva de salida suave.
  Animation<double> _tramo(double begin, double end) => CurvedAnimation(
    parent: _entrada,
    curve: Interval(begin, end, curve: Curves.easeOutCubic),
  );

  /// Fundido + desplazamiento. [desde] se mide en fracción del tamaño del
  /// hijo (ej.: 0.16 = 16 % de su alto).
  Widget _sube(
    Animation<double> anim,
    Widget child, {
    Offset desde = const Offset(0, 0.16),
  }) {
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween<Offset>(begin: desde, end: Offset.zero).animate(anim),
        child: child,
      ),
    );
  }

  /// Fundido + escala (para la ilustración).
  Widget _agranda(Animation<double> anim, Widget child) {
    return FadeTransition(
      opacity: anim,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.88, end: 1).animate(anim),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _FondoDecorativo(accent: widget.accent),
        Column(
          children: [
            const SizedBox(height: 16),
            _sube(
              _tramo(0.0, 0.40),
              Image.asset('assets/images/cultiva_+.png', height: 38),
              desde: const Offset(0, -0.9),
            ),
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _agranda(_tramo(0.05, 0.70), widget.illustration),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 0, 32, 92),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sube(
                    _tramo(0.30, 0.85),
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E1E1E),
                        height: 1.15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sube(
                    _tramo(0.45, 1.0),
                    Text(
                      widget.subtitle,
                      style: const TextStyle(
                        fontSize: 15.5,
                        color: Color(0xFF757575),
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Círculos suaves de fondo (el mismo tono claro de la app + un halo verde).
class _FondoDecorativo extends StatelessWidget {
  const _FondoDecorativo({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -size.width * 0.28,
            right: -size.width * 0.32,
            child: _circulo(size.width * 0.9, Colors.white.withValues(alpha: 0.75)),
          ),
          Positioned(
            bottom: size.height * 0.10,
            left: -size.width * 0.38,
            child: _circulo(size.width * 0.95, Colors.white.withValues(alpha: 0.55)),
          ),
          Positioned(
            top: size.height * 0.18,
            left: size.width * 0.04,
            child: _circulo(
              size.width * 0.74,
              accent.withValues(alpha: 0.06),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circulo(double diametro, Color color) {
    return Container(
      width: diametro,
      height: diametro,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}
