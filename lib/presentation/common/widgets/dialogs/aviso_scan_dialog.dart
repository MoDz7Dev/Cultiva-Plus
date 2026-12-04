import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:cultiva_plus/presentation/common/widgets/dialogs/entendido_button.dart';
import 'package:flutter/material.dart';

/// Aviso emergente con el MISMO estilo que [ConsejosScanDialog].
///
/// Se usa para los errores del escaneo: no se pudo conectar con el backend,
/// no se pudo identificar la planta, se agotó la cuota, etc.
class AvisoScanDialog extends StatelessWidget {
  const AvisoScanDialog({
    super.key,
    required this.titulo,
    required this.mensaje,
    this.icono,
  });

  /// Título en verde y negrita (ej. "No se pudo analizar").
  final String titulo;

  /// Cuerpo del aviso. Si trae saltos de línea se alinea a la izquierda
  /// para que las listas con guiones se lean bien.
  final String mensaje;

  /// Icono opcional que se muestra arriba del título.
  final IconData? icono;

  static Future<void> show(
    BuildContext context, {
    required String titulo,
    required String mensaje,
    IconData? icono,
  }) {
    return showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) =>
          AvisoScanDialog(titulo: titulo, mensaje: mensaje, icono: icono),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool multilinea = mensaje.contains('\n');

    final Widget cuerpo = Text(
      mensaje,
      textAlign: multilinea ? TextAlign.start : TextAlign.center,
      style: const TextStyle(color: Colors.black87, fontSize: 14, height: 1.45),
    );

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icono != null) ...[
              Container(
                width: 58,
                height: 58,
                decoration: const BoxDecoration(
                  color: kSoftGreenSurface, // verde muy claro
                  shape: BoxShape.circle,
                ),
                child: Icon(icono, size: 30, color: kPrimaryColor),
              ),
              const SizedBox(height: 16),
            ],
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: kDarkGreenColor, // verde oscuro del tema
              ),
            ),
            const SizedBox(height: 14),
            // Flexible + scroll: evita desbordes con mensajes largos.
            Flexible(
              child: SingleChildScrollView(
                child: multilinea
                    ? SizedBox(width: double.infinity, child: cuerpo)
                    : cuerpo,
              ),
            ),
            const SizedBox(height: 22),
            const EntendidoButton(),
          ],
        ),
      ),
    );
  }
}
