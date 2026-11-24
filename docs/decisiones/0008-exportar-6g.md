# 0008 · Exportar y compartir el box score (fase 6g)

Estado: implementado, probado con widgets y con capturas reales, y verificado en
el emulador Android (imagen y PDF). El teléfono recibió la versión final pero no
se manejó, y no se probó compartir con WhatsApp de verdad (ver Evidencia).

## Qué hay

- **Pantalla "Compartir box score"** (`/stats/exportar/:juegoId`). Un control
  **Imagen / PDF**, una vista previa de lo que se va a mandar y un botón fijo
  **Compartir** (con "Preparando…" mientras se genera el archivo). Abre el
  **menú de compartir del sistema**: ahí el usuario elige WhatsApp, correo,
  Drive, imprimir, etc.
- **Imagen (PNG).** Es la vista previa misma, capturada a 3×: marca LineupIQ,
  resultado, marcador, marcador por entrada, box score y pie. Sale con el fondo
  oscuro de la app, ancha lo suficiente para que las tablas quepan sin
  desplazarse (414 px lógicos con 7 entradas → 1242 px de ancho).
- **PDF.** Hoja **tamaño carta**, fondo blanco (para imprimir), con las mismas
  tablas y el pie "Hecho con LineupIQ". Tipografía **Roboto** incrustada.
- **Dos entradas.** El botón **Compartir box score** al pie del detalle de un
  juego finalizado, y la fila **Exportar box score** al final de Stats, que
  apunta al último juego finalizado ("Último juego: vs Cuervos").
- **Qué lleva el mensaje.** Junto al archivo viaja el texto "Halcones de Ejemplo
  2 – 1 Cuervos / mar, 24 nov · 17:00 · Temporada · Slowpitch" (donde la otra
  app lo admite) y el nombre del archivo es `box-score-<rival>-AAAA-MM-DD.png`
  o `.pdf` (sin acentos ni espacios).
- **Tablas reutilizadas.** El detalle del juego y la exportación usan las mismas
  tablas (`TablaMarcadorPorEntrada`, `TablaBoxScore`) a partir de un mismo
  cálculo de dominio puro (`DatosBoxScore`, con prueba propia); así la pantalla,
  la imagen y el PDF no pueden discrepar.

## Decisiones

1. **Menú de compartir del sistema, sin guardar en la galería.** Es el
   "compartible por WhatsApp en un toque" del documento maestro (C6), no
   requiere permisos de almacenamiento y el usuario decide el destino. No se
   agregó "Guardar en el teléfono": el menú ya ofrece Drive y Archivos.
2. **`share_plus` con el archivo en memoria** (`XFile.fromData` + nombre
   forzado). El servicio queda detrás de una interfaz de dominio
   (`ServicioCompartir`) para probar la pantalla sin el sistema.
3. **Solo juegos finalizados.** Un juego programado o en curso muestra "Este
   juego todavía no termina": un box score a medias compartido por WhatsApp
   circula como si fuera el resultado. (Los datos del detalle de un juego en
   curso siguen en la pantalla; solo se bloquea mandarlos.)
4. **La imagen no cambia con el tamaño de texto del teléfono.** La tarjeta se
   dibuja con el texto a escala 1 y un ancho propio: lo que recibe el otro
   equipo no debe depender de la accesibilidad de quien lo manda. La pantalla
   sí respeta el texto grande (probado al 200 %).
5. **Nombres sin partir.** La columna de nombres de la imagen es más ancha que
   la de la pantalla (112 px en el marcador por entrada, 132 px en el box
   score). Se encontró al ver la primera imagen real en el emulador: "Ana
   Ejemplo" se partía en dos líneas. Un nombre de equipo largo ("Halcones de
   Ejemplo") aún puede ocupar dos líneas; no se corta ni se abrevia.
6. **Entradas extra ensanchan la tarjeta** en vez de recortarla: con 9
   entradas la imagen es más ancha (probado).
7. **PDF con Roboto estático, no con Manrope/Fraunces.** La librería `pdf` no
   maneja fuentes variables y las de la app lo son: tomaría un solo grosor fijo
   (Manrope el más delgado, Fraunces el más grueso). Se incrustan
   `Roboto-Regular` y `Roboto-Bold` (licencia Apache 2.0, copiadas en
   `assets/fonts/pdf/` con su `LICENSE`). Con la Helvetica que trae el PDF la
   librería avisaba que no admite Unicode y no podía dibujar el guion largo del
   marcador. La imagen sí usa las fuentes de la marca.
8. **El PDF es blanco, no oscuro**: se imprime y se manda por correo; el fondo
   oscuro gasta tinta y se ve mal en impresiones.
