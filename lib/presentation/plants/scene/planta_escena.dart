import 'dart:math' as math;

import 'package:cultiva_plus/data/models/clima.dart';
import 'package:cultiva_plus/data/services/simulacion_campo.dart';
import 'package:cultiva_plus/presentation/plants/models/perfil_cultivo.dart';
import 'package:cultiva_plus/presentation/plants/models/planta_3d_spec.dart';
import 'package:flutter/material.dart' hide Material;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// Altura (en unidades de escena) de la boca de la maceta: ahí nace el tallo.
const double kBaseMaceta = 0.36;

/// Construye el árbol de nodos 3D de una planta usando **solo primitivas**.
///
/// No carga ningún `.glb` ni descarga modelos: el "modelo simple" se genera en
/// runtime a partir de [spec], así que sirve para cualquier especie que
/// devuelva la API. El [clima] cambia tres cosas: la luz (en la vista), el
/// balanceo por viento y las partículas de lluvia/nieve.
List<Widget> nodosDePlanta(
  Planta3DSpec spec, {
  Clima? clima,
  bool regando = false,
  double estres = 0,
  bool conSuelo = true,
}) {
  final materialMaceta = _pbr(const Color(0xFFB5623C), rough: 0.92);
  final materialTierra = _pbr(const Color(0xFF4A3728), rough: 1.0);
  final materialTallo = _pbr(spec.colorTallo, rough: 0.85);
  // El color de la hoja cambia con la fase y se apaga con el estrés hídrico.
  final colorHoja =
      Color.lerp(
        spec.colorHojaEnFase,
        const Color(0xFFBDB76B),
        0.35 * estres.clamp(0.0, 1.0),
      ) ??
      spec.colorHojaEnFase;
  final materialHoja = _pbr(colorHoja, rough: 0.70);
  final materialFlor = UnlitMaterial()..baseColorFactor = _rgba(spec.colorFlor);
  final materialFruto = _pbr(spec.colorFrutoEnFase, rough: 0.45);

  final alto = spec.altura;

  // La forma la decide el perfil del cultivo (cereal, hoja verde, árbol...).
  final perfil = spec.perfil;

  // Geometrías compartidas: se crean UNA vez y las reusan todos los nodos
  // (misma identidad => un solo buffer en GPU).
  final geoHoja = SphereGeometry(radius: 0.17, segments: 14, rings: 8);
  final geoFlor = SphereGeometry(radius: 0.055, segments: 10, rings: 6);
  final geoFruto = SphereGeometry(radius: 0.075, segments: 12, rings: 8);

  return [
    // ── Suelo: disco amplio que recibe la sombra (sensación de campo) ──
    // En miniaturas se omite: la mancha de la sombra se ve rara en 88 px.
    if (conSuelo)
      SceneNode(
        name: 'suelo',
        children: [
          SceneMesh(
            geometry: DiscGeometry(radius: 1.7, segments: 48),
            material: _pbr(const Color(0xFFBCCBB8), rough: 1.0),
          ),
        ],
      ),

    // ── Maceta: sólo si el cultivo va en maceta (caña y palma no) ─────
    if (!perfil.sinMaceta)
      SceneNode(
        name: 'maceta',
        children: [
          SceneNode(
            position: vm.Vector3(0, kBaseMaceta / 2, 0),
            children: [
              SceneMesh(
                geometry: CylinderGeometry(
                  bottomRadius: 0.30,
                  topRadius: 0.38,
                  height: kBaseMaceta,
                  radialSegments: 24,
                ),
                material: materialMaceta,
              ),
            ],
          ),
          // Labio de la maceta: un cilindro ancho y bajo que le da el canto.
          // (Antes era un toro, pero se veía como el asa de una canasta.)
          SceneNode(
            position: vm.Vector3(0, kBaseMaceta - 0.012, 0),
            children: [
              SceneMesh(
                geometry: CylinderGeometry(
                  bottomRadius: 0.402,
                  topRadius: 0.402,
                  height: 0.05,
                  radialSegments: 28,
                ),
                material: materialMaceta,
              ),
            ],
          ),
          // Tierra: un disco con un poco de grosor (así la luz lo sombrea bien).
          SceneNode(
            position: vm.Vector3(0, kBaseMaceta - 0.015, 0),
            children: [
              SceneMesh(
                geometry: CylinderGeometry(
                  bottomRadius: 0.345,
                  topRadius: 0.345,
                  height: 0.03,
                  radialSegments: 24,
                ),
                material: materialTierra,
              ),
            ],
          ),
          ..._piedritas(radio: 0.28, cantidad: 3),
        ],
      ),

    // ── La planta: crece al aparecer y se mece con el viento ───────────
    SceneNode(
      name: 'planta',
      position: vm.Vector3(0, perfil.sinMaceta ? 0.0 : kBaseMaceta, 0),
      components: [
        ComponenteCrecimiento(escalaFinal: 1.0),
        ComponenteBalanceo(
          fuerzaViento: clima?.fuerzaViento ?? 0.15,
          hayTormenta: clima?.condicion == CondicionClima.tormenta,
        ),
      ],
      children: [
        // Tallos: la caña crece en matas (varios tallos por planta).
        ..._tallos(spec: spec, alto: alto, material: materialTallo),
        // Ramas: arbustos, árboles y cítricos (les da volumen y "copa").
        ..._ramas(perfil: perfil, alto: alto, material: materialTallo),
        if (perfil.sinHojas)
          // Cactus: no tiene hojas, se dibuja el cuerpo con espinas.
          ..._espinas(alto: alto, grosor: perfil.grosorTallo)
        else
          ..._hojas(
            spec: spec,
            alto: alto,
            geometria: geoHoja,
            material: materialHoja,
            viento: clima?.fuerzaViento ?? 0.15,
            estres: estres,
          ),
        // Ciclo de vida: la flor aparece en floración y se convierte en fruto
        // en la fructificación. Fuera de esas fases no se dibujan.
        if (spec.tieneFlores)
          ..._flores(
            spec: spec,
            alto: alto,
            geometria: geoFlor,
            material: materialFlor,
          ),
        // Frutos: aéreos en la punta... o bajo tierra si es tubérculo.
        if (spec.tieneFrutos && !perfil.frutoSubterraneo)
          ..._frutos(
            spec: spec,
            alto: alto,
            geometria: geoFruto,
            material: materialFruto,
          ),
        if (spec.tieneFrutos && perfil.frutoSubterraneo)
          ..._tuberculos(spec: spec, material: materialFruto),
      ],
    ),

    ..._particulasDelClima(clima),
    if (regando) ..._gotasDeRiego(),
  ];
}

