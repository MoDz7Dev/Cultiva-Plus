import 'dart:math' as math;

import 'package:cultiva_plus/config/feature_flags.dart';
import 'package:cultiva_plus/config/theme/app_colors.dart';
import 'package:cultiva_plus/data/models/clima.dart';
import 'package:cultiva_plus/data/services/simulacion_campo.dart';
import 'package:cultiva_plus/presentation/plants/models/planta_3d_spec.dart';
import 'package:cultiva_plus/presentation/plants/scene/planta_escena.dart';
import 'package:flutter/material.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// Vista 3D de una **parcela**: varias plantas en hileras sobre el suelo.
///
/// Comparte el modelo de la planta individual (`nodosDeParcela`), así el campo
/// se ve coherente con la ficha.
class ParcelaView extends StatefulWidget {
  const ParcelaView({
    super.key,
    required this.spec,
    required this.plantas,
    this.clima,
    this.alto = 320,
    this.habilitado,
    this.fallback,
  });

  final Planta3DSpec spec;
  final List<PlantaEnParcela> plantas;
  final Clima? clima;
  final double alto;
  final bool? habilitado;
  final Widget? fallback;

  @override
  State<ParcelaView> createState() => _ParcelaViewState();
}

class _ParcelaViewState extends State<ParcelaView> {
  final ValueNotifier<double> _azimut = ValueNotifier<double>(0.6);

  bool get _activo => widget.habilitado ?? kEnable3D;

  @override
  void dispose() {
    _azimut.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_activo) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: widget.alto,
          width: double.infinity,
          child: widget.fallback ?? const _ParcelaSin3D(),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: widget.alto,
        width: double.infinity,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragUpdate: (detalle) {
            _azimut.value -= detalle.delta.dx * 0.010;
          },
          child: SceneView(
            _escena(),
            maxFrameRate: 30,
            cameraBuilder: _camara,
            loadingBuilder: (context, progress) => const Center(
              child: SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: kPrimaryColor,
                ),
              ),
            ),
            errorBuilder: (context, error, retry) => const _ParcelaSin3D(),
            children: nodosDeParcela(
              widget.spec,
              clima: widget.clima,
              plantas: widget.plantas,
            ),
          ),
        ),
      ),
    );
  }

  Scene? _cache;

  Scene _escena() {
    final existente = _cache;
    if (existente != null) return existente;

    final nueva = Scene();
    _cache = nueva;
    nueva.environmentIntensity = 1.0;
    return nueva;
  }

  Camera _camara(Duration transcurrido) {
    final t = transcurrido.inMicroseconds / 1e6;
    final angulo = _azimut.value + t * 0.06;
    final centro = vm.Vector3(0, 0.35, 0);
    const radio = 4.6;

    return PerspectiveCamera(
      position:
          centro +
          vm.Vector3(math.sin(angulo) * radio, 2.9, math.cos(angulo) * radio),
      target: centro,
      fovRadiansY: 40 * math.pi / 180,
    );
  }
}

class _ParcelaSin3D extends StatelessWidget {
  const _ParcelaSin3D();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: kHeroSurfaceColor,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.landscape_outlined, size: 34, color: kLeafColor),
            SizedBox(height: 6),
            Text(
              'Vista 3D no disponible',
              style: TextStyle(fontSize: 12, color: kSoftTextColor),
            ),
          ],
        ),
      ),
    );
  }
}
