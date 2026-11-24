# LineupIQ · Plan de arquitectura y funcionalidades (etapa 5)

Estado: **borrador pendiente de aprobación**. No se implementó nada de lo que
describe este plan. Fecha: 2026-11-23.

Etiquetas como en el documento maestro: `[CONFIRMADO]`, `[DISEÑO]`,
`[RECOMENDADO]`, `[POR CONFIRMAR]`, `[PROPUESTA-NUEVA]`.

---

## 1. Decisiones que necesito que apruebes

| # | Decisión | Mi recomendación |
|---|---|---|
| D1 | Estado: Riverpod (`Notifier`/`AsyncNotifier` como ViewModel), sin generación de código | Aprobar |
| D2 | Carpetas por funcionalidad, con un **núcleo compartido** (`core/domain`, `core/data`) para entidades, enums y la base de datos | Aprobar (se aparta un poco de 8.2; ver 3.2) |
| D3 | Modelo de datos: **registro de eventos** (event log) con deshacer por borrado lógico; marcador y estadísticas se derivan, no se guardan | Aprobar |
| D4 | Esquema v1 con 10 tablas: las 6 del UML ampliadas + `temporada`, `asistencia`, `carrera_rival`, `preferencia` (sección 5) | Aprobar |
| D5 | Resultados: empezar con los 8 diseñados; añadir HBP, SF y FC en la fase 6h | Decidir (afecta el UML entregado) |
| D6 | Pantalla de inicio de sesión: UI real con aviso permanente "modo local, sin verificación" | Decidir entre A y B (sección 7) |
| D7 | Pestaña Lineup en v1: editor manual del orden al bat; la sugerencia automática queda para después del curso | Decidir (sección 2) |
| D8 | Paquetes de la sección 6 (verificados por resolución; faltan licencias de 5) | Aprobar por fase, no todos hoy |

---

## 2. Alcance y corte

**Confirmado `[CONFIRMADO]` y entra en v1:** registro de partidos (C1), roster
(C2), captura por turno con deshacer (C3), AVG/OBP/SLG/OPS (C4), gráficas por
jugador (C5), pantalla de inicio de sesión (C8), diferenciar Fastpitch y
Slowpitch (roadmap 1).

**Entra en v1 por recomendación `[DISEÑO]`/`[RECOMENDADO]`:** exportar box score
(C6), funcionamiento sin conexión (C7), las pantallas no diseñadas de 5.3 que
son necesarias para que la app sea usable (puntos 1–10).

**Después del curso, salvo que lo adelantes `[POR CONFIRMAR]`:** comparador de
jugadores, motor de sugerencia de alineación, nube y sincronización,
digitalización de planilla.

**Pestaña Lineup en v1 (D7).** La pestaña existe en el diseño y no puede
quedar vacía ni inventar números. Propuesta: muestra el orden al bat actual del
próximo juego, editable arrastrando (se necesita igual para "Nuevo juego").
La tarjeta "Alineación sugerida" aparece solo cuando exista el motor; mientras
tanto la pantalla lo dice con claridad. Alternativa: un orden sugerido simple
por OBP, que **no** sería el motor Monte Carlo y habría que rotularlo así.

---

## 3. Arquitectura

### 3.1 Capas `[DISEÑO]`

`Presentación → Dominio ← Datos`, y `Servicios → Dominio`. El dominio es Dart
puro (no importa Flutter, Drift ni Riverpod).

- **Presentación:** vistas ligeras + ViewModels (Riverpod). Las vistas solo
  pintan y reenvían toques.
- **Dominio:** entidades inmutables, interfaces de repositorio, casos de uso,
  la máquina de estado del juego y la calculadora de estadísticas.
- **Datos:** Drift (SQLite), implementaciones de repositorio, conversión
  fila ↔ entidad.
- **Servicios:** exportación (imagen/PDF), compartir, y más adelante sincronización.

### 3.2 Carpetas

```
lib/
  main.dart
  app/                      MaterialApp.router, rutas, proveedores raíz
  design_system/            (hecho en la etapa 4)
  core/
    domain/                 entidades, enums, interfaces de repositorio
    data/                   base de datos Drift, repositorios, migraciones
    errors/                 fallas tipadas (sealed)
    l10n/                   ARB en español de México
  features/
    auth/ inicio/ juegos/ captura/ equipo/ estadisticas/ lineup/
      presentation/         pantallas y ViewModels
      domain/               casos de uso y lógica propia de la función
  services/                 exportación, compartir
test/  integration_test/
docs/  diseno/  decisiones/
```

