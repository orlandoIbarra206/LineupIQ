# 0007 · Estadísticas, perfil del jugador e Inicio (fase 6f)

Estado: implementado, probado con widgets y de punta a punta, y verificado en el
emulador Android. El teléfono recibió la versión nueva pero no se manejó (ver
Evidencia).

## Qué hay

- **Pestaña Stats.** AVG, OBP, SLG y OPS del equipo (OPS resaltada), cuántos
  turnos y juegos respaldan los números, y la gráfica **AVG por semana** con su
  cambio frente a la semana anterior (`+.250` en verde, `−.167` en rojo, "Sin
  cambio" en neutro). Con menos de dos semanas con turnos no se dibuja una
  tendencia que no existe: se explica qué hace falta.
- **Filtros** (compartidos en toda la app):
  - **Temporada** (juegos de categoría Temporada), **Últimos 5** (los cinco
    juegos de temporada más recientes) y **Amistosos**.
  - **Modalidad** (Todas / Fastpitch / Slowpitch). Solo se ofrece cuando hay
    juegos de las dos modalidades en el alcance elegido (o ya hay una elegida,
    para poder quitarla); si no, es ruido.
- **Equipo.** Cada jugador muestra su AVG a la derecha, de mayor a menor; quien
  aún no ha bateado muestra "—" y queda al final. El mejor va en color de acento.
  Una leyenda dice qué filtro se está viendo ("AVG: Temporada · Fastpitch").
  Tocar una fila ya no abre el editor sino el **perfil**.
- **Perfil de jugador** (`/equipo/jugador/:id`): AVG con la insignia "Mejor del
  equipo", sus números (AB, H, HR, RBI, BB, K), la **tendencia** (AVG acumulado
  juego a juego), y **Slowpitch frente a Fastpitch** (AVG y OPS). "Editar
  jugador" abre el formulario de siempre; al guardar se vuelve al perfil y al
  eliminar, a la plantilla.
- **Inicio.** Saludo según la hora ("Buenos días / Buenas tardes / Buenas noches,
  coach") y fecha; el **próximo juego** con "Anotar juego" (o "Continuar captura"
  si hay uno en curso); **Récord, AVG y OPS**; el **líder de bateo** con una
  barra proporcional a su AVG; y el **último juego** (resultado, marcador y quién
  conectó más hits), que abre su detalle.

## Decisiones

1. **Un solo filtro para toda la app** (`filtroStatsProvider`). Así un mismo
   número no cambia de una pantalla a otra, y cada pantalla que depende de él lo
   rotula (Equipo, perfil e Inicio dicen "Temporada · Fastpitch" cuando aplica).
   Se encontró al revisar en el emulador que el rótulo omitía la modalidad.
2. **Qué cuenta en cada alcance** `[PROPUESTO]`: Temporada y Últimos 5 usan solo
   juegos de temporada; Amistosos, solo amistosos. "Últimos 5" aplica primero la
   modalidad y luego toma los cinco más recientes. Los amistosos no mezclan los
   números oficiales, pero se pueden ver (si no, un equipo que solo juega
   amistosos nunca vería estadísticas).
3. **Qué juegos entran.** Los que ya empezaron (en curso o finalizados) y tienen
   algo anotado: un juego terminado sin un solo turno ni carrera no es un "0 a
   0" real, así que no cuenta para el récord ni los promedios. Los turnos de un
   juego en curso sí cuentan para los promedios; el récord solo cuenta los
   finalizados.
4. **Líder de bateo y "mejor del equipo"** `[PROPUESTO]`: hace falta un mínimo de
   **3 turnos oficiales al bat**. Sin él, un 1 de 1 (1.000) taparía a quien
   batea bien de verdad. Con empate manda quien tiene más turnos y, si persiste,
   el id (el resultado siempre es el mismo). Si nadie llega, Inicio lo dice en
   vez de inventar un líder.
5. **AVG por semana** es literal: el AVG de los turnos de cada semana (lunes a
   domingo, hora local), no acumulado. Una semana sin turnos oficiales (solo
   bases por bolas) no pone un punto. Se dibujan las últimas 8 semanas. Con pocos
   turnos por semana es ruidoso; por eso el perfil usa el AVG **acumulado**.