/// Ramas laterales para arbustos, árboles y cítricos (dan "copa").
List<Widget> _ramas({
  required PerfilCultivo perfil,
  required double alto,
  required Material material,
}) {
  final cantidad = switch (perfil) {
    PerfilCultivo.arbol => 4,
    PerfilCultivo.citrico => 4,
    PerfilCultivo.arbusto => 3,
    _ => 0,
  };
  if (cantidad == 0) return const [];

  final esArbol =
      perfil == PerfilCultivo.arbol || perfil == PerfilCultivo.citrico;
  final esCitrico = perfil == PerfilCultivo.citrico;
  // Los cítricos abren la copa: ramas más largas y más horizontales.
  final largo = alto * (esArbol ? 0.60 : 0.42) * perfil.copa;
  final desde = alto * (esArbol ? 0.50 : 0.55);

  return [
    for (var i = 0; i < cantidad; i++)
      _rama(
        angulo: i * 2 * math.pi / cantidad + 0.5,
        altura: desde + i * alto * 0.07,
        largo: largo * (1 - i * 0.12),
        apertura: esCitrico ? 1.20 : 0.95,
        material: material,
      ),
  ];
}

Widget _rama({
  required double angulo,
  required double altura,
  required double largo,
  required Material material,
  double apertura = 0.95,
}) {
  return SceneNode(
    position: vm.Vector3(0, altura, 0),
    rotation:
        vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), -angulo) *
        vm.Quaternion.axisAngle(vm.Vector3(0, 0, 1), apertura),
    children: [
      SceneNode(
        position: vm.Vector3(0, largo / 2, 0),
        children: [
          SceneMesh(
            geometry: CylinderGeometry(
              bottomRadius: 0.017,
              topRadius: 0.007,
              height: largo,
              radialSegments: 8,
            ),
            material: material,
          ),
        ],
      ),
    ],
  );
}

