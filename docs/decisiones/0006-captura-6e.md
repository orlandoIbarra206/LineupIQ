# 0006 · Captura en vivo y resumen del juego (fase 6e)

Estado: implementado y probado con widgets y de punta a punta (ver Evidencia).
La verificación visual en el emulador y en el teléfono se anota al final.

## Qué hay

- **Iniciar / Continuar.** Un juego programado muestra "Iniciar" en su tarjeta de
  la lista y "Iniciar juego" en su detalle; uno en curso, "Continuar" y
  "Continuar captura". Iniciar pasa el juego a "En curso" y abre la captura. Sin
  orden al bat no inicia: explica qué falta y ofrece "Armar orden al bat", que
  lleva a editar el juego.
- **Captura en vivo** (`/juegos/:id/captura`, pantalla completa):
  - Arriba, fijo: flecha de regreso, "Entrada N, alta/baja", los outs y
    "Terminar juego".
  - Marcador de los dos equipos con cifras animadas y control de **carreras del
    rival** (+ / −) para la entrada que corresponde.
  - Bateador en turno (posición en el orden y "hoy H-AB"), último turno anotado
    y rombo con los corredores en base.
  - Abajo, fijo: cuadrícula de 8 resultados (1B, 2B, 3B, HR, BB, K, Out, Error)
    de 56 dp y "Deshacer último turno".
  - Cada toque se guarda al instante; no hay botón de guardar.
- **Corregir corredores.** Si había corredores antes del último turno, una hoja
  permite decir qué pasó con cada uno (se queda, llega a otra base, anota u
  out). Reemplaza el último turno en una sola transacción. Las combinaciones
  imposibles (dos corredores en la misma base, uno que rebasa a otro, más de
  tres outs) se rechazan con un mensaje y no cambian nada.
- **Terminar juego** con confirmación que repite el marcador. Lleva al detalle.
- **Detalle de un juego en curso o terminado:** marcador y, al terminar,
  resultado (Ganado / Perdido / Empate), **marcador por entrada** (el visitante
  arriba) y **box score** por bateador en el orden al bat con totales:
  AB, H, R, RBI, BB, K.
- **Lista de juegos:** el juego terminado muestra su resultado y marcador
  ("Ganado · 8 – 5").

## Decisiones

1. **Todo se deriva de los turnos guardados.** Situación (outs, corredores,
   entrada), marcador y box score se recalculan de los eventos; nada de eso se
   almacena. Deshacer borra lógicamente el último evento y todo se recalcula, así
   que no puede quedar desincronizado. R (carreras anotadas) sale de los
   movimientos guardados de cada turno.
2. **Cada acción lee los datos frescos de la base**, no lo que muestra la
   pantalla: dos toques seguidos nunca trabajan con una situación atrasada. Los
   repositorios se toman antes de la primera espera de cada acción (ver
   "Defectos encontrados").
3. **Un turno que no se pudo guardar no se pierde:** queda en memoria con un aviso
   y "Reintentar"; mientras tanto la cuadrícula se apaga para no mezclar turnos.
4. **Carreras del rival por entrada.** Si somos locales, el rival batea primero
   y su entrada es la actual. Si somos visitantes, batea después: en nuestra
   primera mitad todavía no hay entrada del rival y el control lo explica en vez
   de aceptar carreras. `[PROPUESTO]`: una entrada que nadie tocó cuenta como 0.
5. **Marcador por entrada:** las entradas que aún no se jugaron se muestran con
   "–", y las jugadas sin carreras con 0.
6. **Terminar es manual y definitivo.** El cierre lo decide el entrenador (la
   misericordia y el tiempo límite varían por liga) y, según las reglas del
   documento maestro, un juego terminado no se reabre.
7. **El encabezado de la captura es fijo** (no se desplaza con la lista): la
   entrada, los outs y "Terminar juego" siempre están a la vista, incluso con
   texto al 200 %.
8. **Tablas con ancho flexible:** el marcador por entrada y el box score ocupan
   el ancho disponible y, si no caben (9 entradas, texto muy grande), se
   desplazan horizontalmente en vez de cortar texto.
9. **Accesibilidad:** el rombo es un nodo propio con "Corredores: Ana en 1.ª";
   el marcador y el turno anterior se anuncian al cambiar; cada fila del box
   score se lee completa ("Ana: 1 turno al bat, 1 hit, …") y las cabeceras
   visuales no se leen; el texto "Iniciar" repetido en la lista se lee con el
   rival ("Iniciar vs Cuervos").

