import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:cultiva_plus/presentation/plants/widgets/data_pill.dart';
import 'package:flutter/material.dart';

// Recorte de planta con fondo transparente (asset local) usado en la
// tarjeta destacada para que sobresalga por arriba y por la izquierda.
const String _plantaRecorte = 'assets/images/plantita.png';

/// Tarjeta destacada del catálogo: recorte de la planta, nombre y píldoras
/// de datos (temperatura y luz). Antes era `_TarjetaDestacada`.
class FeaturedPlantCard extends StatelessWidget {
  const FeaturedPlantCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 224,
      width: double.infinity,
      decoration: BoxDecoration(
        color: kHeroSurfaceColor,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Información de la planta (lado derecho)
          const Positioned.fill(
            child: Padding(
              padding: EdgeInsets.fromLTRB(215, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Succulent',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: kTextColor,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    "12 day's ago planted",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: kSoftTextColor),
                  ),
                  SizedBox(height: 12),
                  DataPill(
                    icono: Icons.thermostat,
                    colorIcono: kPrimaryColor,
                    titulo: 'Room temp',
                    valor: '24°C',
                  ),
                  SizedBox(height: 8),
                  DataPill(
                    icono: Icons.lightbulb_outline,
                    colorIcono: Color(0xFFF5B301),
                    titulo: 'Room Light',
                    valor: '17%',
                    relleno: false,
                  ),
                ],
              ),
            ),
          ),
          // Recorte de la planta (fondo transparente) que sobresale de la
          // tarjeta por arriba y por la izquierda.
          Positioned(
            left: 6,
            top: -20,
            child: SizedBox(
              width: 184,
              height: 252,
              child: Image.asset(
                _plantaRecorte,
                fit: BoxFit.cover,
                alignment: Alignment.bottomCenter,
                cacheWidth: 550,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