/// Piedritas decorativas sobre la tierra o el suelo de la parcela.
List<Widget> _piedritas({required double radio, int cantidad = 4}) {
  final material = _pbr(const Color(0xFF9C9C90), rough: 0.95);
  final geometria = SphereGeometry(radius: 0.06, segments: 8, rings: 6);
  final azar = math.Random(11);

  return [
    for (var i = 0; i < cantidad; i++)
      SceneNode(
        position: vm.Vector3(
          (azar.nextDouble() - 0.5) * radio * 2,
          0.02,
          (azar.nextDouble() - 0.5) * radio * 2,
        ),
        scale: vm.Vector3(1.3, 0.5, 1.0),
        children: [SceneMesh(geometry: geometria, material: material)],
      ),
  ];
}

/// Tallos de la planta: uno solo... o varios en mata (caña de azúcar).
List<Widget> _tallos({
  required Planta3DSpec spec,
  required double alto,
  required Material material,
}) {
  final perfil = spec.perfil;
  final cantidad = perfil.tallos.clamp(1, 6);
  final grosor = perfil.grosorTallo;
  // La caña crece en matas: los tallos salen separados en círculo.
  final separacion = cantidad == 1 ? 0.0 : 0.15;

  return [
    for (var i = 0; i < cantidad; i++)
      SceneNode(
        position: vm.Vector3(
          math.cos(i * 2 * math.pi / cantidad) * separacion,
          alto / 2,
          math.sin(i * 2 * math.pi / cantidad) * separacion,
        ),
        children: [
          SceneMesh(
            geometry: CylinderGeometry(
              bottomRadius: 0.05 * grosor,
              topRadius: 0.024 * grosor,
              height: alto,
              radialSegments: 14,
            ),
            material: material,
          ),
        ],
      ),
  ];
}

/// Espinas del cactus: puntitos claros en espiral sobre el cuerpo carnoso.
List<Widget> _espinas({required double alto, required double grosor}) {
  final material = _pbr(const Color(0xFFF2F0DC), rough: 0.9);
  final geometria = SphereGeometry(radius: 0.014, segments: 6, rings: 4);
  const total = 28;
  final espinas = <Widget>[];

  for (var i = 0; i < total; i++) {
    final avance = (i + 0.5) / total;
    final angulo = i * 2.399963229728653;
    // El tallo del cactus se afina hacia arriba: la espina sigue ese contorno.
    final radioTallo = (0.05 + (0.024 - 0.05) * avance) * grosor;

    espinas.add(
      SceneNode(
        position: vm.Vector3(
          math.cos(angulo) * radioTallo,
          0.08 + avance * (alto * 0.86),
          math.sin(angulo) * radioTallo,
        ),
        children: [SceneMesh(geometry: geometria, material: material)],
      ),
    );
  }
  return espinas;
}

