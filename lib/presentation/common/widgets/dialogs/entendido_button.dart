import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Botón verde de ancho completo que cierra un diálogo.
///
/// Lo comparten [ConsejosScanDialog] y [AvisoScanDialog] (antes era el widget
/// privado `_BotonEntendido` dentro de `dialog_emergent.dart`).
class EntendidoButton extends StatelessWidget {
  const EntendidoButton({super.key, this.text = 'Entendido'});

  /// Texto del botón.
  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: kPrimaryColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(
          text,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
    );
  }
}
