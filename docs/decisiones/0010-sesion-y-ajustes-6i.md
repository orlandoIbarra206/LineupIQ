# 0010 · Cuenta con contraseña, bloqueo y Ajustes (fase 6i)

Estado: implementado, probado con pruebas de dominio, de datos y de widgets, con
la prueba de integración en el emulador Android y con capturas del flujo
completo. El Galaxy A55 recibió la versión final pero no se manejó (ver
Evidencia). **No hay cuentas en la nube**: la cuenta vive en el teléfono.

Esta fase cierra la decisión D6 del plan y la decisión 5 de `0004` (editar el
nombre y la modalidad del equipo desde Ajustes).

## Historia de la fase (por qué quedó así)

1. La primera versión pedía un correo y **no verificaba nada**: la contraseña se
   ignoraba. Era honesto (lo decía en pantalla) pero no protegía.
2. A petición del usuario se quitó el correo: el primer uso crea la cuenta y el
   equipo con solo **nombre de usuario, contraseña y nombre del equipo**.
3. El usuario pidió seguridad de verdad: que otro equipo no pueda ver las
   estadísticas con solo tomar el teléfono. De ahí el diseño de este documento.

## Qué hay

- **Primer uso, "Crea tu cuenta y tu equipo"** (`/bienvenida`). Tres campos y un
  botón fijo abajo (siempre a la vista y encima del teclado). Pide solo lo que
  falta: quien ya tenía equipo de una versión sin contraseña ve **"Protege tu
  equipo"** (solo crea la cuenta) y quien tiene cuenta pero no equipo ve "Crea tu
  equipo". El campo de contraseña tiene un ojo para ver lo que se escribió, en
  vez de un cuarto campo de confirmación.
- **Código de recuperación** (`/codigo`). Al crear la cuenta se muestra **una
  sola vez** (`DAED-G8A8-RS8L-YLE8`) y no se puede salir sin confirmar que se
  guardó. Es la única forma de volver a entrar sin la contraseña y sin perder los
  datos.
- **Bloqueo** (`/bloqueo`). "Hola, {usuario}" y la contraseña. Al abrir la app
  siempre está bloqueada. Tras equivocarse dice cuántos intentos quedan, borra lo
  escrito y deja el cursor en el campo.
- **Recuperar** (`/recuperar`, "Olvidé mi contraseña"). Con el código (en
  mayúsculas, minúsculas o con espacios) se elige otra contraseña, se abre la
  sesión y aparece un **código nuevo**: el que se usó deja de servir.
- **Bloqueo progresivo.** 5 fallos seguidos hacen esperar 30 s, y cada fallo
  después alarga la espera: 1 min, 5, 15 y 1 hora, con cuenta regresiva en
  pantalla. La espera **se guarda**: cerrar y abrir la app no devuelve los
  intentos (comprobado en el emulador).
- **Bloqueo automático.** Si la app estuvo fuera de pantalla el tiempo elegido
  en Ajustes (Al salir, 1, 5 o 15 minutos; **5 por omisión**), al volver pide la
  contraseña. Se vuelve **a la pantalla exacta donde se estaba**, incluida una
  abierta encima de las pestañas (Ajustes, la captura).
- **Vista previa tapada.** En "apps recientes" la app aparece solo con su marca,
  no con las estadísticas. Lo hace una cubierta dentro de la app (también en iOS).
  En Android, además, `MainActivity` marca la ventana como segura mientras la app
  no está en primer plano (en primer plano se quita, así las capturas normales
  siguen funcionando). En el emulador lo que se vio fue la cubierta de la app;
  no se distinguió qué efecto tuvo por separado la marca nativa.
- **Ajustes → Seguridad.** Bloqueo automático, y "Contraseña y código de
  recuperación": cambiar la contraseña y generar otro código. **Las dos acciones
  piden la contraseña actual** aunque la sesión esté abierta, así quien encuentre
  el teléfono desbloqueado no puede cambiarla ni sacar un código.
- **Cerrar sesión = bloquear.** No borra nada: la cuenta, el equipo, los jugadores
  y los juegos siguen en el teléfono.
- El resto de Ajustes (equipo editable, vibración al anotar y "Acerca de") es de
  la misma fase.

## Cómo está hecho

