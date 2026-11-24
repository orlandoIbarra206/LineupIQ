# 0004 · Equipo y jugadores (fase 6c)

Estado: implementado, probado con widgets y verificado en el emulador Android.

## Verificación en Android (2026-11-24)

Emulador Pixel 10 Pro XL (Android 17). Con capturas de pantalla se comprobó:
pestaña Equipo vacía con "Agregar jugador"; formulario con el botón de guardar
fijo encima del teclado; teclado numérico en el campo de número; error "Elige
una posición." al guardar sin posición y su desaparición al elegir una; chip
seleccionado en acento; guardar y ver "Ana Ejemplo · Shortstop · #7" en la
lista; abrir el jugador con sus datos; cuadro de confirmación de eliminar; y,
tras confirmar y reiniciar la app a la fuerza, la plantilla sigue vacía. Sin
errores en el registro de Flutter. No se probó en un teléfono físico ni en iOS.

## Qué hay

- **Primer uso guiado:** al crear el equipo se aterriza en la pestaña Equipo, que
  explica que está vacía y ofrece "Agregar jugador".
- **Pestaña Equipo:** nombre del equipo, modalidad (pill), cantidad de jugadores
  y la lista ordenada por nombre. Botón fijo "Agregar jugador" abajo.
- **Alta y edición** (`/equipo/jugador/nuevo` y `/equipo/jugador/:id/editar`):
  pantalla completa, sin barra inferior. Campos: nombre, número (opcional,
  0–999) y posición (chips). El botón de guardar queda fijo abajo, encima del
  teclado; los campos se desplazan.
- **Baja con confirmación:** cuadro "¿Eliminar a …?" con botón de peligro. Es
  un borrado lógico: el jugador sale de la plantilla y de los juegos nuevos,
  pero sus turnos ya anotados se conservan.
- **Posición tipada** (`Posicion`): P, C, 1B, 2B, 3B, SS, LF, CF, RF, DH y EF.
  Se guarda como código estable.
- **Sistema de diseño:** `LiqTextField` ahora es un `TextFormField` con línea de
  error reservada; nuevos `LiqSelectorOpciones`, `LiqEncabezadoAtras`,
  `mostrarDialogoConfirmacion` y `LiqButton.danger`; `LiqPlayerRow` con cifra
  opcional.

## Decisiones

1. **Rutas:** la edición vive en `/equipo/jugador/:id/editar`. La ruta
   `/equipo/jugador/:id` queda reservada para el perfil con estadísticas
   (fase 6f). Ajuste respecto al plan, que las juntaba.
2. **Formularios con `Form`:** validación con `validateGranularly`, foco en el
   primer campo inválido en orden visual, errores que aparecen al primer
   intento de guardar y se actualizan al corregir. La misma lógica de
   validación (`ValidacionJugador`) la repite el repositorio como defensa.
3. **El número no es único** dentro del equipo (no se impide repetirlo).
4. **Sin campo de cifra en la lista** hasta la fase 6f (estadísticas): mostrar
   "—" en todos los jugadores sería ruido.
5. **No incluido:** editar el nombre o la modalidad del equipo (irá en Ajustes,
   fase 6i) y reordenar la plantilla.

## Hallazgos de accesibilidad corregidos en esta fase

- **Los botones vecinos se fusionaban en un solo nodo** para el lector de
  pantalla (por ejemplo "Volver" y el título, o las cinco pestañas). Corregido
  en `LiqPressable` con `container: true`. Afectaba también a lo hecho en las
  fases 4 y 6a; ahora hay pruebas que lo vigilan.
- **El estado vacío se desbordaba** con texto al 200 %. Ahora se desplaza.

## Pendiente de confirmar

- **Etiquetas de posición** (Pitcher, Catcher, Shortstop, Jardín izquierdo…):
  están en español con préstamos del béisbol; confirmar el vocabulario de la
  liga.
- **Lista de posiciones:** se agregaron bateador designado y jardinero extra
  para slowpitch.

## Evidencia

- 139 pruebas en verde, `flutter analyze` sin avisos.
- Pruebas de widgets del flujo completo: alta, número opcional, validaciones,
  corrección de errores, edición, cancelar y confirmar la baja, regreso sin
  guardar y fallo al guardar.
- Accesibilidad en 360×640, 390×844 y 430×932: áreas táctiles de Android e
  iOS, etiquetas, y texto al 200 % sin desbordes, en la lista vacía, la lista
  con jugadores y el formulario.