**Desviación de 8.2 (D2):** el documento pone `domain/` y `data/` dentro de
cada función. Como hay **una sola base de datos** y las entidades las usan
varias funciones (un `EventoTurno` lo leen captura, estadísticas y lineup),
propongo un núcleo compartido en vez de que unas funciones importen las
carpetas de otras. Las funciones conservan su `domain/` para lo que es solo
suyo (la máquina de estado vive en `captura/domain`, la calculadora en
`estadisticas/domain`). Si prefieres seguir 8.2 al pie de la letra, se puede,
a costa de dependencias cruzadas.

Las skills `flutter-clean-arch` y `flutter-di` proponen otra estructura
(módulos, `flutter_injections`, Cubit, Melos). **No las sigo en esos puntos**:
uso solo sus principios (capas, estados sellados, pruebas).

### 3.3 Estado, inyección y errores

- **Riverpod 3** sin generación de código. `Notifier` por pantalla; `family`
  por `juegoId` en captura.
- **Inyección** = proveedores. En pruebas se sobrescribe `databaseProvider`
  con una base en memoria.
- **Estados** de pantalla: `sealed class` (cargando, datos, vacío, error). Sin
  `freezed`: menos dependencias y menos `build_runner` (que ya necesita Drift).
- **Errores:** `sealed class Falla` (datos, validación, regla de juego). La
  interfaz nunca muestra una excepción; mensajes en español que dicen qué pasó
  y cómo corregirlo.
- **Guardado de un turno (8.6):** cada acción se escribe en una transacción
  antes de dar el turno por registrado. Si falla, el estado se conserva en
  memoria, se reintenta y se avisa. Nunca se pierde un turno.

### 3.4 Navegación `[RECOMENDADO]`

`go_router` con `StatefulShellRoute.indexedStack` (cada pestaña conserva su
estado).

| Ruta | Pantalla |
|---|---|
| `/inicio`, `/juegos`, `/equipo`, `/stats`, `/lineup` | Las 5 pestañas |
| `/juegos/nuevo`, `/juegos/:id` (detalle/box score), `/juegos/:id/editar` | Apiladas |
| `/juegos/:id/captura` | Captura en vivo, sin barra inferior |
| `/equipo/jugador/nuevo`, `/equipo/jugador/:id` | Alta y perfil |
| `/stats/exportar/:juegoId` | Exportar o compartir |
| `/bienvenida`, `/sesion`, `/ajustes` | Primer uso, sesión, ajustes |

Redirección: sin equipo creado → `/bienvenida`. Se admiten enlaces profundos
(útiles en pruebas). El botón "Anotar juego" de Inicio usa el valor por
defecto de 5.1: abre la captura si hay un juego programado con orden al bat
listo; si no, lleva a "Nuevo juego".

### 3.5 Localización

`flutter_localizations` + `intl`, ARB solo en español de México. Las cadenas
no viven en los widgets. Verificar la configuración de `l10n.yaml` en Flutter
3.47: la skill instalada menciona `synthetic-package`, opción que hay que
comprobar si sigue vigente.

---

## 4. Dominio deportivo

### 4.1 Máquina de estado del juego `[RECOMENDADO]` (Dart puro)

- `EstadoJuego`: entrada, mitad, outs, corredores por base, índice del
  bateador, carreras propias y del rival.
- `aplicarResultado(estado, resultado, {correcciones})` devuelve el nuevo
  estado, las carreras anotadas y los movimientos de cada corredor.
- Reglas de avance de 6.3 (1B/2B/3B/HR/BB/Error/K/Out), tercer out limpia
  bases y cambia de mitad.
- **El evento guarda los movimientos ya resueltos**, no solo el resultado.
  Así corregir a mano un corredor queda registrado y un cambio futuro de
  reglas no reescribe juegos pasados. Una prueba recalcula cada evento con la
  regla estándar y compara.
- **Deshacer** = marcar el último evento como eliminado y recalcular el estado
  repitiendo los eventos restantes. Rehacer no entra en v1.
