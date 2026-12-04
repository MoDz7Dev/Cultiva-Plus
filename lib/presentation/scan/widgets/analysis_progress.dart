import 'package:cultiva_plus/presentation/scan/models/analysis_step.dart';
import 'package:flutter/material.dart';

/// Lista de progreso que se muestra bajo la caja de captura mientras se
/// analiza la foto: tres filas con check, spinner o círculo pendiente.
class AnalysisProgress extends StatelessWidget {
  const AnalysisProgress({super.key, required this.paso});

  /// Paso actual del análisis.
  final PasoAnalisis paso;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PasoFila(
          titulo: 'Analizando Imagen',
          completo: paso != PasoAnalisis.imagen,
          activo: paso == PasoAnalisis.imagen,
        ),
        _PasoFila(
          titulo: 'Identificando Planta',
          completo:
              paso == PasoAnalisis.analizando || paso == PasoAnalisis.listo,
          activo: paso == PasoAnalisis.buscando,
        ),
        _PasoFila(
          titulo: 'Analizando planta',
          completo: paso == PasoAnalisis.listo,
          activo: paso == PasoAnalisis.analizando,
        ),
      ],
    );
  }
}

/// Una fila de la lista de progreso.
///   completo  -> check verde
///   activo    -> spinner blanco
///   pendiente -> circulo gris
class _PasoFila extends StatelessWidget {
  const _PasoFila({
    required this.titulo,
    required this.completo,
    required this.activo,
  });

  final String titulo;
  final bool completo;
  final bool activo;

  @override
  Widget build(BuildContext context) {
    final Color colorTexto = completo || activo
        ? Colors.white
        : Colors.white.withValues(alpha: 0.45);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: completo
                ? TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.elasticOut, // rebote de "logrado"
                    builder: (context, v, child) =>
                        Transform.scale(scale: v, child: child),
                    child: const Icon(
                      Icons.check_circle,
                      color: Color(0xFF7CFFB2),
                      size: 22,
                    ),
                  )
                : activo
                ? const CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  )
                : Icon(
                    Icons.circle_outlined,
                    size: 22,
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
          ),
          const SizedBox(width: 10),
          Text(
            titulo,
            style: TextStyle(
              color: colorTexto,
              fontSize: 18,
              fontWeight: completo ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
