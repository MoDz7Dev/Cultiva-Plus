import 'package:cultiva_plus/presentation/common/widgets/buttons/button_common.dart';
import 'package:cultiva_plus/presentation/common/widgets/buttons/button_selection.dart';
import 'package:flutter/material.dart';

/// Barra inferior del escáner: título, chips de tipo de planta
/// (Planta/Hierba/Árbol/Seta) y las acciones galería · disparador · flash.
class ScanCaptureBar extends StatelessWidget {
  const ScanCaptureBar({
    super.key,
    required this.opcionSeleccionada,
    required this.onOpcionSeleccionada,
    required this.onGaleria,
    required this.onTomarFoto,
    required this.onFlash,
    required this.capturando,
    required this.abriendoGaleria,
    required this.flashEncendido,
  });

  /// Índice del chip seleccionado (0 = "Identificar Planta").
  final int opcionSeleccionada;

  /// Avisa qué chip tocó el usuario.
  final ValueChanged<int> onOpcionSeleccionada;

  /// Abre la galería del teléfono.
  final VoidCallback onGaleria;

  /// Dispara la foto.
  final VoidCallback onTomarFoto;

  /// Enciende / apaga la linterna.
  final VoidCallback onFlash;

  /// Hay una captura en curso (deshabilita el disparador).
  final bool capturando;

  /// El selector de fotos está abierto.
  final bool abriendoGaleria;

  /// La linterna está encendida.
  final bool flashEncendido;

  /// Textos de los chips, en el mismo orden que `_organoParaOpcion` de la
  /// pantalla (0 = automático, 1 = hoja, 2 = corteza, 3 = seta).
  static const List<String> opciones = [
    'Identificar Planta',
    'Hierba',
    'Arbol',
    'Seta',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Encuadra tu planta',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 60),
        // -----FILA DE OPCIONES ----
        SizedBox(
          height: 50,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(), // Rebote estilo IOS
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              spacing: 5,
              children: [
                for (var i = 0; i < opciones.length; i++)
                  CustomButtonText(
                    text: opciones[i],
                    isSelected: opcionSeleccionada == i,
                    onPressed: () => onOpcionSeleccionada(i),
                  ),
              ],
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 55,
          children: [
            Column(
              children: [
                CustomButton(
                  icon: Icons.photo_library,
                  // Abre la galeria para escanear una foto guardada.
                  onPressed: onGaleria,
                  sizeIcon: 34,
                  sizeButton: 50,
                  backgroundColor: Colors.transparent,
                  iconColor: Colors.white,
                ),
                const Text(
                  'Fotos',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
            IconButton(
              onPressed: (capturando || abriendoGaleria) ? null : onTomarFoto,
              iconSize: 72,
              icon: capturando
                  ? const SizedBox(
                      width: 70,
                      height: 70,
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : Image.asset('assets/images/photo_lens.png', height: 70),
            ),
            Column(
              children: [
                CustomButton(
                  icon: flashEncendido ? Icons.flash_on : Icons.flash_off,
                  onPressed: onFlash,
                  sizeIcon: 34,
                  sizeButton: 50,
                  backgroundColor: Colors.transparent,
                  // Amarillo mientras la linterna esta encendida.
                  iconColor: flashEncendido
                      ? const Color(0xFFFFD54F)
                      : Colors.white,
                ),
                Text(
                  flashEncendido ? 'Flash ON' : 'Flash',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
