# 0003 · Lógica del juego y estadísticas (fase 6b)

Estado: implementado y probado. Es Dart puro: no importa Flutter ni Drift.

## Dónde está

- `lib/features/captura/domain/`: `SituacionJuego` y `Bases`, `Jugada`,
  `MaquinaJuego` (reglas), `Marcador`.
- `lib/features/estadisticas/domain/`: `EstadisticasResumen`,
  `CalculadoraEstadisticas`, `formatearPromedio`.
- Pruebas: `test/features/captura/domain/` y `test/features/estadisticas/domain/`.

## Cómo funciona

1. `MaquinaJuego.resolver(situación, resultado, bateador, {corrección})` →
   `Jugada` (destino de cada corredor, outs, carreras, impulsadas).
2. `MaquinaJuego.construirEvento(...)` arma el `NuevoEventoTurno` que se guarda.
3. **La situación nunca se guarda**: `MaquinaJuego.derivar(eventos)` la recalcula
   desde los eventos vigentes. Deshacer = quitar el último evento y volver a
   derivar. El marcador (`Marcador.de`) también se deriva.

## Reglas estándar (documento maestro, 6.3)

| Resultado | Corredores | Bateador | Outs |
|---|---|---|---|
| Sencillo, Error | Cada uno avanza 1 base | A 1B | — |
| Doble | Cada uno avanza 2 | A 2B | — |
| Triple | Todos anotan | A 3B | — |
| Jonrón | Todos anotan | Anota | — |
| Base por bolas | Solo los forzados (cadena continua desde 1B) | A 1B | — |
| Ponche, Out | Se quedan | Sale | +1 |

Al tercer out se limpian las bases, los outs vuelven a 0 y sube la entrada.

## Decisiones tomadas

1. **Solo se modela nuestra mitad.** La entrada sube cuando termina nuestra
   mitad; la mitad nunca cambia (`Juego.nuestraMitad`). De la mitad del rival
   solo se guardan las carreras por entrada.
2. **Los movimientos guardados son la fuente de verdad.** Un cambio futuro de
   reglas no reescribe juegos pasados. `aplicarEvento` rechaza (con
   `FallaRegla`) un evento que no encaje con la situación: datos dañados se
   muestran como error, no se ocultan.
3. **Correcciones manuales** (doble play, corredor que se queda): reemplazan los
   movimientos de los *corredores*; el destino del bateador lo fija el
   resultado. Se rechaza: dos corredores en una base, retroceder, rebasar a
   otro, movimientos que faltan o sobran, más de 3 outs, y una carrera en la
   jugada en que el bateador hace el tercer out.
4. **Tercer out de un corredor:** las carreras de esa jugada cuentan según lo
   que indique el entrenador (no se modela la regla de tiempo de la jugada).
5. **Carreras impulsadas** `[POR CONFIRMAR]`: las carreras anotadas en la
   jugada, salvo error o doble play (2 o más outs en la jugada). El bateador de
   un jonrón se cuenta a sí mismo.
6. **Promedios sin datos son `null`**, y se muestran "—": AVG y SLG con 0 turnos
   oficiales; OBP con 0 turnos y 0 bases por bolas; OPS si falta alguno. Un
   `.000` real (0 hits en 3 turnos) sí se muestra `.000`.
7. **Formato:** tres decimales y sin cero inicial (`.312`); un valor de 1 o más
   conserva el entero (`1.143`). Redondea el empate hacia arriba (5/16 → `.313`).

## No modelado todavía

- HBP, elevado de sacrificio y *fielder's choice* (fase 6h; cambian OBP).
- Ponche con tercera strike no atrapada, robos, wild pitch, cambios de jugador.
- Regla de misericordia y fin automático del juego: el entrenador lo termina.
- Reglas propias de la liga del usuario (pregunta 6): se usaron 7 entradas y
  orden de 9 como valores por defecto; esta fase no depende de ellos.

## Evidencia

- 105 pruebas en verde, `flutter analyze` sin avisos.
- Cobertura de líneas de los archivos de esta fase: 100 % (una rama inalcanzable
  está marcada con `coverage:ignore`).
- Casos calculados a mano: ejemplo de 8 turnos (AVG .571, OBP .625, SLG 1.143,
  OPS 1.768), secuencia de 12 jugadas con tercer out y cambio de entrada,
  y 192 combinaciones (8 configuraciones de bases × 8 resultados × 3 cantidades
  de outs) que verifican que ningún jugador desaparece.