- RBI `[POR CONFIRMAR]`: carreras anotadas en la jugada, excluyendo error y
  doble play. Se confirma con el usuario antes de la fase 6e.

### 4.2 Estadísticas

`CalculadoraEstadisticas.calcular(eventos) → EstadisticasResumen`. Fórmulas de
6.1; "—" cuando no hay datos (nunca `.000`). Se leen los eventos filtrados
(modalidad, temporada, últimos 5 juegos) y se calcula en Dart. Con el volumen
amateur (cientos de eventos por temporada) no hace falta caché; se añade si el
perfil en modo profile lo pide.

### 4.3 Resultados extra (D5) `[POR CONFIRMAR]`

El esquema guarda el resultado como texto con códigos estables, así que añadir
resultados no exige migración. Propuesta: HBP, SF y FC en la fase 6h; sin ellos
un *fielder's choice* se registraría como out o error y distorsiona AVG y OBP.
Cambia la fórmula de OBP a `(H+BB+HBP)/(AB+BB+HBP+SF)` y modifica el enum del
UML entregado.

---

## 5. Esquema de base de datos v1

Todas las tablas llevan `id` (UUID en texto), `creado_en`, `actualizado_en` y
`eliminado_en` (borrado lógico), en milisegundos UTC. Enums como texto con
códigos estables. Llaves foráneas activadas.

| Tabla | Columnas (además de las comunes) |
|---|---|
| `equipo` | nombre, tipo_juego *(modalidad por defecto)* |
| `jugador` | equipo_id, nombre, posicion, numero *(nulo permitido)* |
| **`temporada`** *(nueva)* | equipo_id, nombre, activa |
| `juego` | equipo_id, **temporada_id** *(nulo en amistosos)*, **categoria** (TEMPORADA/AMISTOSO), **tipo_juego**, rival, **fecha_hora**, **lugar**, estado, **somos_locales**, **entradas_programadas** (7), **bateadores_en_orden** (9), iniciado_en, finalizado_en |
| **`asistencia`** *(nueva)* | juego_id, jugador_id, presente · clave (juego_id, jugador_id) |
| `alineacion` | juego_id *(único: 1 a 1)* |
| `alineacion_jugador` | alineacion_id, jugador_id, orden · únicos (alineacion_id, orden) y (alineacion_id, jugador_id) |
| `evento_turno` | juego_id, **secuencia**, jugador_id, resultado, entrada, **mitad**, **outs_antes**, **outs_generados**, carreras_anotadas, **carreras_impulsadas**, **movimientos** (JSON), marca_tiempo · único (juego_id, secuencia) |
| **`carrera_rival`** *(nueva)* | juego_id, entrada, carreras · único (juego_id, entrada) |
| **`preferencia`** *(nueva)* | clave, valor *(ajustes locales)* |

Índices: `evento_turno(juego_id)`, `evento_turno(jugador_id)`,
`jugador(equipo_id)`, `juego(equipo_id, fecha_hora)`.

### Cómo se resuelven las brechas de 7.3

| Brecha | Resolución propuesta |
|---|---|
| 1. Tipo de juego solo en `equipo` | `juego.tipo_juego`; `equipo.tipo_juego` pasa a ser la modalidad por defecto |
| 2. Filtro Temporada/Amistosos | `juego.categoria` + tabla `temporada` (sin ella, "Temporada" mezclaría años) |
| 3. Campo ("Campo 2") | `juego.lugar` |
| 4. Marcador por entrada y cierre | `carrera_rival` por entrada; las carreras propias por entrada salen de `evento_turno`; `entradas_programadas` en `juego`; el cierre es manual (el entrenador pulsa "Terminar juego") porque misericordia y tiempo límite varían |
| 5. Reconstruir y deshacer | `secuencia`, `mitad`, `outs_antes/generados`, `movimientos` (JSON con el destino de cada corredor, incluidas correcciones manuales) y borrado lógico |
| 6. Usuarios | **Sin tabla** en v1 (alcance local). Sesión local mediante `AuthRepository`; al llegar la nube se añade el propietario por migración |
| 7. Asistencia | tabla `asistencia` |

**Brechas nuevas que encontré:**

- **8. Local o visitante.** La captura necesita saber si bateamos en la alta o
  en la baja. Propongo un selector en "Nuevo juego" (`somos_locales`), con
  "Local" por defecto. No está en el diseño.