9. **Datos, no textos, en dominio.** Los textos en español salen de `l10n`
   (`app_es.arb`) y se entregan al PDF ya resueltos (`TextosBoxScore`); el
   generador del PDF no importa Flutter.
10. **Accesibilidad.** La vista previa tiene una sola descripción ("Vista previa
    del box score. Halcones de Ejemplo 2 – 1 Cuervos. Ganado"), el botón
    anuncia "Preparando…" y el error es una región en vivo. Las filas de las
    tablas se leen completas ("Ana Ejemplo: 2 turnos al bat, 2 hits…").

## Paquetes nuevos y licencias

| Paquete | Para qué | Licencia |
|---|---|---|
| `share_plus` ^13.3.1 | Menú de compartir del sistema | BSD-3-Clause |
| `pdf` ^3.13.1 | Generar el PDF | Apache 2.0 |
| Roboto (archivos de fuente) | Texto del PDF | Apache 2.0 |

## Pendiente de confirmar

- **Probar WhatsApp de verdad** (imagen y PDF) en tu teléfono: el emulador no
  tiene WhatsApp. El menú del sistema, el nombre del archivo y el contenido
  están verificados; el último paso (que WhatsApp lo muestre bien) no.
- **Archivos temporales.** Cada vez que se comparte, Android guarda una copia en
  la caché de la app (10–150 KB) y la app no la borra; el sistema la limpia
  cuando le falta espacio. `[PROPUESTO]` borrar los archivos de exportación
  al abrir la app. No se hizo por no ser parte de lo pedido y ser de bajo
  riesgo; dime si lo quieres.
- **Qué juego exporta la fila de Stats.** Hoy es siempre el último finalizado;
  elegir otro se hace desde su detalle. `[PROPUESTO]` Una lista de juegos en
  la pantalla de exportar solo si lo piden.
- **Marca "Hecho con LineupIQ"** en el pie y el texto del mensaje: redacción
  propuesta.
- **Sin iOS.** No hay Mac. En iPad el menú de compartir necesita anclarse a un
  rectángulo: la pantalla ya pasa el del botón (con prueba), pero no se vio
  funcionando en un iPad.

## Defectos encontrados al probar (y corregidos)

- **PDF con Helvetica:** el guion largo y las tildes no se podían dibujar; se
  pasó a Roboto incrustado (decisión 7). Una prueba falla si la librería avisa
  "Unable to find a font".
- **Nombres partidos en la imagen** (decisión 5).
- **Menú sin anclaje en iPad:** la pantalla no pasaba el rectángulo del botón a
  `share_plus`, que lo exige en iPad (sin él el menú falla y la pantalla
  mostraría el error de compartir). Se vio al documentar; ahora se pasa y una
  prueba lo comprueba.
- **Pantalla cerrada a media acción:** la acción de compartir toma sus
  servicios de `ref` antes de la primera espera (regla aprendida en la 6e), para
  no fallar si se sale de la pantalla mientras se genera el archivo.
- **Pruebas:** el `MaterialApp` de prueba no tenía los delegados de
  localización (error de nulo en las tablas); el marcador de ejemplo era un
  empate sin querer.

## Evidencia

- **362 pruebas en verde** (eran 324 al cerrar la 6f) y `flutter analyze` sin
  avisos. Nuevas: cálculo del box score (orden al bat, bateadores extra,
  entradas, totales, sin turnos); nombre de archivo; PDF (es un PDF válido, una
  hoja carta, sin avisos de fuente, con la fuente incrustada, con y sin
  turnos); tarjeta (PNG real con firma y tamaño correctos, fondo oscuro, texto
  grande sin efecto, 9 entradas, sin turnos); y la pantalla (entradas desde el
  detalle y desde Stats, imagen y PDF con el servicio falso, "Preparando…",
  mensajes de error, juego no finalizado, accesibilidad a 360×640, 390×844 y
  430×932 y con texto al 200 %).
- **Emulador Pixel 10 Pro XL, con capturas:** la fila "Exportar box score" en
  Stats; la pantalla con Imagen y con PDF; el menú del sistema con "Sharing 1
  file · box-score-cuervos-2026-11-24.pdf" y con la miniatura de la imagen; el
  PDF abierto en la vista previa de impresión (una hoja carta, acentos, guion
  largo, tablas, pie); y el PNG extraído de la caché (1242×1980 px). Ambos
  archivos se entregaron al usuario.
- **No verificado:** iOS (sin Mac); WhatsApp real; el teléfono (recibió la
  versión final, no se manejó); el PDF con un juego de 9 entradas o nombres muy
  largos en un dispositivo (sí lo cubren las pruebas estructurales).
