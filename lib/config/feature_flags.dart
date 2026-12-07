import 'package:cultiva_plus/config/entorno.dart';

/// ─── Interruptores de compilación de Cultiva+ ──────────────────────────
///
/// El 3D se puede apagar sin borrar ni una línea de código:
///
///     flutter run --dart-define=ENABLE_3D=false
///
/// Cuándo conviene apagarlo:
///   • `flutter test` (no hay GPU: `SceneView` no puede dibujar).
///   • Un navegador sin WebGL2.
///   • Un dispositivo que falle con Flutter GPU (plan B mientras se investiga).
///
/// Ojo: en Android/iOS el 3D **también** necesita Flutter GPU habilitado
/// (ver `android/app/src/main/AndroidManifest.xml` e `ios/Runner/Info.plist`).
const bool kFlag3D = bool.fromEnvironment('ENABLE_3D', defaultValue: true);

/// `true` cuando hay que dibujar 3D de verdad.
///
/// Es [kFlag3D] menos el entorno de test: los widget tests no tienen GPU,
/// y si montáramos el visor romperían la suite (`flutter test`).
bool get kEnable3D => kFlag3D && !esEntornoDeTest;

/// ─── Modo demostración ────────────────────────────────────────────────
///
/// Habilita tres ayudas pensadas para **exponer en vivo**:
///   • "Cargar jardín de ejemplo" (3 cultivos con edades distintas).
///   • Botón "+30 días" en cada cultivo (simula el paso del tiempo).
///   • Selector de clima en la ficha (sol / lluvia / tormenta / nieve / noche)
///     para que la interacción con la planta se vea aunque no llueva.
///
/// Se puede apagar sin tocar código:
///
///     flutter run --dart-define=DEMO=false
const bool kModoDemo = bool.fromEnvironment('DEMO', defaultValue: true);
