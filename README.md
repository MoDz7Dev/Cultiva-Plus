# Cultiva+

App Flutter (MVP) para **identificar plantas** y **simular su crecimiento**.

> Estado actual: la app abre la **cámara** (o la galería), envía la foto a
> `POST /identify` del backend (Pl@ntNet) y muestra la ficha botánica de Trefle.
> El API vive en `backend/` y necesita sus claves en `backend/.env`
> (ver [`backend/README.md`](backend/README.md)).

## Requisitos

- **Flutter 3.47.5 (stable) / Dart 3.13.4** — comprobar con `flutter --version`.
  El `pubspec.yaml` pide `sdk: ^3.13.3`; con un Flutter anterior, `flutter pub get` fallará con *version solving failed*.
- **Android SDK 36** para ejecutar en Android, **o Chrome** para ejecutar en web.
- Visual Studio **no** es necesario (solo haría falta para Windows desktop, que este proyecto no incluye).

## Puesta en marcha

```bash
# 1. Clonar el repositorio
git clone https://github.com/MoDz7Dev/Cultiva-Plus.git
cd Cultiva-Plus            # la carpeta que contiene pubspec.yaml

# 2. Descargar dependencias (OBLIGATORIO la primera vez)
flutter pub get

# 3. Ejecutar
flutter run -d chrome      # en el navegador
flutter run                # en el dispositivo o emulador conectado
```

### ¿Por qué es obligatorio `flutter pub get`?

La carpeta `.dart_tool/` (que contiene `package_config.json`) **no se versiona**: está en el `.gitignore`
porque guarda rutas absolutas de tu máquina. La genera `flutter pub get`.

Sin ella, el analizador **no puede resolver** `package:flutter/...` ni tu propio `package:cultiva_plus/...`,
y en VS Code aparecen cientos de errores falsos del tipo
`Target of URI doesn't exist: 'package:flutter/material.dart'`, `Undefined class 'Widget'`, etc.

### Importante al abrir el proyecto en VS Code

Abre como raíz del workspace **la carpeta que contiene `pubspec.yaml`**, no una carpeta padre.
El analysis server solo activa el proyecto Flutter cuando encuentra el `pubspec.yaml`.

## Trabajo con el repositorio remoto (Git)

Flujo de trabajo basado en ramas: trabajamos sobre una rama temporal (`feature/...`) y
la integramos contra la rama **`develop`** (no se sube directo a `main`).

### 1) Empezar actualizado

```bash
git fetch --all
git checkout develop
git pull origin develop
```

### 2) Crear la rama de trabajo

```bash
git checkout -b feature/login     # reemplaza feature/login por el nombre de tu rama
```

### 3) Trabajar y hacer commits pequeños

```bash
git add .
git commit -m "agrego pantalla de login"
git add .
git commit -m "conecto formulario"
```

### 4) Subir la rama al remoto

```bash
git push -u origin feature/login   # -u vincula la rama local con la remota
```

### 5) Integrar la rama en `develop` (merge)

```bash
# Moverse a develop y actualizarla
git checkout develop
git pull origin develop

# Integrar tu rama
git merge feature/login

# Subir develop actualizada al remoto
git push origin develop

# Opcional: eliminar la rama de trabajo, local y remota
git branch -d feature/login            # la rama ya está integrada
git push origin --delete feature/login
```

> 💡 Hacer el merge a `develop` unifica el trabajo sobre la rama de integración.
> Si el equipo lo prefiere, en lugar de `git merge` se puede abrir un Pull Request
> **desde** `feature/...` **hacia** `develop`.

### Solución de problemas (comandos Git)