- **9. Bateadores en el orden y entradas** configurables por juego (6.6).

### Decisión sobre el marcador

Las clases `Juego.carrerasNosotros` y `carrerasRival` del UML se **derivan**
(suma de eventos y de `carrera_rival`) en vez de guardarse como columnas: así
no pueden quedar desincronizadas tras un deshacer. En el UML pasan a ser
atributos calculados, y se actualiza en la etapa 10.

### Qué queda fuera del esquema v1

Posición defensiva por juego, dirección de la bola y notas (nivel de captura
"Detallado"), jugadas sin turno (robos, wild pitch, cambios) y tabla de
usuarios. Todo se añade con una migración cuando se decida; no se reserva
nada hoy.

### Cambios al UML entregado (actualizar en la etapa 10)

`Juego` (atributos nuevos, marcador derivado), `EventoTurno` (campos nuevos),
y clases nuevas `Temporada`, `Asistencia`, `CarreraRival`. `RepositorioSQLite`
genérico se sustituye por repositorios por agregado (juego, jugador, evento)
sobre Drift; el nombre `IRepositorio<T>` se conserva solo si lo prefieres.

---

## 6. Paquetes (D8)

Resolución comprobada con `flutter pub add --dry-run` el 2026-11-23: todas
resuelven juntas con Flutter 3.47.6. **Ninguna está añadida todavía.** También
comprobé en un proyecto desechable que Drift con `build_runner` y una prueba
de base en memoria funcionan en esta máquina (generación: 71 s).

| Paquete | Versión | Para qué | Licencia / mantenimiento |
|---|---|---|---|
| `flutter_riverpod` | 3.5.0 | Estado e inyección | MIT · 140/160 pts |
| `go_router` | 18.1.4 | Navegación | BSD-3 · publicado por flutter.dev |
| `drift`, `drift_flutter` | 2.35.4, 0.3.1 | SQLite | MIT · 160/160 pts |
| `drift_dev`, `build_runner` (dev) | 2.35.3, 2.17.1 | Generación de código | *sin verificar* |
| `uuid` | 4.6.0 | Identificadores | *sin verificar* |
| `intl`, `flutter_localizations` | 0.20.3, SDK | Español de México | *sin verificar* (intl lo publica el equipo de Dart) |
| `path_provider` | 2.1.6 | Rutas de archivos | *sin verificar* (flutter.dev) |
| `share_plus` | 13.3.1 | Compartir box score (fase 6g) | BSD-3 · 140/160 pts |
| `pdf` | 3.13.1 | PDF del box score (fase 6g) | *sin verificar* (la búsqueda falló) |

Las licencias y el mantenimiento marcados "sin verificar" los reviso antes de
añadir cada paquete. Se añaden **por fase**, no todos hoy. No uso `freezed`,
`mocktail` ni `fl_chart` (gráfica propia ya hecha).

Aviso técnico: la resolución arrastra `sqlite3_flutter_libs`, que aparece
marcado "+eol" (paquete en retiro). La prueba en memoria funciona en Windows;
**no he compilado todavía para Android**, así que lo verifico en la fase 6a.

---

## 7. Autenticación (D6) `[POR CONFIRMAR]`

Por defecto de 8.9: `AuthRepository` abstracto y pantalla de sesión real.

- **Opción A (recomendada):** pantalla con correo y contraseña, y un aviso
  permanente "Modo local: sin cuenta ni verificación. Tus datos se quedan en
  este teléfono". La implementación se llama `LocalAuthRepository` y está
  marcada como demostración en el código y en la interfaz. Al llegar una
  nube se cambia la implementación sin tocar pantallas.
- **Opción B:** sin campos de contraseña; solo "Continuar sin cuenta" y el
  nombre del entrenador. Más honesto hoy, pero no es la pantalla de inicio de
  sesión que pediste.

En ambas, ninguna contraseña se guarda ni se valida: no se simula seguridad.

---

## 8. Fases de la etapa 6 (estimación gruesa)

La fecha límite real sigue `[POR CONFIRMAR]`; las semanas son un orden de
magnitud para ~4 meses, no un compromiso. Cada fase termina con
`dart format`, `flutter analyze`, `flutter test` y revisión visual.

