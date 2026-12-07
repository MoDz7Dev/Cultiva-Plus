import 'dart:math' as math;

import 'package:cultiva_plus/config/feature_flags.dart';
import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:cultiva_plus/data/models/clima.dart';
import 'package:cultiva_plus/presentation/plants/models/planta_3d_spec.dart';
import 'package:cultiva_plus/presentation/plants/scene/planta_escena.dart';
import 'package:flutter/material.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// ─── Visor 3D de una planta identificada ──────────────────────────────
///
/// Es el **único** archivo de la app que conoce `flutter_scene`: si el paquete
/// cambia de API (va por la 0.x), se arregla acá y ninguna pantalla se entera.
///
/// El modelo NO se descarga ni se carga de un `.glb`: se genera con primitivas
/// a partir de [spec] (`planta_escena.dart`), y [clima] decide la luz, el
/// balanceo y las partículas.
class Plant3DView extends StatefulWidget {
  const Plant3DView({
    super.key,
    required this.spec,
    this.clima,
    this.alto = 300,
    this.habilitado,
    this.fallback,
    this.regando = false,
    this.estres = 0,
    this.mostrarControles = true,
  });

  /// Parámetros del modelo (porte, altura, hojas, colores...).
  final Planta3DSpec spec;

  /// Clima actual: cambia luz, viento y lluvia/nieve.
  final Clima? clima;

  /// Alto del visor dentro de la ficha.
  final double alto;

  /// Permite apagar el 3D por pantalla o en tests. `null` = usar el flag
  /// global ([kEnable3D]).
  final bool? habilitado;

  /// Qué mostrar si el 3D está apagado (por defecto, un aviso discreto).
  final Widget? fallback;

  /// Mientras es `true`, caen gotas de agua sobre la maceta (regado).
  final bool regando;

  /// Estrés hídrico 0..1: apaga el verde y hace caer las hojas.
  final double estres;

  /// Muestra los botones de zoom (se apagan en miniaturas).
  final bool mostrarControles;

  @override
  State<Plant3DView> createState() => _Plant3DViewState();
}

class _Plant3DViewState extends State<Plant3DView> {
  Scene? _escena;

  /// Órbita y zoom controlados por el usuario.
  ///
  /// Son `ValueNotifier` a propósito: el `cameraBuilder` se evalúa cada frame y
  /// los lee sin reconstruir el árbol (si hiciéramos `setState` en cada
  /// arrastre, se recrearían todos los nodos de la escena).
  final ValueNotifier<double> _azimut = ValueNotifier<double>(0);
  final ValueNotifier<double> _zoom = ValueNotifier<double>(1.0);

  static const double _zoomMin = 0.55;
  static const double _zoomMax = 3.0;

  /// ¿Dibujamos 3D? `habilitado` manda; si es `null`, decide [kEnable3D].
  bool get _activo => widget.habilitado ?? kEnable3D;

  @override
  void initState() {
    super.initState();
    if (_activo) _obtenerEscena();
  }

  @override
  void dispose() {
    _azimut.dispose();
    _zoom.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant Plant3DView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_activo) return;

