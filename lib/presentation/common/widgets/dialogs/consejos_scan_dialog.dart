import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:cultiva_plus/presentation/common/widgets/dialogs/entendido_button.dart';
import 'package:flutter/material.dart';

/// Diálogo con los consejos para tomar una buena foto de la planta.
///
/// Se abre desde el botón de información del escáner.
class ConsejosScanDialog extends StatelessWidget {
  const ConsejosScanDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierColor: Colors.black54, // Fondo oscuro semitransparente
      builder: (context) => const ConsejosScanDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Consejos para fotos',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: kDarkGreenColor,
              ),
            ),
            const SizedBox(height: 18),

            // Lista con scroll: evita desbordes en pantallas pequeñas.
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    // Ítem 1
                    _ConsejoItem(
                      icon: Icons.crop_free,
                      title: 'Coloca la planta en el ',
                      highlightText: 'centro',
                      subtitle: ' del marco para obtener mejores resultados.',
                    ),
                    SizedBox(height: 16),

                    // Ítem 2
                    _ConsejoItem(
                      icon: Icons.local_florist_outlined,
                      title: 'Si la planta es demasiado grande, toma una foto de sus ',
                      highlightText: 'hojas o flores',
                      subtitle: '.',
                    ),
                    SizedBox(height: 16),

                    // Ítem 3
                    _ConsejoItem(
                      icon: Icons.wb_sunny_outlined,
                      title: 'Asegúrate de que la planta esté ',
                      highlightText: 'bien iluminada',
                      subtitle: ' y la imagen no esté borrosa.',
                    ),
                    SizedBox(height: 16),

                    // Ítem 4
                    _ConsejoItem(
                      icon: Icons.filter_1_outlined,
                      title: 'Para un reconocimiento más preciso, asegúrate de que la foto muestre ',
                      highlightText: 'una sola planta',
                      subtitle: '.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Botón Entendido / Cerrar
            const EntendidoButton(),
          ],
        ),
      ),
    );
  }
}

/// Renglón de consejo: icono + texto con la palabra clave resaltada.
class _ConsejoItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String highlightText;
  final String subtitle;

  const _ConsejoItem({
    required this.icon,
    required this.title,
    required this.highlightText,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 36, color: kPrimaryColor),
        const SizedBox(width: 16),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 14,
                height: 1.1,
              ),
              children: [
                TextSpan(text: title),
                TextSpan(
                  text: highlightText,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: kDarkGreenColor,
                  ),
                ),
                TextSpan(text: subtitle),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
