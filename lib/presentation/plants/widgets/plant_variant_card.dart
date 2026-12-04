import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:cultiva_plus/presentation/plants/models/plant_variant.dart';
import 'package:flutter/material.dart';

/// Tarjeta de una variante del grid del catálogo, con la insignia de hoja
/// pegada a la esquina inferior derecha. Antes era `_TarjetaVariante`.
class PlantVariantCard extends StatelessWidget {
  const PlantVariantCard({super.key, required this.variante});

  /// Datos de la variante a mostrar.
  final PlantVariant variante;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: kSurfaceColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(variante.icono, size: 19, color: kTextColor),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        variante.imagen,
                        height: 84,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          height: 84,
                          color: kSurfaceColor,
                          child: const Icon(
                            Icons.local_florist,
                            color: kPrimaryColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                variante.nombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: kTextColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                variante.precio,
                style: const TextStyle(fontSize: 13, color: kSoftTextColor),
              ),
            ],
          ),
        ),
        // Insignia de hoja: pegada a la esquina inferior derecha de la
        // tarjeta, con la esquina superior izquierda redondeada.
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: 45,
            height: 45,
            decoration: const BoxDecoration(
              color: kLeafColor,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(26),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: const Icon(
              Icons.eco_outlined,
              color: Colors.white,
              size: 26,
            ),
          ),
        ),
      ],
    );
  }
}
