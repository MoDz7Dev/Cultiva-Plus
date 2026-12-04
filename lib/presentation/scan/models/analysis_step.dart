/// Pasos del analisis que se muestran bajo la caja de captura.
///
/// Vive fuera de `scan_screen.dart` para que los widgets del HUD
/// (`AnalysisProgress`) puedan recibirlo sin depender de la pantalla.
enum PasoAnalisis {
  imagen,
  buscando,
  analizando,
  listo,
} //-> agregar mas si se agrega mas texto
