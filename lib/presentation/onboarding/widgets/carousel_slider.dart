import 'package:cultiva_plus/config/theme/app_theme.dart';
import 'package:cultiva_plus/presentation/onboarding/widgets/intro_slide.dart';
import 'package:cultiva_plus/presentation/onboarding/widgets/onboarding_illustrations.dart';
import 'package:flutter/material.dart';

/// Tipo de contenido de una diapositiva del carrusel.
/// - [intro]: presentación animada de una función de la app.
/// - [welcome]: portada final con el botón "Escanea".
enum SlideContentType { intro, welcome }

/// Datos de una diapositiva del onboarding.
class SlideData {
  const SlideData({
    required this.type,
    this.title = '',
    this.subtitle = '',
    this.illustration = IntroIllustration.scan,
    this.color = kPrimaryColor,
  });

  final SlideContentType type;
  final String title;
  final String subtitle;
  final IntroIllustration illustration;
  final Color color;
}

/// Carrusel de presentación de Cultiva+ (mismo patrón que Placa+):
/// páginas deslizables con las presentaciones animadas y, como última
/// página, la portada de bienvenida que construye [welcomeBuilder].
class CarouselSlider extends StatefulWidget {
  const CarouselSlider({
    super.key,
    required this.slides,
    required this.welcomeBuilder,
    required this.onPageChanged,
  });

  final List<SlideData> slides;

  /// Construye la última diapositiva (la portada). Recibe `isActive` para
  /// que la portada sepa cuándo está visible y pueda animar su entrada.
  final Widget Function(bool isActive) welcomeBuilder;

  /// Avisa a la pantalla padre qué página está visible.
  final ValueChanged<int> onPageChanged;

  @override
  State<CarouselSlider> createState() => _CarouselSliderState();
}

class _CarouselSliderState extends State<CarouselSlider> {
  final PageController _pageController = PageController(viewportFraction: 1.0);
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// Elige la ilustración animada de cada diapositiva de presentación.
  Widget _ilustracion(SlideData slide, bool activo) {
    switch (slide.illustration) {
      case IntroIllustration.scan:
        return ScanPlantIllustration(isActive: activo, accent: slide.color);
      case IntroIllustration.care:
        return CarePlantIllustration(isActive: activo, accent: slide.color);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageView.builder(
      controller: _pageController,
      itemCount: widget.slides.length,
      onPageChanged: (index) {
        setState(() => _currentPage = index);
        widget.onPageChanged(index);
      },
      itemBuilder: (context, index) {
        final slide = widget.slides[index];

        // La portada no es una presentación: tiene su propio layout.
        if (slide.type == SlideContentType.welcome) {
          return widget.welcomeBuilder(index == _currentPage);
        }

        final activo = index == _currentPage;
        return IntroSlide(
          title: slide.title,
          subtitle: slide.subtitle,
          isActive: activo,
          accent: slide.color,
          illustration: _ilustracion(slide, activo),
        );
      },
    );
  }
}
