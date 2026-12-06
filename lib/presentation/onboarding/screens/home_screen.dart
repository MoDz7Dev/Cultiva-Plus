import 'package:cultiva_plus/config/theme/app_theme.dart';
import 'package:cultiva_plus/presentation/garden/screens/mi_jardin_screen.dart';
import 'package:cultiva_plus/presentation/onboarding/widgets/carousel_slider.dart';
import 'package:cultiva_plus/presentation/onboarding/widgets/onboarding_illustrations.dart';
import 'package:cultiva_plus/presentation/onboarding/widgets/welcome_slide.dart';
import 'package:cultiva_plus/presentation/scan/screens/scan_screen.dart';
import 'package:flutter/material.dart';

/// Pantalla de presentación (onboarding) de Cultiva+.
///
/// - Diapositivas 1 y 2: presentaciones animadas de lo que hace la app.
/// - Diapositiva 3: portada de bienvenida con el botón "Escanea".
///
/// Los puntitos indicadores se ocultan en la última diapositiva para que la
/// portada se vea tal cual el diseño original.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const List<SlideData> _slides = [
    SlideData(
      type: SlideContentType.intro,
      title: 'Identifica tu planta',
      subtitle:
          'Apunta la cámara, toma una foto y Cultiva+ te dice al instante qué planta es.',
      illustration: IntroIllustration.scan,
    ),
    SlideData(
      type: SlideContentType.intro,
      title: 'Cuídala con datos',
      subtitle:
          'Riego, luz y abono recomendados para cada planta. Sin adivinar.',
      illustration: IntroIllustration.care,
    ),
    SlideData(type: SlideContentType.welcome),
  ];

  int _currentIndex = 0;

  /// true cuando estamos en la última diapositiva (la portada).
  bool get _esPortada => _currentIndex == _slides.length - 1;

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _abrirEscaner() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScanScreen()),
    );
  }

  /// Abre "Mi jardín": el seguimiento de los cultivos guardados.
  void _abrirJardin() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MiJardinScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Alto de la barra de navegación del sistema (gestos o 3 botones): los
    // puntitos se dibujan por encima de ella, no debajo.
    final barraSistema = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      backgroundColor: kBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // El carrusel ocupa todo el espacio disponible.
            Positioned.fill(
              child: CarouselSlider(
                slides: _slides,
                onPageChanged: _onPageChanged,
                welcomeBuilder: (activo) => WelcomeSlide(
                  onScanPressed: _abrirEscaner,
                  isActive: activo,
                ),
              ),
            ),
            // Acceso a "Mi jardín" (seguimiento de cultivos). Va arriba a la
            // derecha para no competir con el botón "Escanea" de la portada.
            Positioned(
              top: 0,
              right: 4,
              child: IconButton(
                tooltip: 'Mi jardín',
                onPressed: _abrirJardin,
                icon: const Icon(Icons.yard_outlined, color: kPrimaryColor),
              ),
            ),
            // Puntitos indicadores anclados ABAJO (se ocultan en la portada).
            Positioned(
              left: 0,
              right: 0,
              bottom: 12 + barraSistema,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 250),
                  opacity: _esPortada ? 0 : 1,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _slides.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: _currentIndex == index ? 24 : 8,
                        decoration: BoxDecoration(
                          color: _currentIndex == index
                              ? kPrimaryColor
                              : const Color(0xFFBFC9C3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