    // El clima suele llegar DESPUÉS del primer frame (viene de internet):
    // cuando llega, reajustamos la luz sin recrear la escena.
    if (oldWidget.clima != widget.clima) {
      _aplicarClima(_obtenerEscena());
    }
  }

  /// Crea la escena la primera vez. En tests, con el 3D apagado, `Scene()`
  /// nunca se construye y no se toca la GPU.
  Scene _obtenerEscena() {
    final existente = _escena;
    if (existente != null) return existente;

    final nueva = Scene();
    _escena = nueva;
    _aplicarClima(nueva);
    return nueva;
  }

  /// Traduce el clima a luz direccional + intensidad del ambiente.
  void _aplicarClima(Scene escena) {
    final clima = widget.clima;

    vm.Vector3 color;
    double intensidad;
    double ambiente;

    if (clima == null) {
      // Sin datos: luz neutra de estudio.
      color = vm.Vector3(1.00, 0.98, 0.94);
      intensidad = 3.0;
      ambiente = 1.0;
    } else if (clima.esDeNoche) {
      color = vm.Vector3(0.55, 0.68, 1.00);
      intensidad = 0.9;
      ambiente = 0.35;
    } else {
      switch (clima.condicion) {
        case CondicionClima.despejado:
          color = vm.Vector3(1.00, 0.95, 0.82);
          intensidad = 3.6;
          ambiente = 1.15;
        case CondicionClima.parcial:
          color = vm.Vector3(1.00, 0.97, 0.90);
          intensidad = 3.0;
          ambiente = 1.00;
        case CondicionClima.nublado:
          color = vm.Vector3(0.85, 0.88, 0.95);
          intensidad = 1.9;
          ambiente = 0.80;
        case CondicionClima.niebla:
          color = vm.Vector3(0.88, 0.90, 0.95);
          intensidad = 1.5;
          ambiente = 0.70;
        case CondicionClima.llovizna:
        case CondicionClima.lluvia:
          color = vm.Vector3(0.72, 0.80, 0.95);
          intensidad = 1.6;
          ambiente = 0.75;
        case CondicionClima.tormenta:
          color = vm.Vector3(0.60, 0.68, 0.88);
          intensidad = 1.2;
          ambiente = 0.60;
        case CondicionClima.nieve:
          color = vm.Vector3(0.85, 0.92, 1.00);
          intensidad = 2.0;
          ambiente = 0.90;
      }
    }

    escena.directionalLight = DirectionalLight(
      direction: vm.Vector3(-0.55, -1.20, -0.45),
      color: color,
      intensity: intensidad,
      // Sombras suaves: la maceta y el suelo proyectan sobre el terreno.
      castsShadow: true,
      shadowSoftness: 0.12,
    );
    escena.environmentIntensity = ambiente;
  }

  @override
  Widget build(BuildContext context) {
    if (!_activo) {
      return _marco(widget.fallback ?? const _AvisoSin3D());
    }

    return _marco(
      Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              // Arrastre horizontal: gira la planta. Al ser un gesto
              // horizontal, el scroll vertical de la ficha sigue funcionando.
              onHorizontalDragUpdate: (detalle) {
                _azimut.value -= detalle.delta.dx * 0.012;
              },
              // Doble toque: vuelve a la vista original.
              onDoubleTap: () {
                _azimut.value = 0;
                _zoom.value = 1;
              },
              child: SceneView(
                _obtenerEscena(),
                // 30 fps a propósito: las animaciones son lentas y así no
                // gastamos batería dibujando 60 fps para nada.
                maxFrameRate: 30,
                cameraBuilder: _camara,
                loadingBuilder: (context, progress) => const Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: kPrimaryColor,
                    ),
                  ),
                ),
                // Si el dispositivo no puede con Flutter GPU (web sin WebGL2,
                // driver viejo...), mostramos el aviso en vez de una pantalla
                // roja.
                errorBuilder: (context, error, retry) => const _AvisoSin3D(),
                children: nodosDePlanta(
                  widget.spec,
                  clima: widget.clima,
                  regando: widget.regando,
                  // Mientras se riega, las hojas "reviven" en la escena.
                  estres: widget.regando ? 0 : widget.estres,
                  // En la miniatura no dibujamos el suelo (la sombra se ve rara).
                  conSuelo: widget.alto >= 160,
                ),
              ),
            ),
          ),
          // Los controles de zoom sólo tienen sentido en el visor grande.
          if (widget.mostrarControles && widget.alto >= 160)
            Positioned(
              right: 6,
              bottom: 6,
              child: Column(
                children: [
                  _botonZoom(
                    Icons.add_rounded,
                    () => _zoom.value = (_zoom.value * 1.25).clamp(
                      _zoomMin,
                      _zoomMax,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _botonZoom(
                    Icons.remove_rounded,
                    () => _zoom.value = (_zoom.value / 1.25).clamp(
                      _zoomMin,
                      _zoomMax,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// En miniaturas la cámara se acerca lo justo para ver la planta completa.
  double _ajustePorAlto() => widget.alto < 160 ? 1.45 : 1.0;

  /// Botón redondo de zoom sobre el visor.
  Widget _botonZoom(IconData icono, VoidCallback onTap) {
    return IconButton(
      onPressed: onTap,
      tooltip: icono == Icons.add_rounded ? 'Acercar' : 'Alejar',
      icon: Icon(icono, size: 16, color: kDarkGreenColor),
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.85),
        minimumSize: const Size(30, 30),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }

  /// Cámara en órbita: gira sola despacio y responde al arrastre del usuario.
  Camera _camara(Duration transcurrido) {
    final t = transcurrido.inMicroseconds / 1e6;
    final alto = widget.spec.altura;
    final centro = vm.Vector3(0, kBaseMaceta + alto * 0.42, 0);
    final radio = (1.70 + alto * 0.95) * _ajustePorAlto() / _zoom.value;

    // Órbita automática muy lenta + el ángulo que eligió el usuario.
    final angulo = _azimut.value + t * 0.09;

    return PerspectiveCamera(
      position:
          centro +
          vm.Vector3(math.sin(angulo) * radio, 0.30, math.cos(angulo) * radio),
      target: centro,
      fovRadiansY: 38 * math.pi / 180,
    );
  }

  Widget _marco(Widget hijo) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(height: widget.alto, width: double.infinity, child: hijo),
    );
  }
}

/// Aviso sobrio cuando no se puede dibujar 3D (web viejo, GPU no disponible).
///
/// Es responsivo a propósito: en una miniatura de 104×104 no entra el texto,
/// así que muestra solo el icono.
class _AvisoSin3D extends StatelessWidget {
  const _AvisoSin3D();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: kHeroSurfaceColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compacto =
              constraints.maxHeight < 110 || constraints.maxWidth < 140;

          return Center(
            child: Padding(
              padding: EdgeInsets.all(compacto ? 6 : 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.view_in_ar_outlined,
                    size: compacto ? 24 : 38,
                    color: kLeafColor,
                  ),
                  if (!compacto) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Vista 3D no disponible',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: kSoftTextColor),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
