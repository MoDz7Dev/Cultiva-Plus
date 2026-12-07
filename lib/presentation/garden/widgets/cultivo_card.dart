import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/services/motor_crecimiento.dart';
import 'package:cultiva_plus/presentation/plants/models/planta_3d_spec.dart';
import 'package:cultiva_plus/presentation/plants/widgets/plant_3d_view.dart';
import 'package:flutter/material.dart';

/// Tarjeta de un cultivo en "Mi jardín".
///
/// Diseño compacto para que entre todo en pantallas chicas:
///   • miniatura 3D a la izquierda (sin controles de zoom),
///   • nombre, especie, día y fase,
///   • barra del ciclo + agua y salud en una sola línea,
///   • acciones (Regar / +30 días) en un `Wrap` para que nunca desborden.
class CultivoCard extends StatelessWidget {
  const CultivoCard({
    super.key,
    required this.cultivo,
    required this.progreso,
    this.con3D = true,
    this.onEliminar,
    this.onTocar,
    this.onSimular,
    this.onRegar,
  });

  final Cultivo cultivo;
  final ProgresoCultivo progreso;

  /// Apagar el 3D en listas largas (cada escena cuesta GPU).
  final bool con3D;

  final VoidCallback? onEliminar;
  final VoidCallback? onTocar;

  /// Si no es null, muestra "+30 días" (simulación de tiempo).
  final VoidCallback? onSimular;

  /// Si no es null, muestra el botón de regado.
  final VoidCallback? onRegar;

  @override
  Widget build(BuildContext context) {
    final spec = cultivo.spec.conEtapa(progreso.escalaPlanta);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTocar,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _miniatura(spec),
              const SizedBox(width: 10),
              Expanded(child: _datos()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniatura(Planta3DSpec spec) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 88,
        height: 88,
        child: con3D
            ? Plant3DView(
                spec: spec,
                alto: 88,
                mostrarControles: false,
                estres: progreso.estresHidrico,
              )
            : const ColoredBox(
                color: kHeroSurfaceColor,
                child: Center(
                  child: Icon(Icons.local_florist, color: kLeafColor, size: 26),
                ),
              ),
      ),
    );
  }

  Widget _datos() {
    final salud = cultivo.vegetacion?.salud;
    final necesitaRiego = progreso.necesitaRiego;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                cultivo.nombreComun,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: kTextColor,
                ),
              ),
            ),
            if (onEliminar != null)
              Tooltip(
                message: 'Quitar del jardín',
                child: InkWell(
                  onTap: onEliminar,
                  customBorder: const CircleBorder(),
                  child: const Padding(
                    padding: EdgeInsets.all(3),
                    child: Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: kSoftTextColor,
                    ),
                  ),
                ),
              ),
          ],
        ),
        Text(
          cultivo.nombreCientifico,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11,
            fontStyle: FontStyle.italic,
            color: kSoftTextColor,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          '${progreso.dias == 0 ? 'Hoy' : 'Día ${progreso.dias}'} · '
          '${progreso.etiquetaEtapa}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11.5, color: kTextColor),
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progreso.progreso,
            minHeight: 6,
            backgroundColor: kSoftGreenSurface,
            valueColor: const AlwaysStoppedAnimation(kPrimaryColor),
          ),
        ),
        const SizedBox(height: 5),
        // Una sola línea, con Wrap para que nunca desborde.
        Wrap(
          spacing: 10,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${progreso.porcentaje} %',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: kPrimaryColor,
              ),
            ),
            _dato(
              Icons.water_drop_outlined,
              'Agua ${progreso.porcentajeAgua} %',
              necesitaRiego ? kErrorColor : kSoftTextColor,
            ),
            if (salud != null)
              _dato(Icons.eco_rounded, 'Salud $salud', kLeafColor),
            if (progreso.estimado)
              _dato(Icons.hourglass_empty, 'estimado', kSoftTextColor),
          ],
        ),
        if (onRegar != null || onSimular != null) ...[
          const SizedBox(height: 7),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              if (onRegar != null)
                _accion(
                  icono: Icons.water_drop_rounded,
                  texto: necesitaRiego ? 'Regar ya' : 'Regar',
                  color: necesitaRiego ? Colors.white : kPrimaryColor,
                  fondo: necesitaRiego ? kErrorColor : kSoftGreenSurface,
                  onTap: onRegar!,
                ),
              if (onSimular != null)
                _accion(
                  icono: Icons.fast_forward_rounded,
                  texto: '+30 días',
                  color: kPrimaryColor,
                  fondo: kSoftGreenSurface,
                  onTap: onSimular!,
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _dato(IconData icono, String texto, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 11, color: color),
        const SizedBox(width: 3),
        Text(texto, style: TextStyle(fontSize: 10.5, color: color)),
      ],
    );
  }

  Widget _accion({
    required IconData icono,
    required String texto,
    required Color color,
    required Color fondo,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 11, color: color),
            const SizedBox(width: 3),
            Text(
              texto,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