| Pieza | Decisión |
|---|---|
| Contraseña | PBKDF2-HMAC-SHA-256, sal de 16 bytes al azar, 150 000 iteraciones. Se guarda `pbkdf2-sha256$iteraciones$sal$hash` (versionado: se puede subir el costo sin invalidar cuentas). Comparación en tiempo constante. El cálculo corre en otro hilo. |
| Verificación de la función | Contra los vectores de la RFC 7914 y los de `hashlib.pbkdf2_hmac` de Python (1, 2, 4096 y 100 000 iteraciones, salida de 40 y 64 bytes, UTF-8). |
| Código de recuperación | 16 símbolos de un alfabeto de 32 sin `0 O 1 I` = 80 bits al azar (`Random.secure`). Solo se guarda su hash, con 10 000 iteraciones: con tanta entropía no necesita más. |
| Intentos | Un solo contador para la contraseña y el código. Durante una espera ni siquiera se calcula el hash. |
| Sesión | **Solo en memoria**: no hay "recuérdame". Un valor raro guardado en el bloqueo automático cae a los 5 minutos, nunca a "sin bloqueo". |
| Paquetes | Cuenta y cifrado: **ninguno nuevo** (`crypto`, `sqlite3`, `path` y `path_provider` ya venían como dependencias transitivas; ahora se declaran directas). Entrada rápida con el PIN: `flutter_secure_storage` (ver su sección). |
| Abstracción | `AutenticacionRepositorio` (dominio) y `RepositorioAutenticacionLocal`. Con cuentas en la nube se escribe otra implementación y se cambia una línea. |

## Base de datos cifrada (añadido en una segunda pasada de la fase)

Pedido por el usuario ("sí, cifra la base de datos") después de dejar escrito que
la contraseña solo cerraba la app. Ahora **el archivo de la base está cifrado y la
contraseña es parte de la llave**.

| Pieza | Decisión |
|---|---|
| Librería | **SQLite3 Multiple Ciphers** (cifrado ChaCha20-Poly1305 por página). No es un paquete nuevo: el `sqlite3` que ya usa Drift trae esa variante precompilada; se elige con `hooks: user_defines: sqlite3: source: sqlite3mc` en el `pubspec.yaml`. Funciona igual en Android, iOS y Windows (pruebas). |
| Llave | 256 bits al azar, generada al crear la cuenta. **Nunca cambia ni se guarda en claro.** |
| Dónde se guarda | Dentro de cada credencial, **envuelta** con la contraseña y, aparte, con el código de recuperación. De la clave PBKDF2 salen dos valores independientes (HMAC con etiqueta distinta): el verificador y un relleno de 32 bytes con el que se envuelve la llave (XOR, de un solo uso: la sal es única y la llave la misma siempre). |
| Consecuencias | Cambiar la contraseña o usar el código **solo vuelve a envolver la misma llave**: no se recifra la base. El código de recuperación abre la base igual que la contraseña. |
| Archivo de la cuenta | `acceso.json` en la carpeta privada de la app, **fuera de la base** (hace falta leerlo antes de poder abrirla): usuario, credenciales con su llave envuelta e intentos fallidos. Escritura atómica (archivo temporal y renombrar). |
| Al abrir la app | **La base ni se abre** hasta que la contraseña (o el código) desbloquea la llave: la primera consulta espera. Con la app bloqueada no hay nada que leer en el disco ni en memoria de la base. |
| Crear la cuenta | Primero se guarda todo (la llave envuelta), después se cifra **en su sitio** la base abierta (`PRAGMA hexrekey`); si eso falla se deshace la cuenta. Si la app se cierra entre las dos cosas, al abrir con la llave la base en claro se cifra sola (`prepararArchivoCifrado`): no se pierde nada. |
| Datos que ya existían | Quien tenía equipo y jugadores de una versión sin contraseña ve "Protege tu equipo", crea la cuenta y **sus datos se cifran sin perderse**. |
| Si no cifra | Si alguna compilación usara SQLite normal, `PRAGMA hexkey` no haría nada y la base quedaría en claro sin avisar. Antes de cifrar o abrir se comprueba que la librería sea la que cifra y, si no, **se detiene todo** con un error. |

## Entrada rápida con el PIN del teléfono (tercera pasada)

Pedido por el usuario ("estaría bien que se haga con el pin del celular"): entrar
sin escribir la contraseña de la app. **Es una segunda puerta a la misma llave, no
un reemplazo**: la contraseña sigue sirviendo, sigue siendo lo que se pide para
activarla y lo único que sirve junto con el código de recuperación.

