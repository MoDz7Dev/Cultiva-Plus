# `lib/presentation` — cómo está organizado

El código de UI se agrupa **por feature** (flujo de la app), no por tipo de
archivo. Cada pantalla vive junto a los widgets que solo ella usa; lo que se
comparte entre flujos va a `common/`.

```
presentation/
├── common/                  # reutilizable en 2+ flujos
│   └── widgets/
│       ├── buttons/         # CustomButton, CustomButtonText
│       ├── cards/           # TarjetaCristal (glassmorphism)
│       ├── dialogs/         # ConsejosScanDialog, AvisoScanDialog, EntendidoButton
│       └── layout/          # AppSystemBars (barras del sistema)
├── onboarding/              # presentación inicial
│   ├── screens/             # HomeScreen (carrusel de 3 diapositivas)
│   └── widgets/             # CarouselSlider, IntroSlide, WelcomeSlide, ilustraciones
├── scan/                    # escáner con cámara
│   ├── models/              # PasoAnalisis (pasos del análisis)
│   ├── screens/             # ScanScreen (cámara + orquestación del análisis)
│   └── widgets/             # ScanHud, ScannerFrame, ScanCaptureBar,
│                            # AnalysisProgress, ScanStatusOverlay
├── plants/                  # fichas y catálogo de plantas
│   ├── models/              # PlantVariant (variante del catálogo)
│   ├── screens/             # PlantResultScreen, PlantFramesScreen, InfoPlant, PlantaDetailScreen
│   └── widgets/             # PlantHeader, PlantStatsCard, PlantActionButton,
│                            # FramesHeader, FramesSearchBar, FeaturedPlantCard,
│                            # PlantVariantCard, DataPill
├── dev/                     # entry points de desarrollo (no van al build real)
│   └── test_screen.dart     # flutter run -t lib/presentation/dev/test_screen.dart
├── providers/               # (reservado) estado compartido
└── routes/                  # (reservado) navegación con nombre
```

## Reglas para ubicar un archivo nuevo

1. **¿Lo usan dos o más flujos?** → `common/widgets/<tipo>/`.
2. **¿Es pantalla o widget de un solo flujo?** → `<feature>/screens/` o
   `<feature>/widgets/`.
3. **¿Es un mockup, un `main()` alternativo o datos quemados?** → `dev/`.
4. **¿Es un widget privado (`_Xxx`) que creció mucho?** → pásalo a su propio
   archivo dentro de la carpeta del feature y hazlo público.
5. **¿Es un color?** → `lib/config/theme/app_colors.dart`. Ninguna pantalla
   declara colores propios.

## Convenciones

- Imports siempre con `package:cultiva_plus/...` (nunca relativos `../`), así
  mover archivos no rompe nada.
- Nombres de clase en PascalCase; archivos en snake_case.
- Tests en `test/` importando por el mismo path `package:cultiva_plus/...`.