| Comando | Acción | Ejemplo |
| --- | --- | --- |
| `git status` | Muestra el estado del repositorio: archivos modificados, nuevos y el estado del commit | `git status` |
| `git add .` | Prepara cambios para el commit | `git add .` |
| `git commit -m "mensaje"` | Guarda los cambios preparados con un mensaje | `git commit -m "agrego pantalla de login"` |
| `git push -u origin rama` | Sube la rama al remoto y la vincula | `git push -u origin feature/login` |
| `git push` | Sube los commits de la rama ya vinculada | `git push` |
| `git pull origin main` | Trae y fusiona la rama `main` del remoto | `git pull origin main` |
| `git pull` | Trae y fusiona la rama remota vinculada | `git pull` |
| `git checkout -b rama` | Crea una rama nueva y se cambia a ella | `git checkout -b feature/login` |
| `git checkout rama` | Se cambia a una rama existente | `git checkout develop` |
| `git branch` | Lista las ramas locales | `git branch` |
| `git branch -a` | Lista ramas locales y remotas | `git branch -a` |
| `git fetch --all` | Descarga el estado de todas las ramas del remoto (sin fusionar) | `git fetch --all` |
| `git merge rama` | Integra `rama` en la rama actual | `git merge feature/login` |
| `git branch -d rama` | Elimina una rama local ya fusionada | `git branch -d feature/login` |
| `git branch -D rama` | Elimina una rama local aunque no esté fusionada | `git branch -D feature/obsoleta` |
| `git push origin --delete rama` | Elimina una rama en el remoto | `git push origin --delete feature/login` |

**Otros comandos útiles**

| Comando | Acción | Ejemplo |
| --- | --- | --- |
| `git log --oneline` | Muestra el historial de commits abreviado | `git log --oneline` |
| `git diff` | Muestra los cambios sin preparar | `git diff` |
| `git stash` | Guarda temporalmente los cambios sin commitear | `git stash` |
| `git stash pop` | Restaura los cambios guardados con `stash` | `git stash pop` |
| `git clone <url>` | Copia un repositorio remoto a tu máquina | `git clone https://github.com/MoDz7Dev/Cultiva-Plus.git` |

## Análisis estático y tests

```bash
flutter analyze    # debe terminar en: No issues found!
flutter test       # debe terminar en: All tests passed!

# Pruebas del backend (no llaman a Pl@ntNet ni a Trefle: usan dobles)
cd backend
.\.venv\Scripts\python.exe -m pytest -q
```

Los tests de la app cubren el modelo de datos (`test/plant_identification_test.dart`),
el cliente HTTP (`test/plant_api_service_test.dart`), la pantalla de resultado
(`test/plant_result_screen_test.dart`), el onboarding
(`test/onboarding_test.dart`: recorre las tres diapositivas y termina en la
portada con el botón **Escanea**) y la pantalla de inicio con su navegación
(`test/widget_test.dart`, que además verifica que no haya *overflow* en
pantallas pequeñas).

> ⚠️ En los tests no se puede usar `pumpAndSettle()`: las ilustraciones del
> onboarding se animan en bucle y nunca "se asientan". Avanza el tiempo con
> `pump(Duration)`.

### Al momento de Cambios del Icono de la Aplicacion:
```bash
# Instalar Dependencia Flutter Launcher Icons 0.14.4 y correr script para cargado de icono
flutter pub get
dart run flutter_launcher_icons

# Verificar instalacion del icono (Si sale hora y fecha reciente se cambio el icono)
Get-ChildItem 'd:\Proyectos_App\cultiva_plus\android\app\src\main\res' -Recurse -Filter '*.png' | Select-Object Name, Length, LastWriteTime

# Limpia todo el build
flutter clean

# Reinstala dependencias
flutter pub get

# DESINSTALA la app del dispositivo/emulador (si no funciona de manera manual)
adb uninstall com.example.cultiva_plus

# Vuelve a instalar
flutter run

```

## Solución de problemas

| Síntoma | Causa | Solución |
| --- | --- | --- |
| `Target of URI doesn't exist: 'package:flutter/material.dart'` | Falta `flutter pub get` | `flutter pub get` y en VS Code `Ctrl+Shift+P` → **Dart: Restart Analysis Server** |
| `Undefined class 'Widget'`, `'Scaffold'`, `'BuildContext'`, muchos `undefined_method` | Cascada del error anterior (el import sin resolver arrastra todo) | Igual que arriba |
| `The URI 'package:flutter_lints/flutter.yaml' ... can't be found` (en `analysis_options.yaml`) | `flutter_lints` aún no está resuelto | Igual que arriba |
| `version solving failed ... requires SDK version ^3.13.3` | Flutter/Dart más antiguo que el exigido | `flutter upgrade` o bajar la restricción en `pubspec.yaml` |
| `Unable to locate gradlew script` al compilar Android | Faltan `gradlew`, `gradlew.bat` y `gradle-wrapper.jar` (están ignorados en `android/.gitignore`, es normal) | Usa siempre `flutter run`/`flutter build`: el tool de Flutter los regenera. No ejecutes `gradlew` a mano |
| La terminal compila pero VS Code sigue en rojo | El analysis server quedó apuntando a la carpeta equivocada | Reabrir la carpeta del `pubspec.yaml` y ejecutar **Dart: Restart Analysis Server** |

