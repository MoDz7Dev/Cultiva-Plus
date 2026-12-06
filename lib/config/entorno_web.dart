/// En web no existe `dart:io`.
///
/// Los tests de Flutter corren sobre la VM (no en web), así que si estamos
/// compilando para el navegador nunca estamos en `flutter test`.
bool get esEntornoDeTest => false;