/// Tubérculos asomando en la tierra (papa, yuca, zanahoria): el fruto va
/// bajo el suelo, no colgando de la planta.
List<Widget> _tuberculos({
  required Planta3DSpec spec,
  required Material material,
}) {
  final geometria = SphereGeometry(radius: 0.11, segments: 12, rings: 8);
  final azar = math.Random(23);
  final total = (spec.numeroFlores + 1).clamp(2, 5);

  return [
    for (var i = 0; i < total; i++)
      SceneNode(
        position: vm.Vector3(
          (azar.nextDouble() - 0.5) * 0.55,
          0.03,
          (azar.nextDouble() - 0.5) * 0.55,
        ),
        // Achatados y anchos, como papas enterradas.
        scale: vm.Vector3(1.3, 0.75, 1.0),
        children: [SceneMesh(geometry: geometria, material: material)],
      ),
  ];
}

List<Widget> _hojas({
  required Planta3DSpec spec,
  required double alto,
  required Geometry geometria,
  required Material material,
  required double viento,
  required double estres,
}) {
  final hojas = <Widget>[];
  final perfil = spec.perfil;
  final total = spec.hojasVisibles;

  for (var i = 0; i < total; i++) {
    final avance = total == 1 ? 0.5 : i / (total - 1);
    final angulo = i * 2.399963229728653; // 137.5°: el reparto de las plantas
    // La palmera concentra todas las hojas en la corona (arriba).
    final esCorona = perfil == PerfilCultivo.palmera;
    final altura = esCorona
        ? alto * (0.80 + avance * 0.18)
        : 0.10 + avance * (alto * 0.90);
    final radio = (0.16 + 0.06 * math.sin(i * 1.7)) * perfil.dispersion;

    hojas.add(
      SceneNode(
        position: vm.Vector3(
          math.cos(angulo) * radio,
          altura,
          math.sin(angulo) * radio,
        ),
        // Giro (Y) para orientar la hoja hacia afuera...
        rotation: vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), -angulo),
        // Viento por segmentos: cada hoja oscila con su fase y la amplitud
        // crece con la altura, así la planta se flexiona y no se mueve rígida.
        components: [
          ComponenteBalanceoHoja(
            amplitud: 0.04 + 0.10 * avance * (0.5 + viento),
            fase: i * 0.9,
            velocidad: 1.0 + viento * 2.2,
          ),
        ],
        children: [
          // ...e inclinación (Z) según el perfil (cereal colgante vs hoja verde).
          // Con estrés hídrico las hojas se caen hacia abajo.
          SceneNode(
            rotation: vm.Quaternion.axisAngle(
              vm.Vector3(0, 0, 1),
              perfil.anguloHoja + 0.7 * estres.clamp(0.0, 1.0),
            ),
            // Esfera "aplastada" = hoja, con ancho/largo del perfil.
            scale: vm.Vector3(perfil.anchoHoja, 0.22, perfil.largoHoja),
            children: [SceneMesh(geometry: geometria, material: material)],
          ),
        ],
      ),
    );
  }
  return hojas;
}

/// Flores/frutos en la punta del tallo.
List<Widget> _flores({
  required Planta3DSpec spec,
  required double alto,
  required Geometry geometria,
  required Material material,
}) {
  return [
    for (var j = 0; j < spec.numeroFlores; j++)
      SceneNode(
        position: vm.Vector3(
          math.cos(j * 2.1) * 0.10,
          alto * 0.97 - j * 0.05,
          math.sin(j * 2.1) * 0.10,
        ),
        children: [
          // Centro de la flor.
          SceneMesh(geometry: geometria, material: material),
          // Pétalos: cinco esferas achatadas alrededor del centro.
          for (var k = 0; k < 5; k++)
            SceneNode(
              position: vm.Vector3(
                math.cos(k * 1.2566) * 0.045,
                0,
                math.sin(k * 1.2566) * 0.045,
              ),
              rotation: vm.Quaternion.axisAngle(
                vm.Vector3(0, 1, 0),
                -k * 1.2566,
              ),
              scale: vm.Vector3(1.8, 0.45, 0.9),
              children: [SceneMesh(geometry: geometria, material: material)],
            ),
        ],
      ),
  ];
}

