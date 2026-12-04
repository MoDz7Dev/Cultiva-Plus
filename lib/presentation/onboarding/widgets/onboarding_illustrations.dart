import 'dart:math' as math;

import 'package:cultiva_plus/config/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Ilustraciones animadas del onboarding (diapositivas 1 y 2).
///
/// Cada ilustración se anima en bucle **solo mientras su diapositiva está
/// visible** ([isActive]): al pasar a otra página el `AnimationController`
/// se detiene y deja de consumir CPU.
enum IntroIllustration { scan, care }

// ─── Diapositiva 1 · "Identifica tu planta" ──────────────────────────
/// Visor de cámara con una **flor dibujada que se abre** (florece), la línea
/// de escaneo barriendo la toma y un badge de cámara que late.
class ScanPlantIllustration extends StatefulWidget {
  const ScanPlantIllustration({
    super.key,
    required this.isActive,
    this.accent = kPrimaryColor,
  });

  final bool isActive;
  final Color accent;

  @override
  State<ScanPlantIllustration> createState() => _ScanPlantIllustrationState();
}

class _ScanPlantIllustrationState extends State<ScanPlantIllustration>
    with TickerProviderStateMixin {
  /// Abre la flor una sola vez cada vez que la diapositiva se activa.
  late final AnimationController _florecer;

  /// Movimiento continuo: flotación del visor, barrido y latido del badge.
  late final AnimationController _vaiven;

  @override
  void initState() {
    super.initState();
    _florecer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );
    _vaiven = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    if (widget.isActive) _arrancar();
  }

  void _arrancar() {
    _florecer.forward();
    _vaiven.repeat();
  }

  void _detener() {
    _florecer.stop();
    _vaiven.stop();
  }

  @override
  void didUpdateWidget(covariant ScanPlantIllustration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _florecer.forward(from: 0);
      _vaiven.repeat();
    } else if (!widget.isActive && oldWidget.isActive) {
      _detener();
    }
  }

  @override
  void dispose() {
    _florecer.dispose();
    _vaiven.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;

    return SizedBox(
      width: 280,
      height: 300,
      child: AnimatedBuilder(
        animation: Listenable.merge([_florecer, _vaiven]),
        builder: (context, _) {
          final t = _vaiven.value;
          // Avance lineal del florecer (0 = capullo, 1 = flor abierta).
          // Cada pétalo aplica su propio tramo y rebote dentro del pintor.
          final progreso = _florecer.value;
          // Flotación suave del visor (-7..7 px).
          final flotar = math.sin(t * 2 * math.pi) * 7;
          // La línea da dos barridos por ciclo.
          final barrido = Curves.easeInOut.transform((t * 2) % 1);
          // Latido del badge de cámara.
          final pulso = 1 + 0.07 * math.sin(t * 4 * math.pi);

          return Stack(
            alignment: Alignment.center,
            children: [
              // Halo verde suave detrás del visor.
              Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: 0.18),
                      accent.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              // Visor de cámara (flota suavemente).
              Transform.translate(
                offset: Offset(0, flotar),
                child: Container(
                  // Visor cuadrado: sólo la cabeza del tulipán florece dentro.
                  width: 240,
                  height: 240,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F1B3A2B),
                        blurRadius: 26,
                        offset: Offset(0, 14),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const ColoredBox(color: Color(0xFFEFF6F0)),
                        // Cabeza del tulipán que florece dentro del visor.
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _TulipanCabezaPainter(
                              progreso: progreso,
                              oscilacion: t,
                            ),
                          ),
                        ),
                        // Esquinas del visor.
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _EsquinasPainter(color: accent),
                            ),
                          ),
                        ),
                        // Línea de escaneo que baja y sube.
                        Positioned(
                          left: 12,
                          right: 12,
                          top: 14 + barrido * 196,
                          child: Container(
                            height: 3,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(3),
                              gradient: LinearGradient(
                                colors: [
                                  accent.withValues(alpha: 0.0),
                                  accent.withValues(alpha: 0.9),
                                  accent.withValues(alpha: 0.0),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: accent.withValues(alpha: 0.55),
                                  blurRadius: 10,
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
              // Badge de cámara que late.
              Positioned(
                right: 24,
                bottom: 16,
                child: Transform.scale(
                  scale: pulso,
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.photo_camera_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Dibuja las cuatro esquinas del visor (estilo "enfoque" de cámara).
class _EsquinasPainter extends CustomPainter {
  _EsquinasPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const inset = 14.0;
    const largo = 26.0;

    void esquina(Offset inicio, Offset codo, Offset fin) {
      canvas.drawPath(
        Path()
          ..moveTo(inicio.dx, inicio.dy)
          ..lineTo(codo.dx, codo.dy)
          ..lineTo(fin.dx, fin.dy),
        paint,
      );
    }

    final izquierda = inset;
    final derecha = size.width - inset;
    final arriba = inset;
    final abajo = size.height - inset;

    // Superior izquierda
    esquina(
      Offset(izquierda, arriba + largo),
      Offset(izquierda, arriba),
      Offset(izquierda + largo, arriba),
    );
    // Superior derecha
    esquina(
      Offset(derecha - largo, arriba),
      Offset(derecha, arriba),
      Offset(derecha, arriba + largo),
    );
    // Inferior izquierda
    esquina(
      Offset(izquierda, abajo - largo),
      Offset(izquierda, abajo),
      Offset(izquierda + largo, abajo),
    );
    // Inferior derecha
    esquina(
      Offset(derecha - largo, abajo),
      Offset(derecha, abajo),
      Offset(derecha, abajo - largo),
    );
  }

  @override
  bool shouldRepaint(covariant _EsquinasPainter oldDelegate) =>
      oldDelegate.color != color;
}

// ─── Pintores compartidos ────────────────────────────────────────────

/// Recorta [path] dejando sólo la fracción [fraccion] (0..1) de su longitud.
/// Sirve para "dibujar creciendo" el tallo de la planta.
Path _recortar(Path path, double fraccion) {
  if (fraccion >= 0.999) return path;
  if (fraccion <= 0.001) return Path();

  var total = 0.0;
  for (final metrica in path.computeMetrics()) {
    total += metrica.length;
  }
  var objetivo = total * fraccion;

  final salida = Path();
  for (final metrica in path.computeMetrics()) {
    if (objetivo <= 0) break;
    final tomar = math.min(metrica.length, objetivo);
    salida.addPath(metrica.extractPath(0, tomar), Offset.zero);
    objetivo -= tomar;
  }
  return salida;
}

/// Dibuja una hoja: nace en [anclaje], apunta hacia arriba girada [angulo]
/// radianes y se despliega según [escala] (0 = sin hoja, 1 = completa).
void _hoja(
  Canvas canvas,
  Offset anclaje,
  double angulo,
  double escala,
  double largo,
  Color color,
) {
  if (escala <= 0.02) return;

  final ancho = largo * 0.42;
  final hoja = Path()
    ..moveTo(0, 0)
    ..cubicTo(-ancho, -largo * 0.30, -ancho * 0.75, -largo * 0.95, 0, -largo)
    ..cubicTo(ancho * 0.75, -largo * 0.95, ancho, -largo * 0.30, 0, 0)
    ..close();

  canvas.save();
  canvas.translate(anclaje.dx, anclaje.dy);
  canvas.rotate(angulo);
  canvas.scale(escala);
  canvas.drawPath(
    hoja,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          Color.lerp(color, Colors.black, 0.10)!,
          Color.lerp(color, Colors.white, 0.32)!,
        ],
      ).createShader(Rect.fromLTWH(-ancho, -largo, ancho * 2, largo)),
  );
  canvas.restore();
}

/// Un pétalo de tulipán "gordito": nace en el origen (0,0) y sube hasta
/// [alto] con los costados redondeados y la punta apenas marcada.
Path _petaloTulipan(double ancho, double alto) {
  return Path()
    ..moveTo(0, 0)
    ..cubicTo(
      -ancho * 0.80,
      -alto * 0.16,
      -ancho * 0.84,
      -alto * 0.74,
      -ancho * 0.22,
      -alto * 0.92,
    )
    ..quadraticBezierTo(0, -alto * 1.00, ancho * 0.22, -alto * 0.92)
    ..cubicTo(ancho * 0.84, -alto * 0.74, ancho * 0.80, -alto * 0.16, 0, 0)
    ..close();
}

// ─── Cabeza de tulipán que florece (diapositiva 1) ──────────────────
/// Cabeza de tulipán "gordita" (cinco pétalos en tres capas) que se abre
/// por capas con un pequeño rebote, como una flor real floreciendo.
///
/// [progreso] es el avance lineal del florecer (0 = capullo cerrado,
/// 1 = flor abierta) y [oscilacion] la fase del vaivén continuo (0..1), que
/// hace que la flor "respire" y los pétalos tiemblen ligeramente.
class _TulipanCabezaPainter extends CustomPainter {
  const _TulipanCabezaPainter({
    required this.progreso,
    required this.oscilacion,
  });

  final double progreso;
  final double oscilacion;

  static const Color _petaloClaro = Color(0xFFF48FB1);
  static const Color _petaloMedio = Color(0xFFEC407A);
  static const Color _petaloOscuro = Color(0xFFD81B60);
  static const Color _petaloProfundo = Color(0xFFAD1457);

  /// Progreso local de un pétalo con rebote (se pasa un poco de 1 y vuelve).
  double _tramo(double inicio, double fin) {
    final x = ((progreso - inicio) / (fin - inicio)).clamp(0.0, 1.0);
    return Curves.easeOutBack.transform(x);
  }

  /// Pinta un pétalo: se abre girando hacia fuera y ganando tamaño.
  void _pintarPetalo(
    Canvas canvas,
    Offset base, {
    required double p,
    required double fase,
    required double angulo,
    required double ancho,
    required double alto,
    required Gradient gradiente,
  }) {
    final escalaAncho = (0.55 + 0.45 * p).clamp(0.30, 1.10);
    final escalaAlto = (0.78 + 0.22 * p).clamp(0.50, 1.08);
    // El vaivén hace que cada pétalo tiemble con su propio desfase.
    final giro = angulo * p + 0.024 * math.sin(2 * math.pi * oscilacion + fase);

    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(giro);
    // Se abren "desplegándose" a lo ancho, como un pétalo real.
    canvas.scale(escalaAncho, escalaAlto);
    canvas.drawPath(
      _petaloTulipan(ancho, alto),
      Paint()
        ..shader = gradiente.createShader(
          Rect.fromLTWH(-ancho * 1.15, -alto * 1.06, ancho * 2.3, alto * 1.1),
        ),
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    // El visor es cuadrado: la flor se mide con el lado menor.
    final lado = math.min(size.width, size.height);
    // Base de los pétalos: un poco por debajo del centro del cuadrado.
    final centro = Offset(size.width * 0.5, size.height * 0.80);

    // Respiración del conjunto (para que nunca se vea congelada).
    final respiro = 1 + 0.018 * math.sin(oscilacion * 2 * math.pi);
    final ancho = lado * 0.205 * respiro;
    final alto = lado * 0.60 * respiro;

    // ── Capa trasera: pétalos bajos y abiertos (abren primero) ──
    _pintarPetalo(
      canvas,
      centro,
      p: _tramo(0.00, 0.55),
      fase: 0.0,
      angulo: -0.58,
      ancho: ancho * 0.92,
      alto: alto * 0.78,
      gradiente: const LinearGradient(colors: [_petaloClaro, _petaloMedio]),
    );
    _pintarPetalo(
      canvas,
      centro,
      p: _tramo(0.06, 0.60),
      fase: 2.1,
      angulo: 0.58,
      ancho: ancho * 0.92,
      alto: alto * 0.78,
      gradiente: const LinearGradient(colors: [_petaloMedio, _petaloClaro]),
    );

    // ── Capa intermedia ──
    _pintarPetalo(
      canvas,
      centro,
      p: _tramo(0.20, 0.78),
      fase: 4.0,
      angulo: -0.34,
      ancho: ancho * 0.97,
      alto: alto * 0.90,
      gradiente: const LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [_petaloProfundo, _petaloClaro],
      ),
    );
    _pintarPetalo(
      canvas,
      centro,
      p: _tramo(0.26, 0.82),
      fase: 1.2,
      angulo: 0.34,
      ancho: ancho * 0.97,
      alto: alto * 0.90,
      gradiente: const LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [_petaloProfundo, _petaloClaro],
      ),
    );

    // ── Pétalo frontal: el más grande, con las facetas de la referencia ──
    _pintarPetalo(
      canvas,
      centro,
      p: _tramo(0.36, 0.98),
      fase: 3.0,
      angulo: 0,
      ancho: ancho * 0.86,
      alto: alto,
      gradiente: const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [_petaloClaro, _petaloOscuro, _petaloMedio],
        stops: [0.0, 0.55, 1.0],
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _TulipanCabezaPainter oldDelegate) =>
      oldDelegate.progreso != progreso ||
      oldDelegate.oscilacion != oscilacion;
}

// ─── Diapositiva 2 · "Cuídala con datos" ─────────────────────────────
/// Plantita dibujada que **crece**, meciéndose, con gotas de agua cayendo y
/// tres pastillas flotantes con los datos que da la app (riego, luz, abono).
class CarePlantIllustration extends StatefulWidget {
  const CarePlantIllustration({
    super.key,
    required this.isActive,
    this.accent = kPrimaryColor,
  });

  final bool isActive;
  final Color accent;

  @override
  State<CarePlantIllustration> createState() => _CarePlantIllustrationState();
}

class _CarePlantIllustrationState extends State<CarePlantIllustration>
    with TickerProviderStateMixin {
  /// Hace crecer la plantita una sola vez cada vez que la diapositiva se
  /// activa.
  late final AnimationController _crecer;

  /// Movimiento continuo: vaivén, gotas y pastillas.
  late final AnimationController _vaiven;

  @override
  void initState() {
    super.initState();
    _crecer = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _vaiven = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    if (widget.isActive) {
      _crecer.forward();
      _vaiven.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant CarePlantIllustration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _crecer.forward(from: 0);
      _vaiven.repeat();
    } else if (!widget.isActive && oldWidget.isActive) {
      _crecer.stop();
      _vaiven.stop();
    }
  }

  @override
  void dispose() {
    _crecer.dispose();
    _vaiven.dispose();
    super.dispose();
  }

  /// Una gota que cae: cada una va desfasada un tercio del ciclo.
  Widget _gota(double t, int indice) {
    final progreso = (t + indice / 3) % 1;
    return Positioned(
      left: 116.0 + indice * 28,
      top: -10 + progreso * 116,
      child: Opacity(
        opacity: (1 - progreso).clamp(0.0, 1.0) * 0.9,
        child: Icon(
          Icons.water_drop,
          size: 15,
          color: widget.accent.withValues(alpha: 0.75),
        ),
      ),
    );
  }

  /// Pastilla flotante con su propio desfase de flotación.
  Widget _pastilla({
    required double t,
    required double fase,
    required IconData icono,
    required String etiqueta,
    required double top,
    double? left,
    double? right,
  }) {
    final dy = math.sin((t + fase) * 2 * math.pi) * 5;
    return Positioned(
      top: top + dy,
      left: left,
      right: right,
      child: _PastillaDato(
        icono: icono,
        etiqueta: etiqueta,
        accent: widget.accent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;

    return SizedBox(
      width: 300,
      height: 330,
      child: AnimatedBuilder(
        animation: Listenable.merge([_crecer, _vaiven]),
        builder: (context, _) {
          final t = _vaiven.value;
          // Crecimiento de la plantita (0 = brote, 1 = planta completa).
          final crecimiento = Curves.easeOutCubic.transform(_crecer.value);
          final vaiven = 0.025 * math.sin(t * 2 * math.pi);

          return Stack(
            alignment: Alignment.center,
            children: [
              // Halo verde suave.
              Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: 0.16),
                      accent.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              // Plantita dibujada que crece y se mece (sin imagen).
              // El vaivén va DENTRO del pintor para que la tierra no se mueva.
              Positioned.fill(
                child: CustomPaint(
                  painter: _BrotePainter(
                    crecimiento: crecimiento,
                    accent: accent,
                    balanceo: vaiven,
                  ),
                ),
              ),
              // Gotas de agua.
              for (var i = 0; i < 3; i++) _gota(t, i),
              // Pastillas flotantes con los datos de la app.
              _pastilla(
                t: t,
                fase: 0.0,
                icono: Icons.water_drop_rounded,
                etiqueta: 'Riego',
                top: 6,
                left: 0,
              ),
              _pastilla(
                t: t,
                fase: 0.33,
                icono: Icons.wb_sunny_rounded,
                etiqueta: 'Luz',
                top: 54,
                right: 0,
              ),
              _pastilla(
                t: t,
                fase: 0.66,
                icono: Icons.compost_rounded,
                etiqueta: 'Abono',
                top: 118,
                left: 4,
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─── Plantita que crece (diapositiva 2) ──────────────────────────────
/// Dibuja tierra, un tallo que sube y seis hojas que se despliegan por
/// tramos según [crecimiento] (0 = brote recién salido, 1 = planta completa).
class _BrotePainter extends CustomPainter {
  const _BrotePainter({
    required this.crecimiento,
    required this.accent,
    this.balanceo = 0,
  });

  final double crecimiento;
  final Color accent;

  /// Vaivén de la planta en radianes. La tierra NO se mueve: sólo el tallo y
  /// las hojas giran alrededor de su base.
  final double balanceo;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final base = Offset(w * 0.5, h * 0.94);

    // ── La planta se mece alrededor de su base ──
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(balanceo);
    canvas.translate(-base.dx, -base.dy);

    // ── Tallo ──
    final alto = h * 0.56 * crecimiento;
    final cima = Offset(w * 0.5, base.dy - alto);
    final tallo = Path()
      // Nace dentro del montículo (que se pinta por encima), así el tallo
      // sale de la tierra sin dejar puntas visibles al mecerse.
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(w * 0.468, base.dy - alto * 0.55, cima.dx, cima.dy);
    canvas.drawPath(
      _recortar(tallo, math.min(1, crecimiento * 1.6)),
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.026
        ..strokeCap = StrokeCap.round,
    );

    // ── Hojas: cada par aparece cuando el tallo ya pasó por su altura ──
    double tramo(double desde) => ((crecimiento - desde) / 0.28).clamp(0.0, 1.0);

    final largo = w * 0.20;

    _hoja(canvas, Offset(base.dx, base.dy - alto * 0.34), -1.05,
        tramo(0.30), largo, accent);
    _hoja(canvas, Offset(base.dx, base.dy - alto * 0.50), 1.05,
        tramo(0.40), largo, accent);
    _hoja(canvas, Offset(base.dx, base.dy - alto * 0.74), -0.75,
        tramo(0.58), largo * 0.82, accent);
    _hoja(canvas, Offset(base.dx, base.dy - alto * 0.86), 0.75,
        tramo(0.68), largo * 0.82, accent);
    // Hojas tiernas de la punta.
    _hoja(canvas, cima, -0.32, tramo(0.78), largo * 0.62, accent);
    _hoja(canvas, cima, 0.32, tramo(0.84), largo * 0.62, accent);

    canvas.restore();

    // ── Tierra ──
    // Se dibuja AL FINAL y completa dentro del lienzo: el tallo nace detrás
    // del montículo y la tierra no puede recortarse ni cambiar de tamaño.
    final tierra = Path()
      ..moveTo(w * 0.14, h * 0.97)
      ..quadraticBezierTo(w * 0.5, h * 0.86, w * 0.86, h * 0.97)
      ..quadraticBezierTo(w * 0.5, h * 1.00, w * 0.14, h * 0.97)
      ..close();
    canvas.drawPath(
      tierra,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF6B4426), Color(0xFF3B2513)],
        ).createShader(Rect.fromLTWH(0, h * 0.86, w, h * 0.14)),
    );
  }

  @override
  bool shouldRepaint(covariant _BrotePainter oldDelegate) =>
      oldDelegate.crecimiento != crecimiento ||
      oldDelegate.accent != accent ||
      oldDelegate.balanceo != balanceo;
}

/// Pastilla blanca con icono + etiqueta (Riego / Luz / Abono).
class _PastillaDato extends StatelessWidget {
  const _PastillaDato({
    required this.icono,
    required this.etiqueta,
    required this.accent,
  });

  final IconData icono;
  final String etiqueta;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x141B3A2B),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 14, color: accent),
          const SizedBox(width: 6),
          Text(
            etiqueta,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E1E1E),
            ),
          ),
        ],
      ),
    );
  }
}