## Defectos encontrados al probar (y corregidos)

- **Iniciar desde la lista fallaba** con una excepción de Riverpod: nadie
  escuchaba el notificador de acciones, se descartaba durante la primera espera
  y la siguiente lectura de un repositorio fallaba. Ahora los repositorios se
  toman al inicio de cada acción y cualquier otro error se muestra como aviso en
  lugar de quedar sin atender.
- **El rombo se fusionaba con los textos vecinos** en el árbol de accesibilidad
  y su descripción no se leía por separado.
- **La hoja de corrección se desbordaba** con texto al 200 % en un teléfono chico:
  ahora título, explicación y corredores se desplazan juntos y solo los botones
  quedan fijos.
- **Los códigos de resultado** (1B, K, Out, Error) se reducen para caber con
  texto grande, sin cortarse.

## Pendiente de confirmar

- **¿Se podrá reabrir un juego terminado?** Hoy no (regla del documento maestro).
  Si el entrenador toca "Sí, terminar" por error no hay vuelta atrás; la
  confirmación es la única protección.
- **RBI:** se mantiene la regla propuesta (carreras de la jugada, sin error);
  sigue `[POR CONFIRMAR]` con la liga.
- **Entradas y bateadores por juego** (7 y 9) siguen siendo los valores del plan.
- **Abreviaturas del box score** (AB, H, R, RBI, BB, K) siguen las del documento
  maestro; no se tradujeron a VB/CA/CI. Dime si prefieres las españolas.

## Fuera de esta fase

Estadísticas, gráficas y perfil de jugador (6f); exportar y compartir el box
score (6g); HBP, SF y jugada de selección (6h).

## Evidencia

- **238 pruebas en verde** y `flutter analyze` sin avisos (eran 193 en la 6d).
  Nuevas: dominio (vista de captura, R por jugador), repositorio (reemplazar
  último turno, plantilla con bajas) y 26 de widgets en
  `test/features/captura/presentation/captura_flujo_test.dart`: iniciar (con y
  sin orden, desde la lista y desde el detalle), un sencillo con corredor, un
  jonrón, deshacer, tres outs, carreras del rival (local y visitante), corregir
  corredores (válido e imposible), terminar con confirmación, box score leído
  por fila, lista con resultado, y accesibilidad (áreas táctiles de Android e
  iOS y etiquetas en la captura, la hoja y el detalle, a 360×640, 390×844 y
  430×932; texto al 200 % sin desbordes).
- **Prueba de integración** (`integration_test/juego_completo_test.dart`): en el
  emulador Android recorre la app real sin datos previos —crear el equipo, dos
  jugadores, programar con orden, iniciar desde la lista, capturar con deshacer
  y corrección, carreras del rival, terminar, box score y lista— en 24 s. Usa
  una base en memoria: no toca datos reales. Se corre con
  `flutter test integration_test/juego_completo_test.dart -d emulator-5554`.
- **Emulador Pixel 10 Pro XL (Android 17), con capturas:** lista con "Iniciar";
  captura vacía; 1B, 2B y HR (el jonrón limpia las bases y suma 3); hoja de
  corrección con la regla de rechazo visible; diálogo de terminar con el
  marcador; detalle con resultado, marcador por entrada (7 entradas, las no
  jugadas con "–") y box score cuyos totales cuadran con el marcador (R = 4 =
  marcador); y la lista con "Ganado · 4 – 2".
- **Teléfono (Galaxy A55):** la versión nueva quedó instalada sobre la anterior
  (sin borrar datos) y abre en Inicio. No se manejó su pantalla para no tocar
  sus datos: la captura en el teléfono la prueba el entrenador.
- **No verificado:** iOS (sin Mac); pruebas largas de un juego completo con
  muchas entradas; rendimiento de la captura con cientos de turnos.

## Observaciones del diseño por confirmar

- Tras anotar un turno, su botón (por ejemplo HR) queda resaltado como "último
  resultado". Puede parecer un interruptor; si confunde, se quita o se
  reemplaza por otra pista.
- En el detalle de un juego terminado aparecen dos pills verdes ("Finalizado" y
  "Ganado"). Es redundante pero claro; se puede quitar el de estado.