| Fase | Contenido | Skills que usaré | Semanas |
|---|---|---|---|
| 6a | Dependencias, base Drift v1, migraciones, repositorios, proveedores, router con las 5 pestañas y estados vacíos, localización | `flutter-setup-declarative-routing`, `flutter-setup-localization`, `flutter-apply-architecture-best-practices` | 1.5 |
| 6b | Dominio puro: enum de resultados, máquina de estado, calculadora, con pruebas hechas a mano | `dart-add-unit-test`, `dart-use-pattern-matching`, `dart-collect-coverage` | 1.5 |
| 6c | Primer uso, equipo y jugadores (alta, edición, baja con confirmación) | `flutter-building-forms`, `flutter-improving-accessibility`, `flutter-add-widget-test` | 1 |
| 6d | Juegos: lista, nuevo, asistencia, orden al bat (arrastrar), programar, iniciar, cancelar | `flutter-building-forms`, `flutter-custom-design-system` | 2 |
| 6e | Captura en vivo: resultados, corredores, deshacer, marcador rival, terminar juego, detalle del juego (box score) | `flutter-custom-design-system`, `flutter-concurrency`, `flutter-add-integration-test` | 3 |
| 6f | Estadísticas, gráficas, perfil del jugador, Inicio, Fastpitch/Slowpitch en filtros | `flutter-build-responsive-layout`, `flutter-fix-layout-issues` | 2 |
| 6g | Exportar y compartir el box score (imagen y PDF) | `flutter-native-ui`, `dart-write-documentation` | 1 |
| 6h | Resultados extra (HBP, SF, FC) y reglas por modalidad, si apruebas D5 | `dart-add-unit-test` | 1 |
| 6i | Sesión local y ajustes | `flutter-building-forms` | 1 |

Después: etapas 7 a 10 (revisión visual, pruebas, optimización, cierre),
unas 3–4 semanas. Total aproximado: 17 semanas. Si el plazo es menor, el
primer recorte es 6g y 6h.

**Animaciones** (corredor que se mueve, conteo de outs, cambio de cifras) se
hacen en 6e. `flutter-native-ui` y `ui-ux-pro-max` las orientan.

### Integración continua y flavors

CI con GitHub Actions y variantes `dev`/`prod` son `[RECOMENDADO]` en el
documento, pero no sé si usarás GitHub (pregunta 10). Propongo **aplazarlos**
hasta que exista un remoto y una nube; no aportan nada en un proyecto local.

---

## 9. Riesgos y verificaciones pendientes

1. **Emulador Android sin verificar.** Hasta ahora solo vi la app en Chrome.
   Hay que comprobar si el Pixel funciona antes de la fase 6e (captura en
   vivo), que es la que más depende de la sensación táctil. iOS no se puede
   verificar en Windows.
2. **Contraste de los pills verde y rojo** (hallazgo de la etapa 4): sigue
   abierto hasta que decidas.
3. **Reglas de tu liga** (pregunta 6): entradas, orden de bateo, misericordia,
   HBP, SF, FC, doble play, robos en slowpitch. Las necesito antes de la
   fase 6b; hasta entonces uso 7 entradas y orden de 9.
4. **PATH de Flutter** sigue sin configurar en tu terminal.
5. **Paquetes sin licencia verificada** (sección 6).
6. **Rendimiento de `build_runner`:** 71 s para un esquema mínimo; con el
   esquema real subirá. Se usa `build_runner watch` durante el desarrollo.

---

## 10. Preguntas abiertas con valor por defecto

Las 13 de la sección 15 del documento siguen con los valores por defecto que
aprobaste. Se suman estas, ligadas a este plan:

| # | Pregunta | Por defecto |
|---|---|---|
| P1 | D5: ¿añadir HBP, SF y FC? | Sí, en la fase 6h |
| P2 | D6: ¿opción A o B para la sesión? | A |
| P3 | D7: ¿qué muestra Lineup en v1? | Editor manual del orden |
| P4 | ¿Selector Local/Visitante en "Nuevo juego"? | Sí, "Local" por defecto |
| P5 | ¿Tabla `temporada` desde el inicio? | Sí |
| P6 | Pills de éxito/peligro: ¿texto más claro para llegar a AA? | Sí, solo en el texto del pill |
| P7 | ¿Reglas de RBI? | Carreras de la jugada, sin error ni doble play |
