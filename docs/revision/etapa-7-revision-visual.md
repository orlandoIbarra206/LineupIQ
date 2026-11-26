# Etapa 7 · Revisión visual de todas las pantallas

Fecha: 25 de noviembre de 2026. Estado: **terminada** (informe con evidencia).
Pruebas al cierre: 639 en verde y 8 omitidas a propósito (el barrido, que se
corre aparte); `flutter analyze` sin avisos.

## Qué se hizo

Se montó un **barrido automático** (`test/revision_visual/barrido_test.dart`) que
abre cada pantalla con datos reales de la base y la revisa en **cinco
configuraciones**:

| Clave | Pantalla | Texto |
|---|---|---|
| A | 360 × 640 dp (teléfono chico) | normal |
| B | 384 × 832 dp (**tu Galaxy A55**) | normal |
| C | 430 × 932 dp (teléfono grande) | normal |
| D | 384 × 832 dp | **200 %** |
| E | 360 × 640 dp | **200 %** |

Por cada pantalla y configuración el barrido: (1) comprueba que no haya desbordes
ni excepciones, (2) pasa las guías de accesibilidad de Flutter (área táctil,
etiquetas de los toques y contraste), y (3) guarda una imagen. Las capturas usan
las **fuentes reales** de la app (Fraunces, Manrope e íconos de Material), no los
bloques que dibuja Flutter por omisión en las pruebas. Cada pantalla queda en un
montaje con A, B y D lado a lado; los otros dos tamaños se revisan por las guías.

Pantallas cubiertas (31): crear cuenta, "Protege tu equipo", bloqueo,
recuperar, código de recuperación, Inicio (vacío y con datos), Juegos (vacío y
con lista), Equipo (vacío y con lista), Estadísticas (vacío y con datos), Lineup,
jugador nuevo, perfil y edición de jugador, juego nuevo, edición, asistencia,
orden al bat, detalle de juego (programado, en curso y terminado con box score),
captura en vivo con corredor, exportar, Ajustes, Ajustes del equipo, Seguridad,
y las pantallas de sistema "cargando" y "error de datos".

Para correrlo otra vez (las imágenes quedan en `build/revision_visual/` y los
hallazgos en `hallazgos.txt`):

    $env:REVISION_VISUAL = '1'; flutter test test/revision_visual

## Resultado en una línea

**0 desbordes o excepciones, 0 fallas de área táctil y 0 fallas de etiquetas en
las 31 pantallas × 5 configuraciones.** Se encontraron y corrigieron **cuatro
defectos visuales reales** con texto grande. El contraste marcado por la guía de
Flutter resultó ser un **falso positivo** (explicación y medición abajo).

## Defectos encontrados y corregidos

1. **Captura con texto al 200 %: el bloque fijo se comía la pantalla.** Los
   botones de resultado, "Robo de base" y "Deshacer" ocupaban más de la mitad y la
   zona de arriba (marcador, bateador y diamante) quedaba en una rendija con el
   nombre del bateador cortado. *Corrección:* con el texto agrandado más de 1.3
   veces, **todo se desplaza junto** (los resultados dejan de estar fijos). Con
   texto normal sigue igual: resultados fijos abajo.
2. **"Corregir" se partía a media palabra ("Corregi-r")** en el botón junto a
   "Robo de base". *Corrección:* con texto grande los dos botones se **apilan** a
   lo ancho y "Corregir" muestra su nombre completo ("Corregir corredores").
3. **Control de segmentos (Estadísticas, Juegos…) partía las etiquetas a media
   palabra** con texto al 200 % ("Tempor-ada", "Amisto-sos"). *Corrección:* la
   etiqueta se achica para caber en una línea (`FittedBox`) en vez de partirse.
4. **Tarjetas de números (Inicio, perfil) partían "RÉCORD" ("RÉCOR-D")** con texto
   al 200 %. *Corrección:* la etiqueta se achica igual que ya lo hacía la cifra.

Evidencia antes y después en `docs/revision/etapa-7/` (ver abajo). La prueba
automática de captura al 200 % se adaptó: los resultados ahora pueden estar
dentro de la lista que se desplaza, así que el ayudante `anotar` los lleva a la
vista como lo haría una persona.

## Contraste: por qué los 72 avisos son falsos positivos

La guía `textContrastGuideline` de Flutter marcó 72 textos (todos de 10 a 13 px,
finos y atenuados) con razones de 4.41, 2.86 y hasta 1.66. Se investigó antes de
tocar nada:

- **Los colores que midió la guía no existen en el diseño** (`#727E85`,
  `#566066`). El color real del texto atenuado es `textMuted` `#8C9AA1`. La guía
  muestrea a 1× y el suavizado del texto fino mezcla su color con el del fondo.