/// Frutos en la punta del tallo (fase de fructificación).
List<Widget> _frutos({
  required Planta3DSpec spec,
  required double alto,
  required Geometry geometria,
  required Material material,
}) {
  return [
    for (var j = 0; j < spec.numeroFlores; j++)
      SceneNode(
        position: vm.Vector3(
          math.cos(j * 2.1) * 0.13,
          alto * 0.96 - j * 0.07,
          math.sin(j * 2.1) * 0.13,
        ),
        children: [SceneMesh(geometry: geometria, material: material)],
      ),
  ];
}

/// Gotas de lluvia / copos de nieve, según el clima.
List<Widget> _particulasDelClima(Clima? clima) {
  final condicion = clima?.condicion;
  if (condicion == null) return const [];

  final esNieve = condicion == CondicionClima.nieve;
  final esLluvia =
      condicion == CondicionClima.llovizna ||
      condicion == CondicionClima.lluvia ||
      condicion == CondicionClima.tormenta;
  if (!esNieve && !esLluvia) return const [];

  final cantidad = esNieve
      ? 20
      : (condicion == CondicionClima.tormenta ? 44 : 30);

  // `UnlitMaterial`: las gotas no necesitan iluminación (más barato).
  final material = UnlitMaterial()
    ..baseColorFactor = esNieve
        ? vm.Vector4(0.95, 0.97, 1.00, 1.0)
        : vm.Vector4(0.72, 0.86, 1.00, 1.0);

  final geometria = SphereGeometry(
    radius: esNieve ? 0.022 : 0.012,
    segments: 6,
    rings: 4,
  );

  // Semilla fija: la lluvia no "salta" cuando la escena se reconstruye.
  final azar = math.Random(7);

  return [
    for (var i = 0; i < cantidad; i++)
      SceneNode(
        position: vm.Vector3(
          (azar.nextDouble() - 0.5) * 1.7,
          0.6 + azar.nextDouble() * 1.8,
          (azar.nextDouble() - 0.5) * 1.7,
        ),
        components: [
          ComponenteCaida(
            velocidad: esNieve ? 0.30 : 1.50 + azar.nextDouble() * 0.60,
            alturaMaxima: 2.40,
            alturaMinima: 0.02,
            fase: azar.nextDouble() * math.pi * 2,
          ),
        ],
        children: [SceneMesh(geometry: geometria, material: material)],
      ),
  ];
}

/// ─── Parcela de campo: varias plantas en hileras ──────────────────────
///
/// Reutiliza las mismas hojas/flores/frutos del modelo individual, pero sin
/// maceta, sobre un suelo grande y con variación por planta.
List<Widget> nodosDeParcela(
  Planta3DSpec spec, {
  Clima? clima,
  List<PlantaEnParcela> plantas = const [],
}) {
  final viento = clima?.fuerzaViento ?? 0.15;
  final tormenta = clima?.condicion == CondicionClima.tormenta;

  final geoHoja = SphereGeometry(radius: 0.17, segments: 12, rings: 6);
  final geoFlor = SphereGeometry(radius: 0.055, segments: 8, rings: 5);
  final geoFruto = SphereGeometry(radius: 0.075, segments: 10, rings: 6);

  return [
    SceneNode(
      name: 'parcela',
      children: [
        SceneMesh(
          geometry: DiscGeometry(radius: 4.6, segments: 56),
          material: _pbr(const Color(0xFFA9B99F), rough: 1.0),
        ),
      ],
    ),
    for (final planta in plantas)
      _plantaDeParcela(
        spec,
        planta,
        viento: viento,
        tormenta: tormenta,
        geoHoja: geoHoja,
        geoFlor: geoFlor,
        geoFruto: geoFruto,
      ),
    ..._piedritas(radio: 3.6, cantidad: 7),
  ];
}

