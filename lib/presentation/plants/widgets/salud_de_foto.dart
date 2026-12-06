import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:cultiva_plus/data/services/analisis_vegetacion.dart';
import 'package:flutter/material.dart';

/// ─── Salud del cultivo medida en la foto ──────────────────────────────
///
/// Visión artificial propia: analiza la foto que se acaba de escanear y muestra
/// cobertura verde, índice de vegetación (GLI) y una salud 0-100.
///
/// Si no se puede analizar (web, foto inválida), no ocupa espacio.
class SaludDeFoto extends StatefulWidget {
  const SaludDeFoto({super.key, required this.fotoPath});

  final String fotoPath;

  @override
  State<SaludDeFoto> createState() => _SaludDeFotoState();
}

class _SaludDeFotoState extends State<SaludDeFoto> {
  ResultadoVegetacion? _resultado;
  bool _listo = false;

  @override
  void initState() {
    super.initState();
    _analizar();
  }

  Future<void> _analizar() async {
    final resultado = await AnalizadorVegetacion.analizarArchivo(
      widget.fotoPath,
    );
    if (!mounted) return;
    setState(() {
      _resultado = resultado;
      _listo = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_listo) {
      // Sin spinner: una animación infinita acá hace que `pumpAndSettle`
      // nunca termine en los tests (y no aporta nada al usuario).
      return const Row(
        children: [
          Icon(Icons.hourglass_empty, size: 13, color: kSoftTextColor),
          SizedBox(width: 6),
          Text(
            'Analizando la foto...',
            style: TextStyle(fontSize: 12, color: kSoftTextColor),
          ),
        ],
      );
    }

    final resultado = _resultado;
    if (resultado == null) return const SizedBox.shrink();

    final color = _colorDe(resultado.salud);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kSurfaceColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.eco_rounded, size: 18, color: color),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Salud por foto',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: kTextColor,
                  ),
                ),
              ),
              Text(
                '${resultado.salud}/100',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: resultado.salud / 100,
              minHeight: 6,
              backgroundColor: Colors.white,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${resultado.diagnostico} · ${resultado.porcentajeCobertura} % de '
            'cobertura verde · GLI ${resultado.gli.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.35,
              color: kDarkGreenColor,
            ),
          ),
        ],
      ),
    );
  }

  Color _colorDe(int salud) {
    if (salud >= 70) return kPrimaryColor;
    if (salud >= 45) return kAmberColor;
    return kErrorColor;
  }
}
