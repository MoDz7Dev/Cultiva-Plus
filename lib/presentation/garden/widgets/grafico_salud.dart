import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Mini gráfico de la salud del cultivo a lo largo del tiempo.
///
/// Es un `CustomPainter`: no necesita paquetes de charts ni GPU.
class GraficoSalud extends StatelessWidget {
  const GraficoSalud({super.key, required this.puntos, this.alto = 96});

  /// Serie (fecha, salud 0-100), en orden cronológico.
  final List<(DateTime, double)> puntos;

  final double alto;

  @override
  Widget build(BuildContext context) {
    if (puntos.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Todavía no hay mediciones de salud. Usá "Medir salud" para empezar '
          'la serie.',
          style: TextStyle(fontSize: 11.5, color: kSoftTextColor),
        ),
      );
    }

    if (puntos.length == 1) {
      final salud = puntos.first.$2.round();
      return Row(
        children: [
          Icon(Icons.circle, size: 8, color: _color(salud)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$salud/100 · medí otra vez para ver la tendencia',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: kSoftTextColor),
            ),
          ),
        ],
      );
    }

    return SizedBox(
      height: alto,
      width: double.infinity,
      child: CustomPaint(painter: _PintorSalud(puntos: puntos)),
    );
  }

  static Color _color(int salud) {
    if (salud >= 70) return kPrimaryColor;
    if (salud >= 45) return kAmberColor;
    return kErrorColor;
  }
}

class _PintorSalud extends CustomPainter {
  _PintorSalud({required this.puntos});

  final List<(DateTime, double)> puntos;

  @override
  void paint(Canvas canvas, Size size) {
    if (puntos.length < 2) return;

    final area = Rect.fromLTWH(4, 4, size.width - 8, size.height - 14);

    // Líneas guía (0, 50 y 100).
    final guia = Paint()
      ..color = kSurfaceColor
      ..strokeWidth = 1;
    for (final y in [0.0, 0.5, 1.0]) {
      final dy = area.bottom - area.height * y;
      canvas.drawLine(Offset(area.left, dy), Offset(area.right, dy), guia);
    }

    Offset puntoEn(int i) {
      final x = area.left + area.width * (i / (puntos.length - 1));
      final valor = (puntos[i].$2 / 100).clamp(0.0, 1.0);
      final y = area.bottom - area.height * valor;
      return Offset(x, y);
    }

    final camino = Path()..moveTo(puntoEn(0).dx, puntoEn(0).dy);
    for (var i = 1; i < puntos.length; i++) {
      final p = puntoEn(i);
      camino.lineTo(p.dx, p.dy);
    }

    // Área bajo la curva.
    final relleno = Path.from(camino)
      ..lineTo(area.right, area.bottom)
      ..lineTo(area.left, area.bottom)
      ..close();
    canvas.drawPath(
      relleno,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            kPrimaryColor.withValues(alpha: 0.28),
            kPrimaryColor.withValues(alpha: 0.02),
          ],
        ).createShader(area),
    );

    // Línea.
    canvas.drawPath(
      camino,
      Paint()
        ..color = kPrimaryColor
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Puntos, con el último destacado.
    for (var i = 0; i < puntos.length; i++) {
      final p = puntoEn(i);
      final salud = puntos[i].$2.round();
      final color = salud >= 70
          ? kPrimaryColor
          : (salud >= 45 ? kAmberColor : kErrorColor);

      canvas.drawCircle(
        p,
        i == puntos.length - 1 ? 4.2 : 2.6,
        Paint()..color = color,
      );
      if (i == puntos.length - 1) {
        canvas.drawCircle(
          p,
          4.2,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PintorSalud oldDelegate) =>
      oldDelegate.puntos != puntos;
}