| Pieza | Decisión |
|---|---|
| Paquete | **Uno nuevo: `flutter_secure_storage`** (11.x). Se probó primero con `local_auth` y se descartó: solo identifica a la persona, no protege una llave; `flutter_secure_storage` ya crea la llave en el Keystore con la exigencia del PIN y no hace falta más. |
| Cómo se protege | Una llave AES del Keystore (en el hardware seguro si el teléfono lo tiene) **que exige identificarse ante el sistema en cada uso** (PIN, patrón, contraseña o huella). Con ella se guarda la llave de la base. Sin el PIN ni la app puede leerla. `requireBiometricsPerOperation` va activo: sin él el plugin desbloquea una vez por arranque y deja de pedir el PIN mientras la app siga abierta. |
| Activarla | Ajustes → Seguridad → "Entrada rápida": pide la contraseña (verifica y saca la llave) y luego el PIN del teléfono, que confirma que funciona. Se guarda solo una marca (`acceso.rapida`) en `acceso.json`. |
| Usarla | Si está activa, la pantalla de bloqueo muestra "Entrar con el PIN del teléfono" (la contraseña queda arriba, sin cambios). Si la persona cancela el cuadro del sistema no pasa nada. |
| Intentos | Los fallos de la contraseña no cuentan aquí: el teléfono lleva su propia cuenta del PIN. |
| Si se pierde | Android invalida la llave si se quita el bloqueo de pantalla o se agrega una huella; también si se restaura un respaldo en otro teléfono. La app lo detecta, **apaga la entrada rápida sola**, avisa y pide la contraseña. `resetOnError` va apagado para que cancelar el PIN nunca borre la llave. |
| Requisitos | Android 9 o más y un bloqueo de pantalla. Si no, se explica en la pantalla en vez de fallar en silencio. |

**Qué cambia en lo que protege:** quien conozca el PIN del teléfono puede abrir
LineupIQ cuando la entrada rápida está activa. Se dice en la pantalla donde se
activa. Quien no quiera esa puerta, no la activa (viene apagada).

## Lo que la contraseña protege y lo que no

**Protege:** que alguien que tome o encuentre el teléfono (por ejemplo, otro
equipo) abra LineupIQ y vea las estadísticas. Sin la contraseña no entra, no
puede adivinarla a mano (la espera crece rápido), no ve el contenido ni en
"apps recientes" y, aunque copie los archivos de la app (root, depuración USB),
**la base está cifrada y la llave solo sale con la contraseña**.

**No protege, y hay que decirlo:**

- **La fuerza bruta sin conexión.** Quien copie `acceso.json` puede probar
  contraseñas sin pasar por la app (ahí no rigen las esperas). Lo frena el costo
  de PBKDF2 (150 000 iteraciones por intento): una contraseña corta tarda poco
  en caer, una larga o con varias palabras no. Es la razón de recomendar una
  contraseña larga.
- **La memoria con la app abierta.** Con la sesión abierta (o bloqueada sin cerrar
  la app) la llave está en la memoria del proceso: bloquear impide ver la
  pantalla, no borra la llave. Un teléfono con root y la app abierta es otro nivel
  de ataque que esto no cubre.
- **El reloj del teléfono.** Cambiar la hora salta una espera por intentos.
- **Sin contraseña ni código no hay recuperación**, por diseño: sin nube no hay
  quien la restablezca. Perder las dos cosas es perder el acceso a los datos.
- **No se probó en iOS** (sin Mac); allí solo actúa la cubierta de la app para la
  vista previa.

## Decisiones

1. **Contraseña obligatoria, mínimo 6 caracteres, máximo 64.** Modesto a propósito
   (se teclea en la cancha, con una mano) y compensado por el hash lento y el
   bloqueo. `[PROPUESTO]`
2. **Recuperación con un código y no con correo o preguntas**: no hay correo ni
   nube, y las preguntas se adivinan. El código se genera cuando se crea la
   cuenta y se puede regenerar.
3. **Bloqueo automático de 5 minutos por omisión.** Lo bastante corto para que un
   teléfono olvidado se cierre solo y lo bastante largo para no pedir la
   contraseña a media captura cuando la pantalla se apaga entre entradas.
   `[PROPUESTO]`
4. **Solo "oculta" o "en pausa" cuentan como salir** de la app; bajar las
   notificaciones (estado "inactiva") no bloquea.
5. **El primer uso ya no pregunta la modalidad** (se pidieron solo tres datos): el
   equipo nace en Slowpitch y se cambia en Ajustes → Equipo. `[PROPUESTO]`