## Estructura del proyecto

```
lib/
  main.dart                                        # punto de entrada (MaterialApp + tema)
  config/api_config.dart                           # URLs y tiempos del backend
  config/feature_flags.dart                        # interruptor del 3D (kEnable3D)
  config/entorno*.dart                             # detección de entorno (nativo vs web)
  config/theme/app_theme.dart                      # tema Material 3 y colores de marca
  data/models/plant_identification.dart            # modelos de la respuesta del API
  data/models/clima.dart                           # clima + códigos WMO de Open-Meteo
  data/services/plant_api_service.dart             # cliente HTTP (/health, /identify, /plants)
  data/services/clima_service.dart                 # clima actual (IP + Open-Meteo, sin claves)
  presentation/screens/home_screen.dart            # onboarding: 2 presentaciones + portada
  presentation/screens/scan_screen.dart            # cámara + galería + identificación real
  presentation/screens/plant_result_screen.dart    # ficha con el resultado de la identificación
  presentation/screens/planta_detail_screen.dart   # detalle de planta con datos de ejemplo
  presentation/screens/info_plant.dart             # prototipo de ficha de planta
  presentation/screens/plant_frames_screen.dart    # prototipo de catálogo
  presentation/screens/test_screen.dart            # entrada alternativa para ver un prototipo
  presentation/widgets/carousel_slider.dart        # carrusel deslizable (SlideData)
  presentation/widgets/intro_slide.dart            # diapositiva de presentación animada
  presentation/widgets/onboarding_illustrations.dart # ilustraciones animadas (escaneo / cuidados)
  presentation/widgets/welcome_slide.dart          # portada final con el botón "Escanea"
  presentation/widgets/*                           # botones, tarjetas y diálogos reutilizables
  presentation/plants/models/planta_3d_spec.dart   # especificación 3D por especie (determinista)
  presentation/plants/scene/planta_escena.dart     # modelo 3D procedural + componentes (clima)
  presentation/plants/widgets/plant_3d_view.dart   # visor 3D (único que usa flutter_scene)
  presentation/plants/widgets/planta_3d_card.dart  # tarjeta: clima + visor + explicación
  data/models/cultivo.dart                         # un cultivo del jardín (JSON)
  data/models/clima_diario.dart                    # día de clima (Tmax/Tmin/lluvia)
  data/services/cultivo_repositorio.dart           # guardar/listar/borrar cultivos
  data/services/motor_crecimiento.dart            # grados día (GDD) + etapas fenológicas
  data/services/analisis_foto.dart                # visión propia: cobertura verde + GLI/VARI
  data/services/lector_archivo*.dart              # leer la foto sin romper la web
  data/services/demo_seed.dart                    # jardín de ejemplo para exponer
  presentation/plants/widgets/salud_de_foto.dart   # tarjeta "Salud por foto"
  presentation/garden/screens/mi_jardin_screen.dart # seguimiento: días, etapa y avance
  presentation/garden/widgets/cultivo_card.dart    # tarjeta del cultivo con mini 3D
test/
  onboarding_test.dart                             # carrusel de presentación
  widget_test.dart                                 # inicio + navegación + layout
  plant_identification_test.dart                   # modelos
  plant_api_service_test.dart                      # cliente HTTP
  plant_result_screen_test.dart                    # pantalla de resultado
  clima_test.dart                                  # modelo de clima + códigos WMO
  clima_service_test.dart                          # cliente de clima (sin internet)
  planta_3d_spec_test.dart                         # especificación 3D (sin GPU)
  plant_3d_view_test.dart                          # visor y tarjeta en modo 2D
  cultivo_test.dart                                # modelo de cultivo (JSON)
  motor_crecimiento_test.dart                      # grados día (GDD) y etapas
  cultivo_repositorio_test.dart                    # persistencia (memoria + prefs)
  mi_jardin_test.dart                              # pantalla Mi jardín
  demo_seed_test.dart                              # jardín de ejemplo
  analisis_foto_test.dart                          # visión propia con imágenes sintéticas
android/  ios/  web/                               # proyectos nativos
backend/                                           # API FastAPI (Pl@ntNet + Trefle)
```

