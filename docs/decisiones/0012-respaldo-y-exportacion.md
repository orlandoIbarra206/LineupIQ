# 0012 · Respaldo, restauración y exportación a hojas de cálculo

Estado: implementado, probado y **verificado en el emulador de Android** con el
selector de archivos y el menú de compartir reales (ver Evidencia). **No se probó
en el teléfono físico ni en iOS.**

Cierra el riesgo más serio que dejó el informe final (`etapa-10-informe-final`):
sin nube, desinstalar la app o perder el teléfono significaba perder todo.

## Qué se puede hacer

| Acción | Dónde | Qué produce |
|---|---|---|
| **Hacer un respaldo** | Ajustes › Respaldo y hojas de cálculo | Un archivo `lineupiq-respaldo-AAAA-MM-DD.lineupiq` con todo (cuenta, equipo, jugadores, juegos, turnos, ajustes), **cifrado**, que se entrega al menú de compartir del sistema (Drive, correo, WhatsApp, guardar en archivos) |
| **Restaurar** | Pantalla de inicio de una instalación nueva › Restaurar un respaldo | Elige el archivo, escribe la contraseña (o el código de recuperación) y vuelve todo tal como estaba, con la sesión abierta |
| **Exportar hojas de cálculo** | La misma pantalla de Datos | Tres CSV para Excel o Google Sheets: estadísticas de jugadores, juegos y marcadores, y turnos al bat (jugada a jugada) |

## Decisiones

### El respaldo es la base cifrada, no un volcado en claro

El archivo contiene la base de datos **ya cifrada** (copiada con `VACUUM INTO`,
que conserva el cifrado y la misma llave) más lo que hace falta para abrirla: las
dos credenciales de la cuenta (contraseña y código de recuperación, con la llave
envuelta dentro), el usuario, la fecha y una huella SHA-256. Se abre con la
contraseña **que tenía la cuenta al hacerlo**.

- No se inventó criptografía nueva: se reutiliza la envoltura de llave que ya
  existía. Por eso el respaldo se puede guardar en una nube o mandar por mensaje
  sin exponer las estadísticas.
- **Límite que hay que decir:** quien tenga el archivo puede intentar adivinar la
  contraseña **sin conexión**; solo lo frena el costo del hash (150 000
  iteraciones). Es el mismo riesgo que ya tenía `acceso.json`, ahora fuera del
  teléfono: conviene una contraseña larga.
- Si se cambia la contraseña, los respaldos viejos siguen abriéndose con la vieja.
  La pantalla lo avisa ("haz otro respaldo").
- Formato (`FormatoRespaldo`): firma `LINEUPIQ`, un byte de versión, el largo del
  encabezado, el encabezado en JSON y la base. La huella delata un archivo cortado
  o alterado antes de tocar nada.

### Restaurar solo en un teléfono sin cuenta

Restaurar reemplaza **todo**. Para que no se pueda perder un equipo por un toque
equivocado, se ofrece solo en la pantalla de primer uso (sin cuenta ni equipo), y
el servicio lo exige también (`FallaRespaldo.yaHayCuenta`): ningún otro camino lo
salta. Quien quiera restaurar sobre una cuenta existente borra antes los datos de la
app o la desinstala.

Esto también evita lo más delicado de la implementación: reemplazar la base de datos
mientras la app la tiene abierta con una sesión en curso.

### Se comprueba todo antes de tocar nada

1. El archivo es un respaldo, entero y de una versión que la app entiende.
2. La contraseña (o el código) abre la llave. Si no, no pasa nada. Aquí no hay
   esperas ni límite de intentos: el archivo se puede atacar fuera de la app de
   todos modos y no hay un contador que proteger.
3. La base del respaldo se abre con esa llave (y **no se acepta una base sin
   cifrar**).
4. Solo entonces se cierra la base actual, se guarda la cuenta y se pone la base en
   su lugar. La cuenta va antes que el archivo: si algo se interrumpe, volver a
   restaurar el mismo archivo basta.

