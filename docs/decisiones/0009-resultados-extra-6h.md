# 0009 · Resultados extra: HBP, SF y FC (fase 6h)

Estado: implementado, probado con pruebas de dominio y de widgets, y verificado
en el emulador Android. El teléfono recibió la versión nueva pero no se manejó
(ver Evidencia). **Las reglas por modalidad no se implementaron**: no hay
ninguna confirmada (ver Pendiente de confirmar).

Esta fase cierra la decisión D5 del plan (P1: "Sí, en la fase 6h").

## Qué hay

Tres resultados nuevos en la captura en vivo, en una tercera fila de la
cuadrícula (los ocho de siempre no cambian de lugar):

| Botón | Resultado | Bateador | Corredores | Outs |
|---|---|---|---|---|
| **HBP** | Bateador golpeado | A primera | Avanzan solo los forzados (como en la base por bolas) | — |
| **SF** | Elevado de sacrificio | Out | Anota el de tercera; los demás se quedan | +1 |
| **FC** | Jugada de selección (*fielder's choice*) | A primera | Sale el corredor más adelantado; los forzados por el bateador avanzan una base; los demás se quedan | +1 |

- **Estadísticas.** Ni el HBP ni el SF son turno oficial al bat (AB); la FC sí,
  sin hit. La fórmula de OBP pasa de `(H+BB)/(AB+BB)` a
  `(H+BB+HBP)/(AB+BB+HBP+SF)`. AVG, SLG y OPS no cambian de fórmula, pero AVG y
  SLG reflejan el nuevo AB. Todo se deriva de los turnos guardados (nada se
  almacena), así que los juegos ya capturados no se alteran.
- **Impulsadas (RBI).** Se mantiene la regla de siempre: las carreras anotadas en
  la jugada, salvo error o doble play (dos outs o más). Así el SF impulsa la
  carrera, el HBP con bases llenas impulsa una (igual que la BB) y la FC
  impulsa si anota alguien mientras sale solo un corredor.
- **Botones que se apagan.** SF solo está disponible con un corredor en tercera
  y menos de dos outs; FC, con al menos un corredor en base. El botón apagado
  dice por qué al lector de pantalla ("Elevado de sacrificio, no disponible:
  necesita un corredor en tercera y menos de dos outs") y una leyenda bajo el
  diamante define las tres siglas para quien ve la pantalla.
- **Corregir corredores** funciona con los tres: la defensa pudo elegir otra
  cosa (por ejemplo, que no saliera nadie en una FC).
- **Box score.** El AB de cada bateador ya excluye HBP y SF. Como entonces
  esos turnos no se verían en ninguna columna, el box score lleva una nota al
  pie ("Golpeados (HBP): Ana · Elevados de sacrificio (SF): Beto", con "(2)"
  si fue más de una vez), también en la imagen y el PDF.

## Decisiones

1. **Sin migración de la base de datos.** El resultado se guarda como texto con
   códigos estables (`BATEADOR_GOLPEADO`, `ELEVADO_SACRIFICIO`,
   `JUGADA_SELECCION`), como se planeó en el plan (4.3).
2. **El SF debe anotar al menos una carrera.** Por definición oficial, un fly
   out sin carrera es un out común (sí cuenta como AB). Si el SF pudiera
   registrarse sin carrera, inflaría el promedio de quien lo anota. Por eso se
   rechaza (también al corregir): una corrección que deje a todos sin anotar
   da "Esa combinación no es posible… Un elevado de sacrificio necesita que
   anote una carrera". `[PROPUESTO]`
3. **El SF no existe con dos outs** (sería el tercer out y no hay carrera
   posible) ni sin corredor en tercera: el botón se apaga. Una vez anotado, se
   puede corregir qué hace cada corredor, siempre que anote al menos uno.
   `[PROPUESTO]`
4. **FC solo con corredores en base.** Sin nadie en base, "el bateador llega a
   primera" es un sencillo mal capturado o un error, no una selección. La FC
   sí puede quedar sin outs (la defensa eligió y falló): se corrige a mano. Si
   la FC hace el tercer out se asume un out forzado y **ninguna carrera de esa
   jugada cuenta**; si fue una jugada de tiempo (carrera antes del tercer out
   en una jugada sin fuerza), hoy no se puede registrar. `[PROPUESTO]`
5. **Qué sale por defecto en una FC.** El corredor más adelantado, aunque no
   esté forzado (por ejemplo, el corredor solo en tercera que muere en home):
   es la selección típica de la defensa. Si pasó otra cosa se corrige con
   "Corregir corredores". `[PROPUESTO]`
6. **Reglas por modalidad: sin cambios.** Entradas (7) y bateadores en el orden
   (9) ya son configurables por juego desde la 6d, y las estadísticas ya se
   separan por Fastpitch y Slowpitch (6f). No se añadió ninguna regla distinta
   por modalidad porque ninguna está confirmada (ver abajo).
7. **Una sola cuadrícula, sin menú "Más".** Tres botones más en una tercera fila
   que reparte todo el ancho (4 + 4 + 3), con 56 dp de alto como los demás. No
   se escondieron en un menú: son un toque, como pide la captura en vivo.
   `LiqResultOption` ganó `enabled` para apagar un botón sin apagar todos.
8. **`puedeRegistrar` y `resolver` coinciden.** Lo que el botón deshabilita, las
   reglas lo rechazan con una `FallaRegla`; una prueba recorre las 264
   combinaciones (8 configuraciones de bases × 11 resultados × 3 cantidades de
   outs) y comprueba que coinciden (245 disponibles, 19 no).
9. **Un solo OBP `.000` honesto.** Quien solo tiene un SF: AVG, SLG y OPS siguen
   sin dato ("—") pero OBP vale `.000`, porque su divisor (0+0+0+1) existe. Es
   el valor oficial de la fórmula, no un dato inventado.

## Pendiente de confirmar

- **Reglas por modalidad.** Hace falta saber qué cambia en tu liga entre
  Fastpitch y Slowpitch (número de entradas por defecto, bateadores en el
  orden por defecto, bateador designado, robos, misericordia). Hoy el
  valor por defecto de un juego nuevo es el mismo (7 entradas, 9 bateadores) y
  se cambia por juego.
- **Reglas de las decisiones 2 a 5** (SF con carrera, FC con tercer out,
  qué sale por defecto): son propuestas; la liga puede anotarlas distinto.
- **UML entregado.** El diagrama entregado no está en el repositorio; hay que
  añadir tres valores a `TipoResultado` (`BATEADOR_GOLPEADO`,
  `ELEVADO_SACRIFICIO`, `JUGADA_SELECCION`) y cambiar la fórmula de OBP. La
  tabla 6.1 y 6.2 del documento maestro quedan desactualizadas por lo mismo.
- **Toque de sacrificio y doble play como resultados propios** siguen fuera: el
  doble play se captura hoy con "Out" y la corrección a mano (dos outs).
- **Perfil del jugador:** sigue mostrando AB, H, HR, RBI, BB y K; HBP, SF y FC no
  tienen cifra propia ahí (sí afectan OBP y AVG).

## Defectos encontrados al probar (y corregidos)

- **La prueba de invariantes** daba por hecho que cada resultado existe en toda
  situación; ahora distingue los que no existen (ver decisión 8).
- **Leyenda ilegible:** la primera versión de la leyenda usaba el estilo de
  etiqueta (con mucho espaciado entre letras) y en tres líneas costaba leerla;
  se pasó al estilo de texto pequeño.
- **HBP y SF invisibles en el box score** (se vio al revisar el juego en el
  emulador: Carla llegó a base y anotó con 0 AB y 0 BB sin explicación): se
  añadió la nota al pie.

## Evidencia

- **403 pruebas en verde** (eran 362 al cerrar la 6g) y `flutter analyze` sin
  avisos. Nuevas: reglas de avance de los tres resultados a mano (HBP con y sin
  forzados y con bases llenas; SF con corredores distintos, con dos outs y sin
  corredor; FC con cada configuración de bases, tercer out, sin outs, con carrera
  y con corrección rechazada), disponibilidad, eventos guardados (una secuencia
  que se rederiva igual y un SF guardado sin carrera que se rechaza), estadísticas
  (AB, OBP y OPS calculados a mano con cada resultado y con todos juntos), box
  score (golpeados, sacrificios y conteos), tarjeta y PDF con la nota, la
  cuadrícula (un botón apagado, última fila que reparte el ancho) y la captura
  en pantalla (HBP, SF y FC; botones apagados con su explicación; el SF que no
  se puede corregir para que nadie anote).
- **Emulador Pixel 10 Pro XL, con capturas:** la cuadrícula de tres filas con SF
  y FC apagados sin corredores y la leyenda; FC encendido con un corredor;
  tras 1B, FC, HBP, 3B y SF: el marcador (3), los outs (2), "Último turno:
  Elevado de sacrificio de Ana Ejemplo", y al terminar el juego, un box score
  que coincide con el cálculo a mano (Ana 1 AB y 1 RBI, Beto 1 AB, Carla 0 AB,
  Dani 2 RBI; totales 3 AB, 2 H, 3 R, 3 RBI). Con la versión final: Inicio con
  AVG .600 (6 de 10, sin contar el HBP ni el SF), el detalle del juego con la
  nota "Golpeados (HBP): Carla Ejemplo · Elevados de sacrificio (SF): Ana
  Ejemplo", y la imagen exportada (PNG extraído de la caché) con la misma nota.
- **No verificado:** iOS (sin Mac); el teléfono (recibió la versión, no se
  manejó); la nota en el PDF con un juego real (sí la cubre su prueba); la
  prueba de integración de punta a punta (`integration_test`) no se extendió a
  los tres resultados.