- **Cálculo con los colores reales de los tokens (WCAG):**

  | Texto | Sobre fondo | Sobre superficie | Sobre superficie alterna |
  |---|---|---|---|
  | `textPrimary` | 14.92 | 13.40 | 11.75 |
  | `textMuted` | 6.35 | 5.71 | 5.00 |
  | `accent` | 7.53 | 6.76 | 5.93 |
  | `successOnTint` / `dangerOnTint` en su pastilla | — | 5.22 | — |

  Todo pasa AA (mínimo 4.5:1).
- **Medición sobre los píxeles** (`test/revision_visual/contraste_real_test.dart`,
  parte de la suite normal): dibuja la pantalla a 3× y toma el fondo más frecuente
  y el trazo de mayor contraste. Da **6.35** para la etiqueta de la barra inferior
  (10 px), **5.71** para el texto auxiliar (13 px) y **6.35** para los títulos de
  sección (11 px): **coincide con el cálculo**, no con lo que dijo la guía.
- **Corrige una nota vieja.** La decisión `0001` decía que las pastillas verde y
  roja no llegaban a AA (4.41 y 3.55). Con los tokens actuales (`successOnTint` y
  `dangerOnTint`) dan 5.22: **ya pasan**.

El barrido conserva la guía de contraste, pero sus avisos hay que leerlos con esta
explicación; lo que vale es la medición sobre los píxeles.

## Lo que se observó y no es un defecto

- En **360 × 640** con texto normal, el diamante de la captura queda debajo del
  borde y se alcanza desplazando: el bloque de resultados fijo ocupa el espacio.
  No cabe todo en 640 dp; los corredores también se leen en la descripción del
  diamante para el lector de pantalla y en la hoja de "Robo de base". Se deja así.
- La tabla de carreras por entrada del box score se desplaza **horizontalmente**
  con texto al 200 % (las columnas 5 a 7 y el total quedan fuera de la vista hasta
  desplazar). Es un diseño deliberado, no un desborde.
- **Abrir catálogo de diseño** aparece en Inicio solo en modo debug; no sale en la
  versión final.
- Las pantallas de edición de juego muestran "Entradas 7" y "Bateadores en el
  orden 10": las reglas de tu liga están aplicadas.

## Cumplimiento de la definición de "terminado" (sección 11)

| # | Criterio | Estado |
|---|---|---|
| 1 | Coincide con el diseño, con tokens y componentes | Revisado contra los tokens y la decisión `0001`. **Los mockups originales no están en el repositorio**: no se pudo comparar pixel a pixel con ellos. |
| 2 | Estados: con datos, vacío, cargando y con error | Con datos y vacío en Inicio, Juegos, Equipo y Estadísticas; "cargando" y "error de datos" como pantallas de sistema. |
| 3 | Datos reales de la base local | Sí: el barrido usa la base y los repositorios reales. |
| 4 | Accesibilidad y texto grande | Sin fallas de área táctil ni de etiquetas; contraste medido ≥ 5.0; texto al 200 % revisado. |
| 5 | Al menos tres tamaños | Cinco configuraciones. |
| 6 | Pruebas proporcionales | 639 en verde. |
| 7 | `analyze` y `test` | Sin avisos; en verde. |
| 8 | Revisión visual real con evidencia | Capturas de pruebas de widgets con las fuentes reales. **No son capturas de un teléfono**: ver límites. |
| 9 | Sin jank en modo profile | **No evaluado** (etapa 9). |

## Límites: lo que no se verificó

- **iOS:** no se puede ejecutar en Windows.
- **Teléfono real:** las capturas son de pruebas de widgets (Skia de escritorio),
  no del Galaxy A55. Las fuentes y el suavizado pueden diferir un poco. Sí se
  comprobó en el teléfono, con captura tuya, el botón de robo.
- **Lector de pantalla real (TalkBack):** solo se probaron etiquetas y áreas
  táctiles por código, no con TalkBack.
- **Hojas y diálogos** (corregir corredores, robo de base, confirmaciones) y la
  **galería del sistema de diseño** (solo debug) no están en el barrido; las
  primeras tienen pruebas de desborde con texto al 200 % en la suite normal.
- **Modo horizontal y tabletas:** fuera del alcance acordado (solo vertical en
  teléfono).

## Skills

No se cargaron Skills en esta etapa: se aplicaron las guías de accesibilidad de
`flutter_test` y el criterio propio. Quedan disponibles `flutter-accessibility` y
`flutter-improving-accessibility` si se quiere una segunda revisión.

## Evidencia

Imágenes en `docs/revision/etapa-7/` (A: 360×640, B: 384×832, D: 384×832 con texto
al 200 %): captura en vivo, box score, estadísticas, Inicio, perfil del jugador,
orden al bat, crear cuenta y código de recuperación. El resto se regenera con el
comando de arriba.

## Siguiente

Etapa 8: pruebas funcionales y técnicas.
