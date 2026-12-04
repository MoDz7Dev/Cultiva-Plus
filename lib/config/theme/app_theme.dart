import 'package:flutter/material.dart';

import 'app_colors.dart';

/// `AppTheme` reexporta la paleta para que quien ya importaba el tema
/// (`import '.../app_theme.dart'`) siga teniendo acceso a `kPrimaryColor`,
/// `kBackgroundColor`, etc., sin cambiar sus imports.
export 'app_colors.dart';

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
