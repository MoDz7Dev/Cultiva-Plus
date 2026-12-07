import 'dart:async';

import 'package:cultiva_plus/config/feature_flags.dart';
import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:cultiva_plus/data/models/clima.dart';
import 'package:cultiva_plus/data/services/clima_service.dart';
import 'package:cultiva_plus/presentation/plants/models/planta_3d_spec.dart';
import 'package:cultiva_plus/presentation/plants/widgets/plant_3d_view.dart';
import 'package:flutter/material.dart';

/// Tarjeta que muestra la planta identificada en 3D y, si se pudo consultar,
/// el clima del lugar del usuario: **el clima cambia lo que pasa en la escena**
/// (luz, balanceo, lluvia o nieve).
///
/// En modo demostración agrega controles para simular: escenario de clima,
/// temperatura, viento, etapa de crecimiento y riego.
class Planta3DCard extends StatefulWidget {
  const Planta3DCard({
    super.key,
    required this.spec,
    this.alto = 300,
    this.clima,
    this.servicioClima,
  });

  final Planta3DSpec spec;
  final double alto;

  /// Clima ya resuelto por la pantalla (evita la consulta).
  final Clima? clima;

  /// Servicio inyectable para tests.
  final ClimaService? servicioClima;

  @override
  State<Planta3DCard> createState() => _Planta3DCardState();
}

class _Planta3DCardState extends State<Planta3DCard> {
  ClimaService? _servicioPropio;
  Clima? _clima;
  bool _cargando = false;

  /// Escenario y noche forzados en modo demo (null = clima real).
  CondicionClima? _escenario;
  bool _forzarNoche = false;

  /// Etapa de crecimiento forzada con el slider.
  double? _etapaDemo;

  /// Temperatura y viento elegidos a mano.
  double? _temperaturaDemo;
  double? _vientoDemo;

  /// Mientras es true, caen gotas sobre la maceta.
  bool _regando = false;
  Timer? _timerRiego;

