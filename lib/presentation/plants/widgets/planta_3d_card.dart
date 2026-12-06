import 'package:cultiva_plus/config/feature_flags.dart';
import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:cultiva_plus/data/models/clima.dart';
import 'package:cultiva_plus/data/services/clima_service.dart';
import 'package:cultiva_plus/presentation/plants/models/planta_3d_spec.dart';
import 'package:cultiva_plus/presentation/plants/widgets/plant_3d_view.dart';
import 'package:flutter/material.dart';

/// Tarjeta que muestra la planta identificada en 3D y, si se pudo consultar,
/// el clima del lugar del usuario: **el clima cambia lo que pasa en la escena**
/// (luz, balanceo de la planta y lluvia o nieve).
///
/// Todo es opcional y no rompe nada: si el clima falla, la planta se dibuja con
/// luz neutra; si el 3D está apagado (tests, web viejo), se ve el aviso.
class Planta3DCard extends StatefulWidget {
  const Planta3DCard({
    super.key,
    required this.spec,
    this.alto = 300,
    this.clima,
    this.servicioClima,
  });

  /// Parámetros del modelo 3D (salen de la identificación + la ficha).
  final Planta3DSpec spec;

  /// Alto del visor 3D.
  final double alto;

  /// Clima ya resuelto por la pantalla (evita la consulta).
  final Clima? clima;

  /// Servicio inyectable: los tests pasan un `ClimaService` con `MockClient`.
  final ClimaService? servicioClima;

  @override
  State<Planta3DCard> createState() => _Planta3DCardState();
}

class _Planta3DCardState extends State<Planta3DCard> {
  ClimaService? _servicioPropio;
  Clima? _clima;
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    _clima = widget.clima;

    // Sin 3D no tiene sentido gastar una consulta de clima (y en
    // `flutter test` no hay que salir a internet).
    if (kEnable3D && widget.clima == null) {
      _pedirClima();
    }
  }

  Future<void> _pedirClima() async {
    if (_cargando) return;
    _cargando = true;

    final servicio = widget.servicioClima ?? (_servicioPropio = ClimaService());
    final clima = await servicio.climaActual();

    if (!mounted) return;
    setState(() {
      _clima = clima;
      _cargando = false;
    });
  }

  @override
  void dispose() {
    // Sólo cerramos el cliente HTTP que creamos nosotros.
    _servicioPropio?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clima = _clima;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: kHeroSurfaceColor,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: _cabecera(clima),
          ),
          const SizedBox(height: 6),
          Plant3DView(spec: widget.spec, clima: clima, alto: widget.alto),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: _efectoDelClima(clima),
          ),
        ],
      ),
    );
  }

  // ─── Cabecera: clima actual ──────────────────────────────────────────
  Widget _cabecera(Clima? clima) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: Icon(_icono(clima), size: 19, color: kPrimaryColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Cómo se ve hoy',
                style: TextStyle(
                  fontSize: 12,
                  color: kSoftTextColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                _resumenClima(clima),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  color: kTextColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        if (_cargando)
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: kPrimaryColor,
            ),
          ),
      ],
    );
  }

  String _resumenClima(Clima? clima) {
    if (clima == null) return 'Luz neutra (sin datos del clima)';

    final grados = clima.temperaturaC.round();
    final lugar = clima.lugar;
    final base = '${clima.etiqueta} · $grados °C';
    return lugar == null ? base : '$base · $lugar';
  }

  IconData _icono(Clima? clima) {
    if (clima == null) return Icons.wb_sunny_outlined;
    if (clima.esDeNoche) return Icons.nightlight_round;

    return switch (clima.condicion) {
      CondicionClima.despejado => Icons.wb_sunny_rounded,
      CondicionClima.parcial => Icons.wb_cloudy_rounded,
      CondicionClima.nublado => Icons.cloud_rounded,
      CondicionClima.niebla => Icons.blur_on,
      CondicionClima.llovizna => Icons.grain,
      CondicionClima.lluvia => Icons.water_drop_rounded,
      CondicionClima.tormenta => Icons.flash_on_rounded,
      CondicionClima.nieve => Icons.ac_unit_rounded,
    };
  }

  /// Explica en una línea qué le está pasando a la planta con ese clima.
  Widget _efectoDelClima(Clima? clima) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.auto_awesome, size: 15, color: kLeafColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _textoEfecto(clima),
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: kDarkGreenColor,
            ),
          ),
        ),
      ],
    );
  }

  String _textoEfecto(Clima? clima) {
    if (clima == null) {
      return 'Modelo generado con primitivas a partir de la planta '
          'identificada. Sin clima no hay lluvia ni viento.';
    }
    if (clima.esDeNoche) {
      return 'De noche la planta descansa: la luz baja y se mece muy poco.';
    }

    return switch (clima.condicion) {
      CondicionClima.despejado =>
        'Sol directo: la luz es cálida y las hojas se estiran hacia arriba.',
      CondicionClima.parcial =>
        'Sol entre nubes: la planta crece parejo, sin estrés.',
      CondicionClima.nublado => 'Cielo cubierto: luz suave y poco movimiento.',
      CondicionClima.niebla => 'La niebla enfría la escena y baja el brillo.',
      CondicionClima.llovizna =>
        'Llovizna: caen gotas finas y la planta se inclina despacio.',
      CondicionClima.lluvia =>
        'Está lloviendo: caen gotas y la planta se mece más.',
      CondicionClima.tormenta =>
        'Tormenta: lluvia densa y la planta se agita de un lado a otro.',
      CondicionClima.nieve =>
        'Nieve: copos lentos, luz fría y la planta casi no se mueve.',
    };
  }
}