6. **Orden al crear: primero la cuenta, luego el equipo**, y el código se muestra
   aunque el equipo falle. El router no tiene un estado sin salida: sin equipo
   siempre se llega a la pantalla de crear.
7. **El router vuelve a la ubicación real**, no a la pestaña de base. Se descubrió
   al probar: cuando el aviso viene de un cambio de la cuenta, `go_router` solo
   ve la pestaña y no lo abierto encima; se toma la última de la pila.
8. **Ajustes vuelve a Inicio si no tiene nada debajo** (tras desbloquear se abre
   sola): flecha de la pantalla y del sistema.
9. **Los botones principales van fijos abajo** en crear cuenta, bloqueo y
   recuperar: en un teléfono real quedaban detrás del teclado.
10. **Sistema de diseño**, compatible con lo anterior: `LiqCampoContrasena` (ojo,
    sin corrector ni sugerencias, sin autocompletado: el teclado no aprende la
    contraseña), `LiqTextField.suffix`, `.autocorrect`, `.enableSuggestions`,
    `.ayuda`, `.obscureText`; `LiqFilaInterruptor`, `LiqPressable.toggled`,
    `LiqHaptica`, `LiqPagina.accion`.
11. **La versión de la app no aparece en "Acerca de"**: pide un paquete nuevo
    (`package_info_plus`) y los paquetes se añaden con tu aprobación.

## Pendiente de confirmar

- **Entrada rápida en iOS:** está configurada (Keychain con presencia del
  usuario y el texto de Face ID) pero no se pudo probar sin un Mac.
- **Abrir con el PIN sin tocar el botón** (que el cuadro del PIN salga solo al
  abrir la app): hoy hay que tocar "Entrar con el PIN del teléfono".
- **Tiempo por omisión del bloqueo (5 min)** y **largo mínimo de la contraseña
  (6)**: ajustables en cuanto lo digas.
- **Cuentas en la nube** (Firebase, Supabase u otra): implican cuenta, costos y
  privacidad (documento maestro, 8.9.3); no se hizo nada y necesitan tu
  aprobación expresa.
- **Respaldo y exportación de todos los datos**: sin ellos, perder el teléfono es
  perder los datos (también está en "Acerca de").
- **UML entregado**: no hay clase de usuario; hay que añadir `EstadoAcceso` y la
  interfaz `AutenticacionRepositorio` (etapa 10).
- **Reglas por modalidad** (de la 6h) siguen sin respuesta.

## Defectos y hallazgos al probar

- **El tiempo de bloqueo elegido no se leía hasta abrir Ajustes** (lo encontró
  una prueba): el proveedor no se escuchaba al arrancar y valía el de omisión.
  Ahora se vigila desde el inicio.
- **El aviso de cambio de cuenta veía solo la pestaña de base** y devolvía a
  Inicio en vez de a la pantalla abierta encima (se vio con el código de
  recuperación nuevo desde Seguridad). Corregido (decisión 7).
- **Tras desbloquear en Ajustes la flecha no tenía a dónde volver.** Corregido
  (decisión 8).
- **El teclado se cerraba tras una contraseña equivocada** (el "Enter" lo cierra):
  ahora el cursor vuelve al campo. Se vio en el emulador.
- **Una prueba se colgaba** al esperar un `Future` de la cuenta dentro del cuerpo
  de la prueba con el reloj falso de los widgets. No era un defecto de la app;
  esas llamadas se hacen ahora sin `await`.
- **Con texto al 200 % en un teléfono de 360×640** los formularios se desplazan;
  los botones ya van fijos abajo y nada se desborda.
- **El emulador se colgó una vez** y `flutter pub get` se quedó esperando red
  varios minutos (sus restos retenían el candado de Flutter); no tiene relación
  con la app.
- La prueba de integración reinstala la app en el emulador y le borra los datos
  de ejemplo.

## Evidencia

- **Entrada rápida (tercera pasada):** 593 pruebas en verde y `flutter analyze`
  sin avisos. Nuevas: la cuenta (activar con la contraseña correcta y con una
  equivocada, que se recuerde al reiniciar, que abra con la misma llave, cancelar
  el PIN, llave perdida que apaga la opción, desactivar, teléfono sin bloqueo de
  pantalla) y las pantallas (el botón solo aparece si está activa; activar y
  desactivar desde Seguridad). **En el emulador, con el sistema de verdad** (PIN
  1234 puesto con `locksettings`, y quitado después): se activó desde Seguridad,
  salió el cuadro del PIN del sistema (una ventana segura: la captura sale
  negra), se aceptó y quedó "Activada"; al reabrir la app desde cero apareció el
  bloqueo con "Entrar con el PIN del teléfono", el PIN abrió la app y cargaron
  los datos. `acceso.json` solo guarda la marca, no la llave. No se volvió a
  correr la prueba de integración (no toca este flujo).
