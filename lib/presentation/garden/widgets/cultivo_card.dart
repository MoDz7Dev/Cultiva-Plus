import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/services/motor_crecimiento.dart';
import 'package:cultiva_plus/presentation/plants/widgets/plant_3d_view.dart';
import 'package:flutter/material.dart';

/// Tarjeta de un cultivo en "Mi jardín": miniatura 3D + avance del ciclo.
///
/// La miniatura usa `spec.conEtapa(progreso.escalaPlanta)`: **la planta crece
/// con el motor agronómico**, no con una animación.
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

  /// Si no es null, muestra "+30 d": adelanta el tiempo para demostrar el
  /// crecimiento sin esperar días reales.
  final VoidCallback? onSimular;

  /// Si no es null, muestra el botón de regado (guarda la fecha del riego).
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
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 104,
                height: 104,
                child: con3D
                    ? Plant3DView(
                        spec: spec,
                        alto: 104,
                        estres: progreso.estresHidrico,
                      )
                    : const ColoredBox(
                        color: kHeroSurfaceColor,
                        child: Center(
                          child: Icon(
                            Icons.local_florist,
                            color: kLeafColor,
                            size: 30,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(child: _datos(context)),
              if (onEliminar != null)
                IconButton(
                  tooltip: 'Quitar del jardín',
                  onPressed: onEliminar,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: kSoftTextColor,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _datos(BuildContext context) {
    final dias = progreso.dias;
    final restantes = progreso.diasRestantes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          cultivo.nombreComun,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: kTextColor,
          ),
        ),
        Text(
          cultivo.nombreCientifico,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11.5,
            fontStyle: FontStyle.italic,
            color: kSoftTextColor,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          dias == 0 ? 'Registrada hoy' : 'Día $dias desde la siembra',
          style: const TextStyle(fontSize: 11.5, color: kTextColor),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progreso.progreso,
            minHeight: 6,
            backgroundColor: kSoftGreenSurface,
            valueColor: const AlwaysStoppedAnimation(kPrimaryColor),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                '${progreso.etiquetaEtapa} · ${progreso.porcentaje} %',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: kDarkGreenColor,
                ),
              ),
            ),
            if (restantes != null && restantes > 0)
              Text(
                '~$restantes d',
                style: const TextStyle(fontSize: 11, color: kSoftTextColor),
              ),
          ],
        ),
        if (progreso.estimado)
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Text(
              'estimado sin clima completo',
              style: TextStyle(fontSize: 10, color: kSoftTextColor),
            ),
          ),
        if (cultivo.vegetacion != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                const Icon(Icons.eco_rounded, size: 12, color: kLeafColor),
                const SizedBox(width: 4),
                Text(
                  'Salud ${cultivo.vegetacion!.salud}/100 · '
                  '${cultivo.vegetacion!.porcentajeCobertura} % verde',
                  style: const TextStyle(fontSize: 10.5, color: kSoftTextColor),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              const Icon(
                Icons.water_drop_outlined,
                size: 12,
                color: kSoftTextColor,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${_textoRiego()} · Agua ${progreso.porcentajeAgua}%',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: progreso.necesitaRiego
                        ? kErrorColor
                        : kSoftTextColor,
                    fontWeight: progreso.necesitaRiego
                        ? FontWeight.w700
                        : FontWeight.normal,
                  ),
                ),
              ),
              if (onRegar != null)
                InkWell(
                  onTap: onRegar,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: progreso.necesitaRiego
                          ? kErrorColor
                          : kSoftGreenSurface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.water_drop_rounded,
                          size: 12,
                          color: progreso.necesitaRiego
                              ? Colors.white
                              : kPrimaryColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          progreso.necesitaRiego ? 'Regar ya' : 'Regar',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: progreso.necesitaRiego
                                ? Colors.white
                                : kPrimaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (onSimular != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(
              spacing: 6,
              children: [
                InkWell(
                  onTap: onSimular,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: kSoftGreenSurface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.fast_forward_rounded,
                          size: 13,
                          color: kPrimaryColor,
                        ),
                        SizedBox(width: 4),
                        Text(
                          '+30 días',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: kPrimaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// Estado del riego, en una línea, para la tarjeta.
  String _textoRiego() {
    final dias = cultivo.diasSinRiego();

    if (dias == null) return 'Sin riego registrado';
    if (dias <= 0) return 'Regada hoy · ${cultivo.riegos} veces';
    if (dias == 1) return 'Regada ayer · ${cultivo.riegos} veces';
    return 'Hace $dias días · ${cultivo.riegos} veces';
  }
}