  /// Velocidad del reloj de simulación (0 = pausado).
  double _velocidadTiempo = 0;
  Timer? _timerTiempo;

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
    _timerRiego?.cancel();
    _timerTiempo?.cancel();
    // Sólo cerramos el cliente HTTP que creamos nosotros.
    _servicioPropio?.dispose();
    super.dispose();
  }

  /// Arranca (o cambia) el reloj de simulación.
  ///
  /// A `x1` el ciclo completo tarda ~21 s; `x7` ~3 s y `x30` menos de 1 s.
  /// Se actualiza 5 veces por segundo (no en cada frame) porque cada cambio
  /// de etapa reconstruye la geometría de la planta.
  void _cambiarVelocidad(double velocidad) {
    _timerTiempo?.cancel();
    _timerTiempo = null;

    setState(() {
      _velocidadTiempo = velocidad;
      _etapaDemo ??= widget.spec.etapaCrecimiento;
    });

    if (velocidad <= 0) return;

    _timerTiempo = Timer.periodic(const Duration(milliseconds: 200), (_) {
      final actual = _etapaDemo ?? widget.spec.etapaCrecimiento;
      final nueva = actual + 0.008 * velocidad;

      if (nueva >= 1.0) {
        _timerTiempo?.cancel();
        _timerTiempo = null;
        setState(() {
          _etapaDemo = 1.0;
          _velocidadTiempo = 0;
        });
        return;
      }

      setState(() => _etapaDemo = nueva);
    });
  }

  /// Enciende el riego por unos segundos: cae agua sobre la maceta.
  void _regar() {
    if (_regando) return;
    setState(() => _regando = true);
    _timerRiego?.cancel();
    _timerRiego = Timer(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      setState(() => _regando = false);
    });
  }

  /// Clima que se pinta: el real o el que se arme con los controles.
  Clima? get _climaEfectivo {
    final base = _clima;

    final hayAjustes =
        _escenario != null ||
        _forzarNoche ||
        _temperaturaDemo != null ||
        _vientoDemo != null;
    if (!hayAjustes) return base;

    return Clima(
      condicion: _escenario ?? base?.condicion ?? CondicionClima.despejado,
      temperaturaC: _temperaturaDemo ?? base?.temperaturaC ?? 22,
      vientoKmh:
          _vientoDemo ??
          (_escenario == CondicionClima.tormenta ? 38 : (base?.vientoKmh ?? 8)),
      humedad: base?.humedad ?? 60,
      esDeNoche: _forzarNoche,
      lugar: base?.lugar,
    );
  }

  @override
  Widget build(BuildContext context) {
    final clima = _climaEfectivo;
    final spec = _etapaDemo == null
        ? widget.spec
        : widget.spec.conEtapa(_etapaDemo!);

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
          if (kModoDemo) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: _selectorEscenario(),
            ),
            _sliderEtapa(spec),
            _ajustesSimulacion(clima, spec),
          ],
          const SizedBox(height: 6),
          Plant3DView(
            spec: spec,
            clima: clima,
            alto: widget.alto,
            regando: _regando,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: _efectoDelClima(clima),
          ),
        ],
      ),
    );
  }

  /// Selector de escenario (solo demo): muestra cómo reacciona la planta al
  /// sol, la lluvia, la tormenta, la nieve o la noche.
  Widget _selectorEscenario() {
    final opciones = <(String, CondicionClima?, bool)>[
      ('Real', null, false),
      ('Sol', CondicionClima.despejado, false),
      ('Lluvia', CondicionClima.lluvia, false),
      ('Tormenta', CondicionClima.tormenta, false),
      ('Nieve', CondicionClima.nieve, false),
      ('Noche', CondicionClima.despejado, true),
    ];

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (etiqueta, condicion, noche) in opciones)
          _chipEscenario(etiqueta, condicion, noche),
      ],
    );
  }

  Widget _chipEscenario(
    String etiqueta,
    CondicionClima? condicion,
    bool noche,
  ) {
    final activo = _escenario == condicion && _forzarNoche == noche;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => setState(() {
        _escenario = condicion;
        _forzarNoche = noche;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: activo ? kPrimaryColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          etiqueta,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: activo ? Colors.white : kSoftTextColor,
          ),
        ),
      ),
    );
  }

  /// Slider de crecimiento (solo demo): mueve la etapa del modelo 3D en vivo.
  Widget _sliderEtapa(Planta3DSpec spec) {
    final valor = (_etapaDemo ?? spec.etapaCrecimiento).clamp(0.15, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 10, 0),
      child: Row(
        children: [
          const Icon(Icons.trending_up_rounded, size: 16, color: kPrimaryColor),
          const SizedBox(width: 6),
          Expanded(
            child: Slider(
              value: valor,
              min: 0.15,
              max: 1.0,
              activeColor: kPrimaryColor,
              label: '${(valor * 100).round()} %',
              onChanged: (v) {
                // Si el usuario mueve el slider, se pausa el reloj.
                _timerTiempo?.cancel();
                _timerTiempo = null;
                setState(() {
                  _velocidadTiempo = 0;
                  _etapaDemo = v;
                });
              },
            ),
          ),
          SizedBox(
            width: 38,
            child: Text(
              '${(valor * 100).round()}%',
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: kPrimaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Ajustes manuales de la simulación (solo demo): fase, reloj de tiempo,
  /// temperatura, viento y riego.
  Widget _ajustesSimulacion(Clima? clima, Planta3DSpec spec) {
    final temperatura = (_temperaturaDemo ?? clima?.temperaturaC ?? 22).clamp(
      -5.0,
      45.0,
    );
    final viento = (_vientoDemo ?? clima?.vientoKmh ?? 8).clamp(0.0, 60.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
      child: Column(
        children: [
          // Fase del ciclo de vida + reloj de simulación.
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.timelapse_rounded,
                  size: 14,
                  color: kPrimaryColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Fase: ${spec.etiquetaFase}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: kDarkGreenColor,
                    ),
                  ),
                ),
                for (final velocidad in const [0.0, 1.0, 7.0, 30.0])
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: _chipTiempo(velocidad),
                  ),
              ],
            ),
          ),
          _filaSlider(
            icono: Icons.thermostat_rounded,
            etiqueta: '${temperatura.round()} °C',
            valor: temperatura.toDouble(),
            min: -5,
            max: 45,
            onChanged: (v) => setState(() => _temperaturaDemo = v),
          ),
          _filaSlider(
            icono: Icons.air_rounded,
            etiqueta: '${viento.round()} km/h',
            valor: viento.toDouble(),
            min: 0,
            max: 60,
            onChanged: (v) => setState(() => _vientoDemo = v),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: _regar,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _regando ? kPrimaryColor : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.water_drop_rounded,
                      size: 16,
                      color: _regando ? Colors.white : kPrimaryColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _regando ? 'Regando...' : 'Regar',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _regando ? Colors.white : kPrimaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filaSlider({
    required IconData icono,
    required String etiqueta,
    required double valor,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: [
        Icon(icono, size: 15, color: kPrimaryColor),
        Expanded(
          child: Slider(
            value: valor,
            min: min,
            max: max,
            activeColor: kPrimaryColor,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 62,
          child: Text(
            etiqueta,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: kPrimaryColor,
            ),
          ),
        ),
      ],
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
    if (clima.temperaturaC <= 3) {
      return 'Hace frío: la planta frena su crecimiento y casi no se mueve.';
    }
    if (clima.temperaturaC >= 35) {
      return 'Mucho calor: la planta pierde agua y sus hojas se doblan.';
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

  /// Chip de velocidad del reloj: pausa / x1 / x7 / x30.
  Widget _chipTiempo(double velocidad) {
    final activo = _velocidadTiempo == velocidad;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => _cambiarVelocidad(velocidad),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: activo ? kPrimaryColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: velocidad == 0
            ? Icon(
                Icons.pause_rounded,
                size: 12,
                color: activo ? Colors.white : kSoftTextColor,
              )
            : Text(
                'x${velocidad.toInt()}',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: activo ? Colors.white : kSoftTextColor,
                ),
              ),
      ),
    );
  }
}
