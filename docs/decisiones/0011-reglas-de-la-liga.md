# 0011 · Reglas de la liga por modalidad

Estado: implementado y probado con pruebas de dominio y de widgets, **robos de
base incluidos (fase 6j)**. **No se verificó en el emulador ni en el teléfono**
(ver Evidencia).

Cierra la pregunta que quedó abierta en la fase 6h (`0009`, "Reglas por
modalidad"): el usuario contestó qué cambia en su liga.

## Lo que contestó el usuario

| Pregunta | Respuesta |
|---|---|
| Entradas por defecto | 7 |
| Bateadores en el orden | 10 jugadores |
| Bateador designado | No hay |
| Robos | Sí se permite robar base |
| Misericordia | A la 3.ª entrada, si se pierde por 15 carreras, se acaba el juego; a la 5.ª, si se pierde por 10, se acaba |

## Cómo quedó

Las reglas viven en un solo lugar, `ReglasModalidad` (`core/domain`), con el
valor de la liga y un `de(TipoJuego)` por si algún día la liga distingue
Fastpitch de Slowpitch (hoy devuelve lo mismo para las dos).

- **7 entradas y 10 bateadores por omisión.** Un juego nuevo parte con 10 en el
  orden al bat (`NuevoJuego` y el formulario). Siguen siendo configurables por
  juego; los juegos que ya existían conservan lo que tenían (7 y 9).
- **Sin bateador designado.** Deja de ofrecerse como posición al registrar un
  jugador. El valor `DH` sigue existiendo en el código para no romper datos
  antiguos, y un jugador que ya lo tenga lo conserva al editarlo. Los 10
  jugadores del orden usan el **jardinero extra (EF)**, que sí se ofrece.
- **Misericordia.** Cuando el marcador cumple la regla, la pantalla de captura
  muestra un aviso ("Van perdiendo por 15 carreras con 3 entradas completas: el
  juego puede terminar por misericordia") con el botón **Terminar por
  misericordia**, que abre la confirmación de siempre. **Es un aviso: no termina el
  juego solo**; la persona decide.
  - Desde que se completan 3 entradas manda la diferencia de 15; desde que se
    completan 5, la de 10 (también cubre a la de 15). Aplica al que vaya perdiendo,
    sea nuestro equipo o el rival.
  - Una entrada está completa cuando ya se jugaron las dos mitades. Como la app
    solo anota nuestra mitad, se cuenta como completa la anterior a la entrada en
    que estamos.
- **Robos.** `permiteRobos` está activo y la captura permite anotarlos (ver
  "Robos de base").

## Robos de base (fase 6j)

Un robo **no es un turno al bat**: el bateador sigue siendo el mismo y no cuenta
como aparición al plato, AB ni AVG. Se anota con el botón **Robo de base**, que
aparece solo si hay un corredor que pueda robar. **Va fijo, encima de la
cuadrícula de resultados** (junto a "Corregir", cuando también aplica).

**Defecto encontrado en el teléfono real:** la primera versión ponía el botón
debajo del diamante, en la zona que se desplaza. En el emulador (alto) se veía;
en un Galaxy A55 (384 × 832 dp) la zona no alcanzaba y el botón quedaba fuera de
la vista, así que no aparecía. Lo mismo le pasaba a "Corregir corredores" desde
la 6e. Ahora los dos van fijos, y hay una prueba de pantalla a 384 × 832 y a
360 × 640 que comprueba que se ven y se pueden tocar sin desplazar. Lección: un
control que se usa en pleno juego no va en la zona que se desplaza, y conviene
revisar el tamaño del teléfono real y no solo el del emulador.

- **Cómo se anota:** el botón abre una hoja con los corredores que pueden robar
  y, para cada uno, **Robó** o **Out**. Un corredor puede robar si la base
  siguiente está libre (desde tercera se roba home). Con dos corredores se anota
  primero el robo del que va adelante; un robo doble son dos anotaciones.
- **Robó:** el corredor llega a la base siguiente; los demás se quedan. Si roba
  home anota una carrera (cuenta como carrera suya, no como impulsada).
- **Out:** el corredor es out. Si es el tercer out, la mitad termina y el mismo
  bateador abre la siguiente (no completó su turno).
- **Deshacer** sirve igual que con cualquier jugada. **Un robo no se corrige a
  mano** (no hay botón "Corregir corredores" cuando es lo último): se deshace y se
  vuelve a anotar.
- **Estadísticas:** SB y CS se cuentan aparte (`robos` y `atrapadoRobando`) y no
  tocan turnos, AB, AVG, OBP ni SLG. Se ven en el **perfil del jugador** (solo si
  intentó robar) y como **nota al pie del box score** y de sus exportaciones
  ("Bases robadas (SB): Ana (2)", "Out al robar (CS): Beto"), como HBP y SF.
- **Datos:** son dos códigos nuevos en los eventos (`ROBO_BASE` y
  `ATRAPADO_ROBANDO`); **no hay migración**. El evento guarda al corredor como
  jugador y un solo movimiento. Al releer un juego guardado, un robo que no
  encaja se rechaza (se muestra como error en vez de ocultarse).
- **Decisiones `[PROPUESTO]`:** un robo solo mueve una base (no hay robo de dos
  bases ni "robo con error": eso se corrige deshaciendo); el out al intentar robar
  no se distingue de otros outs (no hay "puesto fuera" ni "pickoff"); y no hay
  botón de robo si la liga no los permite (`permiteRobos` en `ReglasModalidad`).

## Supuestos y confirmaciones

1. **Las mismas reglas para Fastpitch y Slowpitch. `[CONFIRMADO]`** El usuario
   dio un solo juego de respuestas y confirmó después que las dos modalidades
   comparten las mismas reglas. Si algún día la liga las distingue, se cambia solo
   `ReglasModalidad.de`.
2. **"A la tercera entrada" = al completar la 3.ª entrada**, y "a la quinta" = al
   completar la 5.ª, sin tope hacia delante. `[CONFIRMADO]` por el usuario.
3. **Si somos visitantes**, la mitad del rival de la entrada que acaba de terminar
   puede estar todavía en juego cuando sale el aviso (la app no sabe cuándo el
   rival termina de batear). Por eso es un aviso y se confirma al terminar.

## Pendiente

- **Wild pitch, passed ball, balk y pickoff** (jugadas sin turno al bat que
  mueven corredores) siguen fuera: hoy se anotan con la corrección de corredores
  del último turno.
- **SB y CS en la tabla del box score** (hoy solo en la nota al pie) y en las
  estadísticas del equipo y de la temporada (hoy solo en el perfil): ampliar la
  tabla cambia el ancho de la imagen y del PDF.
- **La base de datos conserva `9` como valor por omisión de la columna**
  `bateadoresEnOrden`: el repositorio siempre guarda el valor explícito, así que no
  se usa, y cambiarlo exigiría una migración sin ningún efecto.
- **El UML y la tabla 6 del documento maestro** siguen sin reflejar estas reglas.

## Evidencia

- **Robos (6j):** 15 pruebas nuevas de dominio (quién puede robar según las
  bases, robo y robo de home, out al robar y el tercer out, releer eventos
  guardados y rechazar uno que no encaja, y que no toquen AB ni AVG), una de
  pantalla (sin corredores no hay botón; con uno se anota sin cambiar al bateador;
  no se corrige; el out al robar y deshacer) y la prueba de invariantes ahora
  excluye los robos. **621 pruebas en verde** y `flutter analyze` sin avisos.
- 8 pruebas nuevas de dominio (`reglas_modalidad_test`: los valores de la liga,
  que no se ofrezca el bateador designado y la regla de misericordia por tramo,
  con la diferencia exacta, una carrera menos y antes de tiempo, a favor y en
  contra), 4 sobre la vista de captura (entradas completas y aviso) y 2 de
  pantalla (con 15 carreras de diferencia tras la 3.ª entrada aparece el aviso y
  abre la confirmación de terminar; con 14 no aparece). Se actualizaron las
  pruebas que daban por hecho el 9 por omisión.
- **No verificado:** el aviso en el emulador o en el teléfono (solo en pruebas de
  widgets), la regla con un visitante en un juego real, y los textos con lector de
  pantalla.
