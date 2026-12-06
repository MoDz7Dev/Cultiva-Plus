import 'dart:io';

import 'package:cultiva_plus/config/theme/app_theme.dart';
import 'package:cultiva_plus/data/models/cultivo.dart';
import 'package:cultiva_plus/data/models/plant_identification.dart';
import 'package:cultiva_plus/data/services/cultivo_repositorio.dart';
import 'package:cultiva_plus/data/services/analisis_vegetacion.dart';
import 'package:cultiva_plus/presentation/plants/models/planta_3d_spec.dart';
import 'package:cultiva_plus/presentation/plants/widgets/planta_3d_card.dart';
import 'package:cultiva_plus/presentation/plants/widgets/salud_de_foto.dart';
import 'package:flutter/material.dart';

/// Pantalla que muestra el resultado de una identificación.
///
/// Se abre desde `ScanScreen` cuando el backend ya respondió con la especie
/// (Pl@ntNet) y, si existe, con su ficha botánica (Trefle).
class PlantResultScreen extends StatelessWidget {
  const PlantResultScreen({
    super.key,
    required this.fotoPath,
    required this.identificacion,
    this.detalle,
    this.repositorio,
  });

  /// Ruta local de la foto que se acaba de escanear.
  final String fotoPath;

  /// Resultado de Pl@ntNet (a través del backend).
  final IdentificacionPlanta identificacion;

  /// Ficha de Trefle (puede ser null si la especie no está en su catálogo).
  final DetallePlanta? detalle;

  /// Repositorio del jardín. Inyectable en tests; por defecto, prefs.
  final CultivoRepositorio? repositorio;

  // ── Paleta de marca ──
  // Los valores viven en `config/theme/app_colors.dart`; estos alias solo
  // mantienen legibles los nombres cortos que ya usa toda la pantalla.
  static const Color _verde = kPrimaryColor;
  static const Color _texto = kTextColor;
  static const Color _textoSuave = kSoftTextColor;
  static const Color _fondoSuave = kSurfaceColor;
  static const Color _ambar = kAmberColor; // coincidencia media
  static const Color _rojo = kErrorColor; // coincidencia baja

  /// Color de la insignia según la confianza:
  ///   ≥ 55 % verde · ≥ 25 % ámbar · por debajo rojo.
  static Color _colorCoincidencia(int porcentaje) {
    if (porcentaje >= 55) return _verde;
    if (porcentaje >= 25) return _ambar;
    return _rojo;
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final mejor = identificacion.mejor;
    // OJO con el orden: el nombre de Pl@ntNet ya viene en español y "de
    // agricultor" ("Yuca", "Papa", "Zanahoria"), mientras que el de Trefle
    // viene en INGLÉS ("Cassava"). Por eso Pl@ntNet tiene prioridad.
    final nombreComun = _primerNoVacio([
      mejor?.nombreComun,
      detalle?.nombreComun,
    ], 'Planta identificada');
    final nombreCientifico =
        detalle?.nombreCientifico ?? mejor?.nombreCientifico ?? '—';
    final otrosNombres = mejor?.nombresComunes ?? const <String>[];

    return Scaffold(
      // Blanco para que, al desplazar, no se vea el fondo gris detrás de la
      // tarjeta (que va desplazada 28 px hacia arriba para solaparse).
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _cabecera(context, topInset, mejor?.porcentaje),
          ),
          SliverToBoxAdapter(
            child: Container(
              transform: Matrix4.translationValues(0, -28, 0),
              padding: EdgeInsets.fromLTRB(20, 40, 20, 20 + bottomInset),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _titulo(
                    nombreComun,
                    nombreCientifico,
                    otrosNombres,
                    mejor?.esCultivo ?? false,
                  ),
                  const SizedBox(height: 20),
                  _etiquetas(),
                  const SizedBox(height: 22),
                  _resumen(nombreComun),
                  const SizedBox(height: 20),
                  // Visión artificial propia: salud medida en la foto.
                  SaludDeFoto(fotoPath: fotoPath),
                  const SizedBox(height: 24),
                  // Modelo 3D generado al vuelo a partir de la identificación.
                  // La tarjeta consulta el clima y la escena reacciona a él.
                  Planta3DCard(
                    spec: Planta3DSpec.desde(mejor: mejor, detalle: detalle),
                  ),
                  if (identificacion.alternativas.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _otrasCoincidencias(),
                  ],
                  const SizedBox(height: 28),
                  _botones(context),
                  const SizedBox(height: 18),
                  _atribucion(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Devuelve el primer valor no vacío de la lista o [porDefecto].
  String _primerNoVacio(List<String?> valores, String porDefecto) {
    for (final valor in valores) {
      if (valor != null && valor.trim().isNotEmpty) return valor;
    }
    return porDefecto;
  }

  // ─── Cabecera con la foto capturada ────────────────────────────────
  Widget _cabecera(BuildContext context, double topInset, int? porcentaje) {
    return SizedBox(
      height: 320 + topInset,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Foto que se acaba de escanear.
          Image.file(
            File(fotoPath),
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const ColoredBox(
              color: kPaleGreenColor,
              child: Center(
                child: Icon(
                  Icons.local_florist,
                  size: 90,
                  color: kLeafColor,
                ),
              ),
            ),
          ),
          // Degradado para que los controles se lean bien.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x66000000),
                  Color(0x00000000),
                  Color(0x33000000),
                ],
                stops: [0, 0.45, 1],
              ),
            ),
          ),
          // Botón de volver.
          Positioned(
            top: topInset + 8,
            left: 12,
            child: _botonCircular(
              icon: Icons.arrow_back_ios_new,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
          // Chip con el % de coincidencia.
          if (porcentaje != null)
            Positioned(
              top: topInset + 12,
              right: 16,
              child: _chipCoincidencia(porcentaje),
            ),
        ],
      ),
    );
  }