## Pantalla de presentación (onboarding)

Al abrir la app se muestra un carrusel de tres diapositivas, con el mismo
patrón que Placa+ (páginas deslizables, puntitos indicadores y una acción
final):

| # | Contenido | Animación |
| --- | --- | --- |
| 1 | "Identifica tu planta" | visor **cuadrado** con la **cabeza de un tulipán rosa "gordito" que se abre ancho** por capas (5 pétalos en 3 capas, con rebote y respiración), esquinas de enfoque, línea de escaneo que barre la toma y badge de cámara que late |
| 2 | "Cuídala con datos" | **plantita que crece** (tallo y hojas que se despliegan) y se mece **sólo ella** (la tierra queda quieta), con gotas de agua cayendo y pastillas flotantes de *Riego*, *Luz* y *Abono* |
| 3 | Portada de bienvenida | entrada escalonada (logo → tarjeta → planta, **subiendo desde abajo**), **planta quieta** (dibujada por encima de la tarjeta, como el diseño original), **hojas blancas que se mecen y flotan**, halo verde que respira y botón **Escanea** sin zoom → `ScanScreen` |

Las dos ilustraciones de las presentaciones están **dibujadas con
`CustomPainter`** (no usan imágenes), así que escalan sin perder nitidez y se
animan solas. El tulipán de la diapositiva 1 tiene su propio detalle de
animación: los pétalos se abren **por capas** (trasera → intermedia →
frontal) con `Curves.easeOutBack`, se **despliegan a lo ancho** y la flor
respira con el vaivén.

Detalles de implementación:

- `CarouselSlider` recibe `slides` (presentaciones) y `welcomeBuilder` (la
  portada, que recibe `isActive`), así que agregar una presentación nueva es
  solo añadir un `SlideData`.
- Cada `IntroSlide` reproduce su entrada (fundido + desplazamiento + escala)
  cuando pasa a estar activa, y se reinicia al volver a ella.
- Las ilustraciones sólo se animan mientras su diapositiva está visible
  (`isActive`): el florecer/crecer se reproduce una vez por visita y el
  vaivén va en bucle. Así no gastan CPU en las demás páginas.
- Los puntitos se ocultan en la última diapositiva para que la portada se vea
  igual que el diseño original, y se dibujan **por encima** de la barra de
  navegación del sistema (`MediaQuery.viewPaddingOf(context).bottom`).

## Navegación actual

`HomeScreen` (onboarding) → `ScanScreen` → `PlantResultScreen`, con
`Navigator.push` y `MaterialPageRoute`. `ScanScreen` libera la cámara antes de
navegar y la reabre al volver.

Desde la portada, el icono 🌿 de arriba a la derecha abre **Mi jardín**
(`MiJardinScreen`), y el botón *Aceptar* de la ficha guarda el cultivo.

## Plataforma base: seguimiento de cultivos (Mi jardín)

Es el paso que convierte "identificar una planta" en **seguimiento**:

1. El botón *Aceptar* de la ficha guarda un `Cultivo` (especie, fecha de
   siembra, foto y su spec 3D) en `shared_preferences` → sobrevive al cierre
   de la app y funciona igual en Android, iOS y web.
2. **Mi jardín** lista los cultivos y, para cada uno, calcula días desde la
   siembra, etapa fenológica y avance del ciclo.
3. La miniatura 3D usa `spec.conEtapa(progreso)`: **la planta del jardín crece
   según el motor, no según una animación**.

### Motor de crecimiento (`data/services/motor_crecimiento.dart`)

Calcula **grados día (GDD)**, el método estándar para estimar la etapa de un
cultivo sin depender del calendario:

```
GDD del día = max(0, (Tmax + Tmin) / 2 − Tbase)
progreso    = GDD acumulados / GDD del ciclo
```

