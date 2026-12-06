import 'dart:io' show Platform;

/// `true` cuando el código corre bajo `flutter test` / `dart test`.
///
/// `flutter test` arranca la VM con `FLUTTER_TEST=true` (verificado en
/// Flutter 3.47.5), así que esta es la forma fiable de detectarlo: no hay
/// ninguna API pública de Flutter que lo exponga.
bool get esEntornoDeTest => Platform.environment['FLUTTER_TEST'] == 'true';