  Widget _botonCircular({required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 18, color: _texto),
        ),
      ),
    );
  }

  Widget _chipCoincidencia(int porcentaje) {
    final color = _colorCoincidencia(porcentaje);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Text(
            '$porcentaje% de coincidencia',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Nombre común y científico ─────────────────────────────────────
  Widget _titulo(
    String nombreComun,
    String nombreCientifico,
    List<String> otrosNombres,
    bool esCultivo,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                nombreComun,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: _texto,
                ),
              ),
            ),
            if (esCultivo) ...[
              const SizedBox(width: 10),
              _insigniaCultivo(),
            ],
          ],
        ),
        const SizedBox(height: 4),
        // El nombre científico va en cursiva: es la convención botánica.
        Text(
          nombreCientifico,
          style: const TextStyle(
            fontSize: 16,
            color: kPrimaryColor,
            fontStyle: FontStyle.italic,
          ),
        ),
        if (otrosNombres.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'También conocido como: ${otrosNombres.take(3).join(', ')}',
            style: const TextStyle(fontSize: 13, color: _textoSuave),
          ),
        ],
      ],
    );
  }

  /// Insignia que marca que la especie es un cultivo agrícola conocido.
  Widget _insigniaCultivo() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _fondoSuave,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.agriculture_outlined, size: 14, color: _verde),
          SizedBox(width: 4),
          Text(
            'Cultivo',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _verde,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Tarjetas: familia / género / año (con icono a la izquierda) ───
  Widget _etiquetas() {
    final familia = detalle?.familia ?? identificacion.mejor?.familia;
    final genero = detalle?.genero ?? identificacion.mejor?.genero;
    final anio = detalle?.anio;

    final etiquetas = <Widget>[
      if (familia != null && familia.isNotEmpty)
        _etiqueta(Icons.eco_outlined, 'Familia', familia),
      if (genero != null && genero.isNotEmpty)
        _etiqueta(Icons.local_florist_outlined, 'Género', genero),
      if (anio != null)
        _etiqueta(Icons.calendar_month_outlined, 'Año', '$anio'),
    ];

    if (etiquetas.isEmpty) return const SizedBox.shrink();

    // Se reparten a lo ancho de la pantalla para que no queden pegadas a la
    // izquierda (antes iban con Wrap y se agolpaban en el borde).
    return Row(
      spacing: 10,
      children: [for (final etiqueta in etiquetas) Expanded(child: etiqueta)],
    );
  }

  /// Tarjeta pequeña con el icono a la izquierda (estilo de la referencia).
  Widget _etiqueta(IconData icono, String titulo, String valor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: _fondoSuave,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icono, size: 20, color: _verde),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: _textoSuave,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  valor,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _texto,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Datos (luz/humedad) + resumen ─────────────────────────────────
  Widget _resumen(String nombreComun) {
    final luz = detalle?.luz;
    final humedad = detalle?.humedad;
    final texto = (detalle?.resumen?.isNotEmpty ?? false)
        ? detalle!.resumen!
        : 'Aún no tenemos una ficha detallada de $nombreComun. '
            'Puedes aceptarla para guardarla en tu jardín.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (luz != null || humedad != null) ...[
          Row(
            children: [
              if (luz != null)
                Expanded(
                  child: _datoIcono(
                    Icons.wb_sunny_outlined,
                    'Luz',
                    luz,
                    Colors.orange,
                  ),
                ),
              if (luz != null && humedad != null) const SizedBox(width: 12),
              if (humedad != null)
                Expanded(
                  child: _datoIcono(
                    Icons.water_drop_outlined,
                    'Humedad',
                    humedad,
                    Colors.blue,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
        ],
        const Text(
          'Resumen',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _texto,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          texto,
          style: const TextStyle(
            fontSize: 14,
            height: 1.5,
            color: Color(0xFF5A5A5A),
          ),
        ),
      ],
    );
  }

  Widget _datoIcono(IconData icono, String titulo, String valor, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _fondoSuave,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icono, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 11,
                    color: _textoSuave,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  valor,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _texto,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Otras especies candidatas ─────────────────────────────────────
  Widget _otrasCoincidencias() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Otras coincidencias',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _texto,
          ),
        ),
        const SizedBox(height: 8),
        ...identificacion.alternativas.take(4).map(
          (c) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                const Icon(
                  Icons.eco_outlined,
                  size: 18,
                  color: kLeafColor,
                ),
                const SizedBox(width: 10),
                Expanded(
                  // Nombre familiar ("Yuca") y, si no lo conocemos, el
                  // nombre científico.
                  child: Text(
                    c.nombreComun ?? c.nombreCientifico,
                    style: const TextStyle(fontSize: 14, color: _texto),
                  ),
                ),
                Text(
                  '${c.porcentaje}%',
                  style: const TextStyle(
                    fontSize: 13,
                    color: _textoSuave,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── Botones de la ficha ───────────────────────────────────────────
  Widget _botones(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 52,
            child: OutlinedButton(
              // Vuelve a la camara para escanear otra planta.
              onPressed: () => Navigator.of(context).maybePop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: _verde,
                side: const BorderSide(color: _verde, width: 1.6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: const Text(
                'Volver a escanear',
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 52,
            child: ElevatedButton(
              // Guarda la planta en el jardín (persistencia real).
              onPressed: () => _guardar(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: _verde,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: const Text(
                'Aceptar',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Guardar en el jardín ──────────────────────────────────────────
  //
  // El cultivo guarda la foto, la fecha de siembra (hoy) y la spec 3D, así el
  // jardín puede mostrar el seguimiento (días, etapa, avance) más adelante.
  Future<void> _guardar(BuildContext context) async {
    // La salud se mide sobre la misma foto (el analizador cachea, así que el
    // widget de arriba y este guardado comparten el resultado).
    final vegetacion = await AnalizadorVegetacion.analizarArchivo(fotoPath);

    final cultivo = Cultivo.desde(
      mejor: identificacion.mejor,
      detalle: detalle,
      fotoPath: fotoPath,
      vegetacion: vegetacion,
    );
    final repo = repositorio ?? CultivoRepositorioPrefs();
    final guardado = await repo.guardar(cultivo);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            guardado
                ? '¡${cultivo.nombreComun} guardada en tu jardín!'
                : '¡${cultivo.nombreComun} guardada! '
                      '(no se pudo escribir el almacenamiento)',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ─── Atribución obligatoria de las APIs ────────────────────────────
  Widget _atribucion() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Identificación: ${identificacion.fuente}.',
          style: const TextStyle(fontSize: 11, color: _textoSuave),
        ),
        if (detalle != null)
          const Text(
            'Datos botánicos: Trefle.io (CC-BY-4.0).',
            style: TextStyle(fontSize: 11, color: _textoSuave),
          ),
      ],
    );
  }
}
