/// Lectura de archivos sin romper la compilación web.
///
/// Mismo patrón que `config/entorno.dart`: en web se compila el stub (que
/// devuelve `null`) y en Android/iOS/desktop el lector real con `dart:io`.
library;

export 'lector_archivo_stub.dart'
    if (dart.library.io) 'lector_archivo_nativo.dart';