Widget _plantaDeParcela(
  Planta3DSpec spec,
  PlantaEnParcela planta, {
  required double viento,
  required bool tormenta,
  required Geometry geoHoja,
  required Geometry geoFlor,
  required Geometry geoFruto,
}) {
  final propia = spec.conEtapa(planta.etapa);
  final alto = propia.altura;
  final perfil = propia.perfil;
  final estres = ((1 - planta.salud).clamp(0.0, 1.0)) * 0.7;

  final colorHoja =
      Color.lerp(
        propia.colorHojaEnFase,
        const Color(0xFFBDB76B),
        0.35 * estres,
      ) ??
      propia.colorHojaEnFase;

  final materialTallo = _pbr(propia.colorTallo, rough: 0.85);
  final materialHoja = _pbr(colorHoja, rough: 0.70);
  final materialFlor = UnlitMaterial()
    ..baseColorFactor = _rgba(propia.colorFlor);
  final materialFruto = _pbr(propia.colorFrutoEnFase, rough: 0.45);

  return SceneNode(
    name: 'planta_${planta.fila}_${planta.columna}',
    position: vm.Vector3(planta.x, 0, planta.z),
    components: [
      ComponenteCrecimiento(escalaFinal: 1.0),
      ComponenteBalanceo(fuerzaViento: viento, hayTormenta: tormenta),
    ],
    children: [
      SceneNode(
        position: vm.Vector3(0, alto / 2, 0),
        children: [
          SceneMesh(
            geometry: CylinderGeometry(
              bottomRadius: 0.05 * perfil.grosorTallo,
              topRadius: 0.024 * perfil.grosorTallo,
              height: alto,
              radialSegments: 10,
            ),
            material: materialTallo,
          ),
        ],
      ),
      ..._hojas(
        spec: propia,
        alto: alto,
        geometria: geoHoja,
        material: materialHoja,
        viento: viento,
        estres: estres,
      ),
      if (propia.tieneFlores)
        ..._flores(
          spec: propia,
          alto: alto,
          geometria: geoFlor,
          material: materialFlor,
        ),
      if (propia.tieneFrutos)
        ..._frutos(
          spec: propia,
          alto: alto,
          geometria: geoFruto,
          material: materialFruto,
        ),
    ],
  );
}

/// Gotas del riego: pocas, rápidas y cayendo sobre la maceta.
///
/// Se muestran mientras el usuario mantiene el riego activo (unos segundos),
/// así el gesto de "regar" se ve en la escena.
List<Widget> _gotasDeRiego() {
  final material = UnlitMaterial()
    ..baseColorFactor = vm.Vector4(0.45, 0.75, 1.0, 1.0);
  final geometria = SphereGeometry(radius: 0.016, segments: 6, rings: 4);
  final azar = math.Random(21);

  return [
    for (var i = 0; i < 18; i++)
      SceneNode(
        position: vm.Vector3(
          (azar.nextDouble() - 0.5) * 0.55,
          0.9 + azar.nextDouble() * 0.9,
          (azar.nextDouble() - 0.5) * 0.55,
        ),
        components: [
          ComponenteCaida(
            velocidad: 2.4 + azar.nextDouble() * 0.8,
            alturaMaxima: 1.8,
            alturaMinima: kBaseMaceta,
            fase: azar.nextDouble() * math.pi * 2,
          ),
        ],
        children: [SceneMesh(geometry: geometria, material: material)],
      ),
  ];
}

// ─── Componentes (código que corre en cada frame) ──────────────────────

/// Hace crecer la planta al aparecer: escala de 25 % a [escalaFinal] con un
/// rebote suave al final (`easeOutBack`).
class ComponenteCrecimiento extends Component {
  ComponenteCrecimiento({this.escalaFinal = 0.85, this.duracionSegundos = 1.1});

  final double escalaFinal;
  final double duracionSegundos;

  double _tiempo = 0;
  bool _terminado = false;

