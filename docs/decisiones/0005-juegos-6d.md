# 0005 · Juegos (fase 6d)

Estado: implementado, probado con widgets y verificado en el emulador Android.

## Verificación en Android (2026-11-24)

Emulador Pixel 10 Pro XL (Android 17), con capturas de pantalla: lista de juegos
vacía y con un juego; formulario completo (campos, tres selectores
segmentados, reglas, filas de roster y orden, botón fijo); selector de fecha y
de hora con el tema de LineupIQ (fecha elegida 28 nov, hora 18:00); pantalla de
roster disponible; pantalla de orden al bat con "Agregar a todos" y **arrastre
real** (Ana pasó del 1.º al 2.º lugar); guardar; y el detalle del juego con el
orden ya guardado. No se probó en un teléfono físico a esa fecha ni en iOS.

**Defecto encontrado y corregido en esta verificación:** al volver de un
selector o de otra pantalla, Flutter devolvía el foco al campo Rival y reabría
el teclado sin que nadie lo pidiera (se llegó a escribir letras sueltas). Ahora
se suelta el foco antes de abrir cada selector o pantalla de apoyo, con una
prueba que lo vigila. También se ajustó el encabezado de la asistencia (el
contador y el botón quedaban centrados en vez de a los lados).

## Qué hay

- **Pestaña Juegos:** lista con filtro Temporada / Amistosos. Primero los
  programados (el más próximo arriba) y luego el resto, del más reciente al más
  antiguo. Cada juego muestra rival, fecha, hora, lugar y su estado. Botón fijo
  "Nuevo juego"; con la lista vacía, el estado vacío ofrece programar el primero.
- **Nuevo juego / Editar juego** (`/juegos/nuevo`, `/juegos/:id/editar`):
  rival, fecha, hora, lugar (opcional), modalidad, categoría, condición
  (local o visitante), entradas (por defecto 7) y bateadores en el orden (por
  defecto 9). Dos filas de resumen abren la asistencia y el orden al bat. Todo
  se guarda junto con "Guardar juego".
- **Roster disponible:** casillas por jugador, "Marcar a todos / Quitar a todos".
  Un juego nuevo parte con toda la plantilla presente.
- **Orden al bat:** se arrastra para reordenar; se quita o agrega tocando.
  Solo se ofrece a los presentes y se respeta el máximo de bateadores del juego.
  Quitar a alguien de la asistencia lo saca del orden.
- **Detalle del juego** (`/juegos/:id`): datos, asistencia y orden. Si está
  programado, permite editar o cancelar (con confirmación; no se reactiva).
- **Selectores de fecha y hora** de Material, con el tema de LineupIQ y en
  español (probados abriendo y aceptando).

## Decisiones

1. **Guardar es todo o nada.** `programar` y `reprogramar` crean o editan el
   juego y reemplazan asistencia y orden en una sola transacción; si algo falla
   no queda un juego a medias. El orden solo puede incluir a quienes asisten.
2. **La temporada activa se crea sola** al programar el primer juego de
   temporada ("Temporada 2026"). Los amistosos no usan temporada.
3. **"Iniciar" no está en esta fase.** El diseño pone un botón "Iniciar" en los
   juegos programados, pero iniciar cambia el juego a "En curso" y todavía no
   existe la pantalla de captura: dejaría juegos atorados sin forma de
   anotarlos ni terminarlos. Llega en la fase 6e junto con la captura.
4. **Cancelar un juego** lo deja en la lista con su pill "Cancelado"; no se
   borra ni se puede reactivar (reglas del documento maestro: cancelar solo
   desde Programado).
5. **Asistencia de quien llega después:** un jugador agregado al equipo después
   de crear el juego no figura como presente; se marca al editar el juego.
6. **Pantallas de apoyo sin enlace directo:** asistencia y orden reciben su
   borrador por `extra` y devuelven el resultado; si se abren sin él (por
   ejemplo al restaurar la app) vuelven a Juegos. La flecha de regreso descarta
   los cambios; "Listo" los confirma.
7. **Fechas** se guardan en UTC y se muestran en la zona horaria del teléfono.
   Se permiten fechas pasadas (para registrar un juego que ya se jugó).

## Pendiente de confirmar

- **Reglas por juego:** entradas (por defecto 7) y bateadores (por defecto 9)
  son los valores del plan; las reglas reales de la liga siguen sin confirmar.
- **Local por defecto:** el formulario parte en "Local"; el diseño no dice
  qué condición usar por defecto.
- **Textos:** "Roster disponible" y "Orden al bat" siguen el diseño entregado.

## Evidencia

- 192 pruebas en verde, `flutter analyze` sin avisos.
- Repositorio: crear, editar y planificar de forma atómica (con deshacer
  total ante un orden inválido, un jugador inexistente o un juego que ya
  empezó) y temporada activa única.
- Pruebas de widgets del flujo completo: crear (temporada y amistoso),
  validaciones, selectores de fecha y hora, asistencia, orden con arrastre y
  máximo, edición, cancelación con confirmación, filtros y orden de la lista.
- Accesibilidad en 360×640, 390×844 y 430×932: áreas táctiles de Android e
  iOS y etiquetas en la lista, el formulario, el detalle, la asistencia y el
  orden; texto al 200 % sin desbordes (se corrigió uno en la asistencia).
