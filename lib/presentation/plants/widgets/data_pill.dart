import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Píldora con icono + dato, usada dentro de la tarjeta destacada
/// (`FeaturedPlantCard`). Antes era `_PildoraDato`.
class DataPill extends StatelessWidget {
  const DataPill({
    super.key,
    required this.icono,
    required this.colorIcono,
    required this.titulo,
    required this.valor,
    this.relleno = true,
  });

  final IconData icono;
  final Color colorIcono;
  final String titulo;
  final String valor;

  /// `true`  → círculo relleno del color + ícono blanco.
  /// `false` → círculo tenue del color + ícono de color.
  final bool relleno;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: relleno ? colorIcono : colorIcono.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icono,
              color: relleno ? Colors.white : colorIcono,
              size: 15,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 9, color: kSoftTextColor),
                ),
                Text(
                  valor,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: kTextColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