6. **Próximo juego** `[PROPUESTO]`: uno en curso (el más reciente) gana a todo;
   si no, el programado más próximo desde hoy; si ya no queda ninguno por venir,
   el programado pasado más reciente (se permite programar fechas pasadas para
   registrar un juego que ya se jugó). "Anotar juego" inicia el juego y abre la
   captura; sin orden al bat explica qué falta y ofrece armarlo.
7. **Sin dato no es cero.** AVG, OBP, SLG y OPS sin turnos oficiales se muestran
   "—", nunca `.000`. Los conteos (AB, H…) sí son ceros reales y solo aparecen
   cuando el jugador tiene turnos.
8. **Todo se deriva de los turnos guardados**; nada se almacena. Dos consultas
   nuevas del repositorio traen los turnos y las carreras del rival de todos los
   juegos del equipo (con su prueba), y de ahí se calcula en Dart puro.
9. **Accesibilidad.** Las tarjetas se leen con su nombre completo ("Promedio de
   bateo .250"), cada fila de la plantilla con su AVG, la gráfica y el rombo
   tienen nodo propio, y las siglas (AB, RBI…) tienen su lectura en español.
   `LiqMetricCard` reduce la cifra si no cabe en vez de partirla.

## Pendiente de confirmar

- **Mínimo de 3 turnos** para el líder, y qué cuenta en "Últimos 5": se
  propusieron; la liga puede preferir otros.
- **"Comparar con otro jugador"** (del diseño del perfil) no está: el documento
  maestro lo marca como futuro y el prototipo solo mostraba "próximamente". No
  se dejó un botón que no hace nada.
- **"Exportar box score"** (fila de Stats en el diseño) llega con la fase 6g.
- **Siglas** AB, H, RBI, BB, K y AVG, OBP, SLG, OPS siguen las del documento
  maestro; no se tradujeron.

## Defectos encontrados al probar (y corregidos)

- **Pruebas colgadas:** con Inicio ya escuchando la lista de juegos, sembrar
  varios cambios seguidos desde `tester.runAsync` no terminaba nunca (reloj
  falso contra consultas de Drift). Es un efecto de las pruebas, no de la app
  (la prueba de integración con reloj real lo atraviesa sin problema); se resolvió
  con un ayudante que corre el trabajo como lo haría la app y deja avanzar el
  reloj entre cuadros.
- **Rótulo sin modalidad** en Equipo y el perfil (ver decisión 1).
- **La gráfica y el rombo se fundían con los textos vecinos** en el árbol de
  accesibilidad; ahora cada uno tiene su propio nodo.
- **Las filas de la plantilla se leían dos veces** (la etiqueta y su texto).

## Evidencia

- **324 pruebas en verde** (eran 238 al cerrar la 6e) y `flutter analyze` sin
  avisos. Nuevas: dominio (juegos con turnos, filtros,
  récord, líder, serie semanal, tendencia, destacado, próximo juego, formato del
  cambio) y repositorio (turnos y carreras por equipo); y de widgets: Stats con
  filtros y gráfica, Equipo con AVG ordenado y resaltado, perfil completo, Inicio
  en todos sus estados, rótulos del filtro, y accesibilidad (áreas táctiles y
  etiquetas a 360×640, 390×844 y 430×932; texto al 200 % sin desbordes).
- **Prueba de integración** (`integration_test/juego_completo_test.dart`) ahora
  también recorre Stats, Equipo, el perfil e Inicio con lo capturado: pasa en el
  emulador en 24 s.
- **Emulador Pixel 10 Pro XL, con capturas:** Inicio con récord, AVG, OPS, líder
  ("Nadie llega todavía a 3 turnos") y último juego; Stats con una y con dos
  semanas (gráfica de 16 a 23 nov con `+.625`) y el filtro de modalidad
  aparecido al haber un juego de Fastpitch; Equipo con AVG; el perfil de Ana con
  sus números, la tendencia explicada y Slowpitch/Fastpitch (con "—" donde no
  hay juegos); y el filtro Fastpitch que cambió Stats, Equipo e Inicio.
- **No verificado:** iOS (sin Mac); el teléfono (recibió la versión, no se
  manejó); rendimiento con cientos de turnos (el cálculo es en Dart, sin caché,
  como se planeó); un líder real de bateo en el emulador (los datos de ejemplo
  no llegan a 3 turnos por jugador; sí lo cubren las pruebas).
