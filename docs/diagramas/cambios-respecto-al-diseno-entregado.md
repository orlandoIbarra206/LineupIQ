# Cambios respecto al diseño entregado (UML, esquema y reglas)

El documento maestro (secciones 6 y 7) pedía **mantener los nombres de los UML
entregados al profesor o actualizar los diagramas y avisar**. Esta es la lista de
lo que cambió al implementar, para que los UML entregados se puedan actualizar con
ella. Los diagramas al día están en esta misma carpeta.

> **Los diagramas originales no están en el repositorio**: esta lista se armó
> contra las tablas del documento maestro (7.1, 7.2, 6.1 y 6.2).

## Clases (documento maestro 7.1)

| Clase entregada | Qué pasó | En el código |
|---|---|---|
| `Equipo` (id, nombre, tipoJuego) | **Igual.** Los métodos `agregarJugador` y `listarJugadores` pasan al repositorio | `Equipo`, `JugadorRepositorio` |
| `Jugador` (id, nombre, posicion, numero) | **Igual**, más `equipoId`. Los `calcularAVG/OBP/SLG/OPS` pasan a la calculadora | `Jugador`, `CalculadoraEstadisticas` |
| `Juego` | **Ampliado.** `fecha` → `fechaHora`. `carrerasNosotros` y `carrerasRival` **no se guardan**: se derivan (`Marcador`). Se agregan: `equipoId`, `temporadaId`, `categoria`, `tipoJuego`, `lugar`, `somosLocales`, `entradasProgramadas`, `bateadoresEnOrden`, `iniciadoEn`, `finalizadoEn`. `iniciar()` y `cerrar()` pasan a `JuegoRepositorio.cambiarEstado`; `registrarCarreraRival()` a `EventoRepositorio.establecerCarrerasRival` | `Juego`, `Marcador` |
| `Alineacion` (id, orden) | **Igual**, más `juegoId`; `orden` es `jugadorIds`. `aplicar()` no existe: la captura usa la lista directamente | `Alineacion` |
| `EventoTurno` (id, resultado, carrerasAnotadas, entrada, timestamp) | **Ampliado:** `secuencia`, `juegoId`, `jugadorId`, `mitad`, `outsAntes`, `outsGenerados`, `carrerasImpulsadas` y los `movimientos` de cada corredor | `EventoTurno`, `MovimientoCorredor` |
| `CalculadoraEstadisticas` | **Igual** (`calcular(eventos)`), más `porJugador` y `carrerasAnotadasPorJugador` | `CalculadoraEstadisticas` |
| `EstadisticasResumen` (avg, obp, slg, ops) | **Ampliado** con los conteos (sencillos, dobles… golpeados, sacrificios, selecciones, robos, atrapado robando) y `alBat`, `hits`, `basesTotales` | `EstadisticasResumen` |
| `IRepositorio<T>` y `RepositorioSQLite` | **Reemplazados** por repositorios específicos por agregado (equipo, jugador, juego, temporada, evento, preferencia, autenticación), cada uno con su implementación Drift. Justificación: cada agregado tiene operaciones propias (deshacer el último evento, observar el equipo activo…) y se prueba por separado | `*Repositorio`, `Repositorio*Drift` |
| `MotorSugerencia` y `MotorSugerenciaMonteCarlo` | **No implementados.** El sugeridor de alineación quedó fuera del alcance acordado; la pestaña Lineup es una pantalla reservada | — |

**Clases nuevas** que no estaban en el diseño: `Temporada`, `MovimientoCorredor`,
`CarreraRival`, `NuevoJuego`, `NuevoEventoTurno`; la lógica pura `MaquinaJuego`,
`SituacionJuego`, `Bases`, `Jugada`, `Marcador`, `VistaCaptura`; las reglas de la
liga `ReglasModalidad` y `Misericordia`; y todo lo de cuenta y seguridad
(`EstadoAcceso`, `Credencial`, `LlaveDeDatos`, `PoliticaIntentos`, `Falla`…).