- **Base cifrada (segunda pasada), con pocas pruebas a propósito:** 581 en
  verde y `flutter analyze` sin avisos. Las que importan: `base_cifrada_test`
  (con archivo real y SQLite3 Multiple Ciphers: lo guardado no se lee en claro,
  la llave equivocada y la ausencia de llave no abren, una base en claro con
  datos se cifra sin perderlos), la llave tras reiniciar, cambiar la contraseña y
  recuperar con el código (viejo y nuevo), y que sin poder cifrar no quede
  cuenta. La prueba de integración sigue pasando.
  **En el emulador, con el flujo de verdad:** una base **en claro** con el equipo
  "Halcones de Ejemplo" (de versiones anteriores) mostró "Protege tu equipo"; al
  crear la cuenta el archivo pasó a ilegible (el encabezado `SQLite format 3` y el
  nombre del equipo dejaron de aparecer en el archivo) y `acceso.json` guardó solo
  las credenciales con la llave envuelta. Al reabrir la app aparece el bloqueo
  sin haber abierto la base, y con la contraseña el equipo sigue ahí.
  **Hallazgo:** las pruebas no vieron un ciclo entre proveedores (la cuenta
  necesitaba la base para cifrarla y la base necesita la cuenta para la llave)
  porque ahí la base se sustituye; solo falló en el teléfono. Se resolvió con un
  punto de encuentro entre ambas (`_CifradorDeBase`). Medidas en el emulador en
  modo debug (más lento que el real): crear la cuenta 4,2 s y entrar 1,7 s en la
  última corrida.
- **565 pruebas en verde** (eran 403 al cerrar la 6h) antes de cifrar la base. Nuevas: la función PBKDF2 contra los vectores de referencia; el formato
  de la credencial; las reglas de contraseña, la política de intentos y el
  código; **la cuenta completa** (crear, entrar, equivocarse y esperar, reinicio
  de la app, cambiar la contraseña, recuperar con el código, código nuevo, que
  ni la contraseña ni el código se guarden en claro, sal distinta por cuenta); el
  router (cada combinación de carga, error, cuenta, bloqueo y código); los tres
  primeros usos; el bloqueo (contraseña correcta, incorrecta, vacía, espera con
  cuenta regresiva, ojo, teclado que no aprende); la recuperación; el bloqueo
  automático y la cubierta de privacidad (con eventos de ciclo de vida y reloj
  falso); Ajustes y Seguridad; el componente de contraseña; y las guías de áreas
  táctiles y etiquetas en tres tamaños de teléfono y con texto al 200 %.
- **Prueba de integración** (`integration_test/juego_completo_test.dart`) en el
  emulador, con el **hash real**: crea la cuenta y el equipo, confirma el código,
  hace todo el recorrido hasta el box score, cierra la sesión, falla una
  contraseña y entra con la correcta, volviendo a Ajustes. Pasa (31 s). Tiempos
  medidos en un emulador en modo debug (más lento que la versión final): crear la
  cuenta 2,4 s; una contraseña correcta, 0,9 s.
- **Emulador Pixel 10 Pro XL, con capturas:** crear cuenta con sus tres campos y
  el ojo; el código de recuperación con su confirmación; Ajustes con la sección
  Seguridad; el bloqueo con el nombre, la contraseña equivocada ("Te quedan 4
  intentos") y el campo con el cursor de vuelta; el reinicio de la app con el
  intento fallido recordado ("Te quedan 3"); la contraseña correcta; la **vista
  previa de apps recientes con solo la marca** con la sesión abierta; y
  "Olvidé mi contraseña" con el código viejo en minúsculas y espacios, que dio
  uno nuevo.
- **No verificado:** iOS (sin Mac); el Galaxy A55 (recibió la versión final, no
  se manejó: al abrirla verá "Protege tu equipo", conserva sus datos y pide crear
  la cuenta); el tiempo de las contraseñas en la versión final (release) del
  teléfono; TalkBack real; que un teléfono con root o la depuración abierta pueda
  leer la base (es la limitación descrita arriba, no un defecto).
