/// Detección de entorno sin romper la compilación web.
///
/// `dart:io` no existe en web, así que se usa un export condicional: en web
/// se compila `entorno_web.dart` y en el resto `entorno_nativo.dart`.
/// (Mismo patrón que usa `package:flutter_scene` para sus stubs web.)
library;

export 'entorno_web.dart' if (dart.library.io) 'entorno_nativo.dart';