  @override
  void update(double deltaSeconds) {
    if (_terminado) return;

    _tiempo += deltaSeconds;
    final avance = (_tiempo / duracionSegundos).clamp(0.0, 1.0);

    const c1 = 1.70158;
    const c3 = c1 + 1;
    final p = avance - 1;
    final curva = 1 + c3 * p * p * p + c1 * p * p;

    // 25 % de arranque + el resto por la curva: nunca arranca en 0 (invisible).
    final escala = escalaFinal * (0.25 + 0.75 * curva);
    node.scale = vm.Vector3.all(escala < 0 ? 0 : escala);

    if (avance >= 1) _terminado = true;
  }
}

/// Mece la planta desde la base. Con viento fuerte (o tormenta) se inclina más
/// y más rápido.
class ComponenteBalanceo extends Component {
  ComponenteBalanceo({this.fuerzaViento = 0.2, this.hayTormenta = false});

  final double fuerzaViento;
  final bool hayTormenta;

  double _tiempo = 0;

  @override
  void update(double deltaSeconds) {
    final viento = fuerzaViento.clamp(0.0, 1.0);
    _tiempo += deltaSeconds;

    final amplitud = 0.02 + viento * 0.12 + (hayTormenta ? 0.05 : 0.0);
    final velocidad = 0.8 + viento * 1.8 + (hayTormenta ? 0.9 : 0.0);
    final angulo = math.sin(_tiempo * velocidad) * amplitud;

    node.rotation = vm.Quaternion.axisAngle(vm.Vector3(0, 0, 1), angulo);
  }
}

/// Balanceo propio de una hoja: oscila sobre su orientación base.
///
/// Es lo que da el "viento por segmentos": las hojas altas se mueven más y con
/// desfase, así la planta se flexiona en vez de girar rígida como un bloque.
class ComponenteBalanceoHoja extends Component {
  ComponenteBalanceoHoja({
    required this.amplitud,
    required this.fase,
    required this.velocidad,
  });

  final double amplitud;
  final double fase;
  final double velocidad;

  vm.Quaternion? _base;
  double _tiempo = 0;

  @override
  void onMount() {
    // Guardamos la orientación original (giro + inclinación de la hoja).
    _base = node.rotation;
  }

  @override
  void update(double deltaSeconds) {
    final base = _base;
    if (base == null) return;

    _tiempo += deltaSeconds;
    final angulo = math.sin(_tiempo * velocidad + fase) * amplitud;
    node.rotation = base * vm.Quaternion.axisAngle(vm.Vector3(0, 0, 1), angulo);
  }
}

/// Hace caer una partícula (gota o copo) y la recicla arriba al tocar el suelo.
class ComponenteCaida extends Component {
  ComponenteCaida({
    required this.velocidad,
    required this.alturaMaxima,
    required this.alturaMinima,
    this.fase = 0,
  });

  final double velocidad;
  final double alturaMaxima;
  final double alturaMinima;
  final double fase;

  double _x = 0;
  double _z = 0;

  @override
  void onMount() {
    final posicion = node.position;
    _x = posicion.x;
    _z = posicion.z;
  }

  @override
  void update(double deltaSeconds) {
    var y = node.position.y - velocidad * deltaSeconds;
    if (y < alturaMinima) y = alturaMaxima;

    // Un pequeño vaivén para que no caigan en línea recta perfecta.
    final vaiven = math.sin(y * 3.0 + fase) * 0.05;
    node.position = vm.Vector3(_x + vaiven, y, _z);
  }
}

// ─── Materiales ────────────────────────────────────────────────────────

vm.Vector4 _rgba(Color color, {double alpha = 1.0}) =>
    vm.Vector4(color.r, color.g, color.b, alpha);

PhysicallyBasedMaterial _pbr(
  Color color, {
  double rough = 0.85,
  double metal = 0.0,
}) {
  return PhysicallyBasedMaterial()
    ..baseColorFactor = _rgba(color)
    ..roughnessFactor = rough
    ..metallicFactor = metal;
}