No se heredan los intentos fallidos ni la **entrada rápida con el PIN** del teléfono
anterior: esa llave del Keystore era de otra base, así que se borra.

### Después de restaurar, la app arranca de nuevo "por dentro"

La cuenta en memoria y la base abierta ya no valen. `reiniciarCuentaYBaseProvider`
invalida la cuenta, y con ella arrastra la base, los repositorios y el acceso. Si se
usó la contraseña, la app entra sola con ella (no hay que escribirla otra vez); con
el código de recuperación se queda en el bloqueo, donde ese mismo código sirve para
elegir una contraseña nueva.

### Las hojas de cálculo no van cifradas, y lo dicen

Son para analizar, no para guardar: la pantalla avisa "quien los reciba los puede
leer". Detalles que importan:

- **UTF-8 con marca de orden de bytes** y saltos de línea de Windows, para que Excel
  lea bien los acentos.
- **Protección contra inyección de fórmulas:** un nombre que empiece con `=`, `+`,
  `-` o `@` se entrega como texto (con una comilla simple delante), no como fórmula.
- Las estadísticas salen de la **misma calculadora** que la app; un promedio sin
  datos queda vacío, nunca `0.000`.
- `turnos.csv` lleva fecha, rival, categoría y modalidad en cada fila: se puede
  filtrar y sumar como se quiera sin otra hoja.
- Un jugador dado de baja sale solo si tiene turnos.

### Detalles de la pantalla

- "Último respaldo" se guarda en las preferencias (dentro de la base cifrada, y
  viaja dentro de los respaldos). Si la persona cierra el menú de compartir sin
  elegir dónde guardarlo, **no cuenta**: no se da una falsa seguridad.
- El selector de archivos no filtra por tipo: Android no conoce la extensión
  `.lineupiq` y la ocultaría. El contenido se comprueba al leerlo.
- Dependencia nueva: `file_selector` (oficial de Flutter). No pide permisos: el
  sistema entrega solo el archivo elegido. La app sigue sin permiso de internet.

## Evidencia

- **Pruebas automáticas (38 nuevas, 677 en total):**
  - Formato: lo escrito es lo leído; no-respaldo, cortado, alterado, sin base,
    credenciales rotas y formato más nuevo.
  - Servicio, con archivos de verdad y SQLite que cifra, de un "teléfono A" a un
    "teléfono B": con contraseña y con código de recuperación; contraseña
    equivocada sin efectos; ya hay cuenta; archivo ajeno; esquema más nuevo; base
    sin cifrar rechazada; entrada rápida no heredada; lo que había se reemplaza, no
    se mezcla.
  - CSV: escapes, fórmulas, marcador y resultado, orden, jugadores dados de baja.
  - Pantallas: hacer el respaldo (compartido, cancelado, falla), exportar, y todo el
    flujo de restaurar con sus errores.
- **Emulador (Android, build de depuración):** crear cuenta y jugador, hacer el
  respaldo (menú de compartir real con el nombre correcto), comprobar que el archivo
  **no contiene el nombre del equipo ni la firma de SQLite**, desinstalar y
  reinstalar, elegir el archivo con el selector real de Android, ver "Respaldo de
  Ana, hecho el jue, 26 nov", probar una contraseña equivocada (mensaje y campo
  vacío), restaurar con la correcta (entra solo), ver el equipo y el jugador,
  comprobar que la base en disco sigue cifrada y sin archivos temporales, cerrar la
  app y volver a entrar con la contraseña.

## Lo que no está cubierto

- **No se probó en el teléfono físico ni en iOS** (el código no depende de la
  plataforma, pero el selector y el menú de compartir sí).
- Las hojas de cálculo no se abrieron en Excel: se probó su contenido y su
  codificación, no el programa.
- **No hay respaldo automático ni recordatorio.** Hay que acordarse de hacerlo: un
  aviso en Inicio ("hace 30 días que no haces un respaldo") sería la siguiente
  mejora, pero no se pidió.
- Restaurar sobre una cuenta existente requiere borrar antes los datos de la app.
- No hay opción de fusionar dos respaldos ni de importar un CSV.
