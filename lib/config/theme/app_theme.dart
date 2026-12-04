import 'package:flutter/material.dart';

/// Fondo general de la app (blanco verdoso).
const Color kBackgroundColor = Color(0xFFebf2f2);

/// Verde de marca: botones principales, acentos y enlaces.
const Color kPrimaryColor = Color(0xFF21955D);

class AppTheme {
  ThemeData theme() {
    return ThemeData(
      useMaterial3: true,
      // El tema se genera a partir del verde de marca para que los widgets
      // de Material (botones, chips, campos...) combinen con el diseno.
      colorSchemeSeed: kPrimaryColor,
    );
  }
}
