# 0002 · Fundaciones (fase 6a)

Estado: implementado. Plan de referencia: `docs/plan-etapa-5.md`.

## Qué hay

- **Dominio** (`lib/core/domain`): entidades inmutables, enums con código de
  texto estable, interfaces de repositorio. Dart puro: no importa Flutter.
- **Datos** (`lib/core/data`): esquema Drift v1 con 10 tablas, cinco
  repositorios, conversores fila ↔ entidad. `PRAGMA foreign_keys = ON` al abrir.
- **Errores** (`lib/core/errors`): `Falla` sellada (validación, regla,
  no encontrado, datos).
- **App** (`lib/app`): proveedores Riverpod, `go_router` con las 5 pestañas,
  redirección según datos (carga, error, primer uso, pestañas).
- **Localización**: ARB en español de México (`lib/core/l10n`).
- **Primer uso mínimo**: "Crea tu equipo" funciona de punta a punta (pantalla →
  ViewModel → repositorio → base → router). La fase 6c lo completa con jugadores.

## Decisiones de implementación

1. **El texto de los pills de éxito y peligro usa `successOnTint` y
   `dangerOnTint`**, más claros que el verde y el rojo base (5.2:1 frente a
   4.41 y 3.55). Aprobado por el usuario. El verde y el rojo base siguen para
   barras, iconos y cifras grandes.
2. **Secuencia de eventos**: se calcula con el máximo *incluidos* los eventos
   deshechos, así no se reutiliza y la restricción única
   `(juego_id, secuencia)` se cumple siempre.
3. **Deshacer y carreras del rival solo en juegos en curso.** Corregir un juego
   ya finalizado se decide cuando se diseñe el detalle del juego (fase 6e).
4. **`alineacion_jugador` se borra de verdad al reemplazar el orden** (se
   reescribe completo). El resto de tablas usa borrado lógico. Si se añade
   sincronización, esta tabla necesitará lápidas.
5. **El marcador no se guarda**: se derivará de los eventos y de
   `carrera_rival` (decisión D3 del plan).
6. **Código generado fuera de git** (`*.g.dart` y `lib/core/l10n/generated/`).
   Se recrea con `dart run build_runner build` y `flutter gen-l10n`
   (ver `README.md`).
7. **Posición del jugador** sigue siendo texto libre; se tipa en la fase 6c.

## Verificación en Android (2026-11-23)

Compilado e instalado en el emulador Pixel 10 Pro XL (Android 17, API 37). Se
creó un equipo desde "Crea tu equipo", se cerró la app a la fuerza y al
reabrirla fue directo a Inicio: la base SQLite persiste. Revisado con capturas
de pantalla del emulador. Solo se probó ese flujo; no se probó en un teléfono
físico.

## Limitaciones conocidas

- **Web no está configurada para la base de datos.** Drift en web requiere
  archivos WASM adicionales que no se añadieron (no lo he probado). La app
  apunta a Android e iOS; Chrome solo sirve para ver el catálogo en debug.
- **iOS sin verificar** (no se puede compilar desde Windows).