**Enumeraciones:** `EstadoJuego` y `TipoJuego` **iguales**. `TipoResultado` pasa
de 8 a **13** valores (ver abajo). Nuevas: `CategoriaJuego`, `Posicion`, `Mitad`,
`UbicacionCorredor`.

## Esquema relacional (documento maestro 7.2)

| Tabla entregada | Qué pasó |
|---|---|
| `equipo` | **Igual** |
| `jugador` | **Igual** |
| `juego` | **Ampliada** con `temporada_id`, `categoria`, `tipo_juego`, `lugar`, `somos_locales`, `entradas_programadas`, `bateadores_en_orden`, `iniciado_en`, `finalizado_en`. **Sin** `carreras_nosotros` ni `carreras_rival` (se derivan) |
| `alineacion` | **Igual** (una por juego, única) |
| `alineacion_jugador` | **Igual**, con orden único y jugador único por alineación |
| `evento_turno` | **Ampliada:** `secuencia` (única por juego), `mitad`, `outs_antes`, `outs_generados`, `carreras_impulsadas`, `movimientos` (JSON) |
| — | **Nuevas:** `temporada`, `asistencia`, `carrera_rival`, `preferencia` |

Además todas las tablas (menos `preferencia`) llevan `creado_en`,
`actualizado_en` y `eliminado_en` (borrado lógico).

### Las brechas del documento maestro (7.3), una por una

| # | Brecha | Resolución |
|---|---|---|
| 1 | El tipo de juego vivía solo en `equipo` | `juego.tipo_juego` |
| 2 | Faltaba categoría (Temporada / Amistosos) y temporada | `juego.categoria` y `temporada` |
| 3 | Faltaba el lugar | `juego.lugar` |
| 4 | Faltaban carreras del rival por entrada y número de entradas | `carrera_rival` y `juego.entradas_programadas` |
| 5 | `evento_turno` no reconstruía el estado ni permitía deshacer | `secuencia`, `entrada`, `mitad`, `outs_*` y `movimientos` (JSON) |
| 6 | No había tabla de usuarios | **No hay tabla.** La cuenta es local y vive en `acceso.json`, fuera de la base cifrada, porque hace falta leerla antes de abrirla |
| 7 | Asistencia a cada juego | tabla `asistencia` |

## Fórmulas y resultados (documento maestro 6.1 y 6.2)

| Tema | Entregado | Ahora |
|---|---|---|
| OBP | (H + BB) / (AB + BB) "sin HBP ni SF mientras no existan" | **(H + BB + HBP) / (AB + BB + HBP + SF)** (existen desde la fase 6h) |
| AB | 1B, 2B, 3B, HR, K, Out y Error | Igual, y además **FC cuenta como AB sin hit**; **BB, HBP y SF no cuentan** |
| AVG, SLG, OPS | H/AB, TB/AB, OBP+SLG | **Iguales.** Sin datos se muestra "—", nunca `.000` |
| `TipoResultado` | 8 valores | **13:** se agregan `BATEADOR_GOLPEADO` (HBP), `ELEVADO_SACRIFICIO` (SF), `JUGADA_SELECCION` (FC), y los dos de un corredor, que **no son turno al bat**: `ROBO_BASE` (SB) y `ATRAPADO_ROBANDO` (CS) |
| Doble play y toque de sacrificio | Faltaban | Siguen sin resultado propio: el doble play se captura con "Out" y la corrección a mano |

### Avance de corredores (6.3)

Igual para los 8 resultados originales. Agregados: **HBP** avanza como una base por
bolas; **SF** anota al de tercera y el bateador es out; **FC** saca al corredor más
adelantado y el bateador llega a primera (se corrige a mano si la defensa eligió
otra cosa); **robo**: un corredor avanza una base si la siguiente está libre (desde
tercera anota), o es out; no cambia el bateador.

### Reglas por modalidad (6.6)

Antes `[POR CONFIRMAR]`, ahora **confirmadas por el usuario**: 7 entradas, 10
bateadores en el orden, sin bateador designado, con robos y misericordia de 15
carreras al completar la 3.ª entrada y de 10 al completar la 5.ª. Fastpitch y
Slowpitch comparten las mismas reglas. (Detalle en la decisión `0011`.)
