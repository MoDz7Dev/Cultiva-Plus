import 'package:flutter/material.dart';

/// Variante de planta del catálogo (`PlantFramesScreen`).
///
/// Antes era la clase privada `_Variante` de la pantalla; vive en `models/`
/// para que la pantalla y la tarjeta compartan el mismo tipo.
class PlantVariant {
  const PlantVariant({
    required this.nombre,
    required this.precio,
    required this.imagen,
    required this.icono,
  });

  /// Nombre comercial mostrado en la tarjeta.
  final String nombre;

  /// Precio ya formateado (ej. `\$150`).
  final String precio;

  /// URL de la foto de la planta.
  final String imagen;

  /// Icono de necesidad (sol / agua).
  final IconData icono;
}