- `Tbase` y `GDD del ciclo` salen de una tabla por cultivo con valores de
  referencia agronómica: cereales (maíz, trigo, cebada, avena, sorgo, arroz),
  raíces (papa, yuca, lechuga), hortalizas (tomate, frijol), perennes (café,
  cacao, mango, aguacate, cítricos, papaya) y tropicales (caña, plátano,
  banano, coco). Si la especie no está, se usan valores por porte.
- Las claves se buscan por subcadena y **las específicas van primero**: así
  `papaya` no cae en la tabla de `papa`.
- Los días de clima vienen de Open-Meteo (`diasRecientes`, con `past_days`).
- Si falta el clima de algún día, se estima con una media de respaldo y el
  resultado se marca **"estimado"** en la tarjeta (nunca miente).
- Etapas: siembra → emergencia → crecimiento → floración → fructificación →
  madurez.

### Visión artificial propia (salud por foto)

Al escanear, `SaludDeFoto` analiza **la foto del cultivo** (en el dispositivo,
con `package:image`) y calcula:

- **Cobertura verde**: % de píxeles de planta sobre el total analizado
  (descarta fondo oscuro, quemado o gris).
- **GLI / VARI**: índices de vegetación visibles (equivalentes RGB del NDVI, que
  requeriría infrarrojo) → estiman vigor.
- **Salud 0-100**: 55 % cobertura + 45 % vigor, con diagnóstico
  (*Saludable / Estrés moderado / Clorosis probable / Sin vegetación*).

El resultado se guarda con el cultivo (`Cultivo.vegetacion`) y se muestra en la
tarjeta del jardín, así que la serie temporal queda abierta para el próximo
paso. Si la foto no se puede leer (web, archivo inválido), no muestra nada: el
análisis nunca rompe la ficha.

> Importante para la exposición: esto **sí** es visión artificial propia
> (procesamiento de imagen medible), pero **no** es un modelo de aprendizaje
> profundo entrenado. No decir que "detecta plagas".

### Modo demostración (`kModoDemo`)

Pensado para exponer sin esperar días ni depender del clima/red:

- **Jardín de ejemplo** (icono 🧪): 3 cultivos con 12, 45 y 150 días → tres
  etapas distintas de una.
- **"+30 días"** en cada tarjeta del jardín: adelanta la fecha de siembra y el
  motor recalcula etapa y progreso al instante.
- **Selector de clima** en la ficha (Real · Sol · Lluvia · Tormenta · Nieve ·
  Noche) y **slider de crecimiento** para ver la planta crecer en vivo.
- **Panel *Tiempo* en la ficha del cultivo**: saltos de **+1 / +7 / +30 días**,
  botón **Hoy** para deshacer la simulación y un **reloj automático x1/x7/x30**
  que suma días por segundo. La planta crece en vivo (3D, agua, parcela y fecha
  de cosecha) y el reloj **se apaga solo** al llegar a la madurez.

Se apaga con `flutter run --dart-define=DEMO=false`.

### Lo que todavía no hace

- No hay backend ni sincronización entre dispositivos (todo es local).
- No hay historial de fotos por cultivo (la salud se puede re-medir, pero sólo
  se guarda el último valor).
- El clima es el del dispositivo (IP), no el de la parcela elegida.

## Planta en 3D (procedural) y clima

Cuando la API identifica una planta, `PlantResultScreen` muestra un **modelo 3D
generado al vuelo**: no se descarga ni se versiona ningún `.glb`. La maceta, la
tierra, el tallo, las hojas y las flores se arman con primitivas de
[`flutter_scene`](https://pub.dev/packages/flutter_scene) a partir de lo que
devolvieron Pl@ntNet y Trefle (porte, familia, luz y humedad que pide la ficha).

| Archivo | Para qué |
| --- | --- |
| `config/feature_flags.dart` | Interruptor `kEnable3D` (se apaga solo en `flutter test`). |
| `config/entorno*.dart` | Saber si corremos en tests sin romper la compilación web. |
| `data/models/clima.dart` | Clima + traducción de los códigos WMO de Open-Meteo. |
| `data/services/clima_service.dart` | Clima actual (IP + Open-Meteo, **sin claves**). |
| `presentation/plants/models/planta_3d_spec.dart` | Especificación 3D determinista por especie. |
| `presentation/plants/scene/planta_escena.dart` | Árbol de nodos 3D + componentes animados. |
| `presentation/plants/widgets/plant_3d_view.dart` | Único archivo que conoce `flutter_scene`. |
| `presentation/plants/widgets/planta_3d_card.dart` | Tarjeta: clima + visor + explicación. |

**El clima cambia la escena** (y se explica en la tarjeta):

| Clima | Qué pasa en el 3D |
| --- | --- |
| Despejado | Luz cálida y fuerte; las hojas se estiran hacia arriba. |
| Noche | Luz azul tenue, ambiente bajo, casi sin balanceo. |
| Lluvia / tormenta | Gotas cayendo y la planta se mece más (más aún en tormenta). |
| Nieve | Copos lentos, luz fría, movimiento mínimo. |
| Nublado / niebla | Luz gris suave y poco movimiento. |

Si la consulta del clima falla (sin internet, servicio caído), la planta se
dibuja con **luz neutra**: el clima es un adorno y nunca rompe la ficha.

### Clima simulado y balance de agua (`clima_simulado.dart`)

Cambiar el escenario en la ficha **mueve el agua de verdad**:

| Escenario | Aporte al suelo | ET0 | Efecto |
| --- | --- | --- | --- |
| Sol | 0 mm | ~5,5 mm/día | El suelo se seca |
| Lluvia / tormenta | 20 / 35 mm | 0,8 / 0,6 mm/día | El suelo se carga |
| Nieve | 12 mm (agua equivalente) | 0,3 mm/día | **Frío real (mín ≤ 0 °C) → alerta de helada** |
| Niebla | 2 mm (rocío) | 1,2 mm/día | Cambio pequeño |

- El escenario reemplaza los **últimos 3 días** del histórico: con un solo día el
  cambio era imperceptible sobre un tanque de 60 mm.
- El balance hídrico cuenta **desde el día de siembra hasta hoy, ambos
  incluidos**, así un cultivo sembrado hoy ya evapora hoy (antes el agua se
  quedaba clavada en el 60 % inicial y parecía que el panel no hacía nada).
- Al elegir *Nieve* el termómetro baja a 0 °C y el día simulado fuerza mínima
  bajo cero: la alerta de helada aparece de verdad.

### Formas por tipo de cultivo (`perfil_cultivo.dart`)

El perfil no es solo "más alto o más bajo": cambia **la forma** del modelo.

| Perfil | Qué lo hace distinto en el 3D |
| --- | --- |
| `cereal` | Tallo fino y alto, hojas largas y colgantes (maíz, trigo, arroz). |
| `hojaVerde` | Bajo y ancho, hojas grandes en roseta (lechuga, albahaca). |
| `tuberculo` | **Fruto bajo tierra**: tubérculos asomando a ras de suelo (papa, yuca, zanahoria), no frutos colgando. |
| `solanacea` | Arbusto con flores y frutos en la planta (tomate, ají, lulo). |
| `arbusto` | Ramas laterales y copa baja (café, cacao, mora). |
| `arbol` | Tronco grueso y copa alta (mango, aguacate, pino). |
| `citrico` | Copa **más abierta** (ramas largas y horizontales) con frutos (naranja, limón). |
| `cana` | Matas de **4 tallos** altos y **sin maceta**: crece en el campo, no en matero. |
| `palmera` | Falso tronco alto, **sin maceta**, hojas enormes sólo en la corona (plátano, banano, coco). |
| `cactacea` | **Sin hojas**: cuerpo carnoso grueso con espinas en espiral (cactus, aloe, agave). |
| `trepadora` | Tallos finos que se apoyan en un tutor (monstera, vid, maracuyá). |
| `generico` | Respaldo para especies sin pistas. |

El perfil se deduce del nombre común, la familia o el porte que devuelve la API
(`PerfilCultivo.para`), y queda **guardado en la spec** para que una planta ya
escaneada se siga viendo igual aunque la tabla cambie.

### Notificaciones locales (`notificaciones_service.dart`)

Avisos del sistema para las alertas críticas (helada, calor ≥ 40 °C, sequía
severa, lluvia ≥ 100 mm en 3 días, viento ≥ 60 km/h), con
[`flutter_local_notifications`](https://pub.dev/packages/flutter_local_notifications).

- **Campana en Mi jardín**: pide el permiso del sistema (Android 13+/iOS/web) y
  enciende o apaga los avisos; el estado queda en `shared_preferences`.
- **Campana en la ficha del cultivo**: manda ya el aviso de lo que está pasando
  ahora mismo (o dice "sin alertas críticas").
- **Al abrir el jardín** se revisa el clima de hoy: si hay algo crítico, llega
  la notificación.
- **Recordatorios programados de riego**: cada cultivo con el suelo seco deja
  un aviso programado para las **7:00** (`zonedSchedule` en modo *inexacto*, que
  no exige el permiso de alarmas exactas) y se cancela en cuanto se riega. En
  la ficha también está el botón **“Recordarme regar”** para ponerlo o
  quitarlo a mano.
- **Cooldown lógico**: `firmaDe` + `tocaAvisar` evitan repetir el mismo aviso
  antes de **12 h** (pero si cambia el peligro, avisa igual). Todo probado sin
  plugin en `test/notificaciones_service_test.dart`.
- Si el plugin no está disponible (tests, escritorio), **no rompe nada**: la
  app funciona igual sin avisos.

> Android necesita `POST_NOTIFICATIONS` (ya en el manifest) y *core library
> desugaring* (ya en `android/app/build.gradle.kts`); el icono de la barra de
> estado es `res/drawable/ic_notificacion.xml`.

### ⚠️ Flutter GPU: obligatorio en Android/iOS

`flutter_scene` dibuja sobre **Flutter GPU**, que hay que habilitar una vez:

- **Desarrollo:** `flutter run --enable-flutter-gpu`
- **Release:** ya está en el repo (`EnableFlutterGPU` en `AndroidManifest.xml` y
  `FLTEnableFlutterGPU` en `Info.plist`). No hay que hacer nada más.
- **Web:** no necesita nada (usa su propio backend WebGL2).

Sin eso, el visor **no dibuja** (queda vacío) aunque el código esté bien. Es el
único "gotcha" de esta feature.

### Apagar el 3D

```bash
flutter run --dart-define=ENABLE_3D=false
```

También se apaga solo en `flutter test` (no hay GPU) y, si el dispositivo no
puede con Flutter GPU, `SceneView` cae en un aviso discreto en vez de una
pantalla roja.

## Reglas para contribuir

- **Nunca** subir `.dart_tool/`, `build/` ni `.flutter-plugins-dependencies` (ya están en `.gitignore`).
- **Nunca** poner claves reales en `backend/.env.example` (ese archivo sí se versiona).
  Las claves van solo en `backend/.env`, que está ignorado por Git.
- `pubspec.lock` **sí** se versiona (es una app, no un paquete).
- Antes de hacer commit: `flutter analyze` sin errores, `flutter test` y `pytest` en verde.
- Usar ramas (`fix/...`, `feat/...`) y abrir Pull Request en lugar de subir directo a `main`.

## Pendientes conocidos

- **Mi jardín · persistencia local:** ya está implementada (ver
  *Plataforma base* más arriba) con `shared_preferences`. Falta el salto al
  **backend** (para sincronizar entre dispositivos) y el detalle por cultivo
  (historial de fotos, riegos, notas).
- **Prototipos sin enlazar:** `info_plant.dart`, `plant_frames_screen.dart` y
  `test_screen.dart` son maquetas de diseño que aún no forman parte de la
  navegación principal.
- **URL del backend fija:** `ApiConfig.baseUrl` tiene una IP escrita a mano.
  Hay que ajustarla a la IP de tu PC (o usar `adb reverse`, ver
  `backend/README.md`).
- **Rotar claves de API:** si en algún momento se subieron claves reales en
  `backend/.env.example`, hay que regenerarlas en Pl@ntNet y Trefle.
- `assets/images/`: el logo que usa la UI es `cultiva_+.png` (1239×387). Antes
  el código apuntaba a `cultiva+.png`, que no existía, así que el logo no se
  dibujaba.
- `backend/`: el API ya está implementado (`app/`), pero `pytest` solo corre
  con el entorno virtual (`.\.venv\Scripts\python.exe -m pytest -q`).
- Identificación de plantas: depende de las claves de Pl@ntNet y Trefle en
  `backend/.env`.

## Recursos

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter documentation](https://docs.flutter.dev/)
