# Etapa 8 · Pruebas funcionales y técnicas

Fecha: 25 de noviembre de 2026. Estado: **terminada** (resultados de pruebas y
guía de prueba manual). La prueba manual **la tienes que hacer tú**, con tu
teléfono y de preferencia en un partido real: ver la Parte 2.

## Parte 1 · Resultados de las pruebas automáticas

### Suite completa (`flutter test`)

| Medida | Resultado |
|---|---|
| Pruebas en verde | **639** (más 8 del barrido visual, que se omiten a propósito y se corren aparte) |
| Pruebas en rojo | 0 |
| `flutter analyze` | sin avisos |
| `dart format` | sin cambios pendientes |
| Cobertura de líneas | **92.3 %** del código escrito a mano (7 406 de 8 020 líneas; sin el código generado) |

La cobertura se concentra donde está el riesgo. **La lógica del deporte casi
completa:**

| Área | Cobertura |
|---|---|
| Máquina de juego y robos (`captura/domain`) | 99.7 % |
| Estadísticas (`estadisticas/domain`) | 98.1 % |
| Juegos: reglas y box score (`juegos/domain`) | 100 % |
| Exportar (`exportar/domain`) | 100 % |
| Cuenta y seguridad (`auth/presentation`) | 96.8 % |
| Ajustes y Seguridad | 95.1 % |
| Componentes del sistema de diseño | 98.3 % |
| Datos locales (`core/data`) | 81.9 % → ver "Lo que queda sin cubrir" |

### Prueba de integración en el emulador (`integration_test/juego_completo_test.dart`)

**Pasa** (32 s, emulador Pixel 10 Pro XL, con el hash real de la contraseña).
Recorre, de punta a punta y sin datos previos: crear la cuenta y el equipo,
confirmar el código, dos jugadores, programar un juego con orden al bat, iniciarlo,
capturar turnos con deshacer y una corrección de corredores, **un robo de base**,
carreras del rival, terminar el juego, box score (con la nota de robos),
estadísticas y perfil, cerrar la sesión, fallar una contraseña y entrar con la
correcta. Comprueba que **el robo no cuenta como turno al bat** (las estadísticas de
Ana y Beto no cambian).

### Defecto encontrado y corregido en esta etapa

- **El archivo de la cuenta devolvía el valor viejo después de guardar.**
  `PreferenciaRepositorioArchivo` (donde viven la cuenta y los intentos fallidos)
  leía de un mapa que cada escritura reemplazaba por una copia: tras guardar, leer
  en la misma instancia devolvía lo anterior. **No se notaba en la app** porque la
  cuenta se lee una sola vez al abrir, pero era un error latente (también afectaba
  a `observar`). Lo encontraron las pruebas nuevas; ya está corregido.

### Pruebas nuevas de esta etapa

- `preferencia_archivo_test` (7): guardar, leer y quitar con archivos de verdad;
  que sobreviva a abrir otra instancia; archivo dañado o con valores que no son
  texto; escritura atómica sin dejar el archivo temporal; escrituras seguidas en
  orden; `observar`; crear la carpeta.
- `almacen_llave_rapida_segura_test` (8): contra el canal real del plugin, que
  cancelar el cuadro del PIN (códigos 5, 10, 13 en Android y -128 en iOS) **no es un
  error**, que un teléfono sin bloqueo de pantalla se explique, que cualquier otro
  error sea una falla de datos, que una llave dañada o ausente se detecte, y que
  borrar la quite.
- Integración: el robo de base y su nota en el box score.

### Pruebas que ya existían y cubren lo delicado

- **Seguridad:** el hash de la contraseña contra los vectores de referencia
  (RFC 7914 y Python), el bloqueo progresivo y su persistencia, la llave de la base
  cifrada y el archivo cifrado de verdad (ilegible sin la llave, migración sin perder
  datos), la entrada con el PIN (cancelar, llave perdida), recuperar con el código.
- **Lógica del deporte:** reglas de avance de corredores en todas las
  combinaciones de bases y outs, HBP, SF, FC, robos, misericordia, estadísticas
  calculadas a mano (AVG, OBP, SLG, OPS, tendencia semanal), box score.
- **Pantallas:** flujos completos, accesibilidad (área táctil y etiquetas) en tres
  tamaños y con texto al 200 %.

### Lo que queda sin cubrir (y por qué)

- `abrir_base_de_datos.dart` (60 %) y `proveedores.dart` (57 %): la parte que
  abre el archivo real en la carpeta del teléfono y arma las piezas de verdad.
  Se comprobó en el **emulador** (cifrado, migración, desbloqueo con contraseña y
  con PIN) pero no hay prueba automática, porque necesita un teléfono.
- `base_de_datos.dart` (8 %): las tablas generadas por Drift.
- `liq_tokens.dart` (27 %): métodos de copia e interpolación del tema que la app
  no usa.
- **Rendimiento y batería:** no se miden aquí; son la etapa 9.

### No verificado

- **iOS**: sin Mac no se puede ejecutar. El código de iOS (Keychain, Face ID) está
  escrito pero no probado.
- **Teléfono real:** todo lo automático corre en pruebas de widgets o en el
  emulador. En tu Galaxy A55 solo se ha visto, con tus capturas, que el botón de
  robo aparece.

## Parte 2 · Guía de prueba manual para el entrenador

Haz esto con la app instalada en tu teléfono. Marca cada paso. **Si algo no sale
como dice la columna "Debe pasar", anota el número, haz una captura y mándamela.**
Tiempo: unos 40 minutos.

### A. Cuenta y seguridad

| # | Haz esto | Debe pasar | ✔ |
|---|---|---|---|
| 1 | Abre la app recién instalada y crea la cuenta con usuario, contraseña (6+) y nombre del equipo | Sale un **código de recuperación**; no avanza hasta marcar que lo guardaste. **Anótalo en papel** | |
| 2 | Cierra sesión (Ajustes → Cerrar sesión) y escribe una contraseña equivocada | Dice cuántos intentos te quedan y borra lo escrito | |
| 3 | Entra con la correcta | Vuelve a donde estabas | |
| 4 | Ajustes → Seguridad → activa **Entrada rápida** (pide tu contraseña y el PIN del teléfono) | Queda "Activada". Al bloquear y abrir, el botón "Entrar con el PIN del teléfono" abre la app | |
| 5 | Ajustes → bloqueo automático "1 min"; sal de la app 2 minutos y vuelve | Pide la contraseña (o el PIN) | |
| 6 | En apps recientes, mira la miniatura de LineupIQ | Solo muestra la marca, no tus estadísticas | |

### B. Equipo y juego

| # | Haz esto | Debe pasar | ✔ |
|---|---|---|---|
| 7 | Equipo → agrega 10 jugadores con nombre, número y posición | La lista los muestra; **no hay "Bateador designado"**; sí "Jardinero extra" | |
| 8 | Juegos → Nuevo juego: rival, fecha, local o visitante | Trae **7 entradas y 10 bateadores** por defecto | |
| 9 | Arma el orden al bat (arrastra para reordenar) | Cuenta "N/10" en el orden | |
| 10 | Guarda e inicia el juego | Abre la captura en la entrada 1 | |

### C. Captura en vivo (lo más importante)

| # | Haz esto | Debe pasar | ✔ |
|---|---|---|---|
| 11 | Anota un **1B** | Pasa al siguiente bateador; el corredor aparece en primera | |
| 12 | Toca **Robo de base** → **Robó** | El corredor pasa a segunda; **el bateador no cambia**; el "Último turno" dice "Robo de base" | |
| 13 | Toca **Robo de base** → **Out** | Suma un out y el corredor sale | |
| 14 | Con un corredor en tercera, **SF** | El botón SF se activa solo con corredor en 3.ª y menos de 2 outs; anota la carrera | |
| 15 | Anota **HBP** y **FC** | HBP lleva a primera; FC necesita corredor en base | |
| 16 | **Deshacer** varias veces | Cada toque quita la última jugada (también un robo) | |
| 17 | **Corregir** corredores tras un turno | Cambia el destino del corredor; una combinación imposible se explica y no cambia nada | |
| 18 | Suma carreras del rival con el **+** | El marcador del rival sube por entrada | |
| 19 | Juega 3 entradas completas con 15 carreras de diferencia (o 5 con 10) | Sale el aviso **"Regla de misericordia"** con "Terminar por misericordia"; **no termina solo** | |
| 20 | Cierra la app a media captura y ábrela | El juego sigue en curso, con todo lo anotado | |
| 21 | Pon el teléfono en **modo avión** y sigue capturando | Todo funciona sin internet | |

### D. Resultados

| # | Haz esto | Debe pasar | ✔ |
|---|---|---|---|
| 22 | Termina el juego | Muestra Ganado/Perdido, marcador por entrada y box score | |
| 23 | Revisa el box score | Las cifras (AB, H, R, RBI, BB, K) coinciden con lo que anotaste; los robos salen como nota al pie | |
| 24 | Estadísticas y perfil de un jugador | AVG, OBP, SLG y OPS coinciden con tu cuenta a mano (**los robos no cuentan como turno al bat**) | |
| 25 | Estadísticas → Exportar box score → imagen y PDF → compártelo por WhatsApp | Llega la imagen o el PDF bien | |
| 26 | Cambia la contraseña y genera un código nuevo (Ajustes → Seguridad) | Pide la contraseña actual; el código anterior deja de servir | |

### E. En un partido real (recomendado)

Antes de la etapa 10 conviene probar la captura **en un juego de verdad**:

1. Que una persona capture en la app y otra lleve el marcador en papel.
2. Al terminar, compara **marcador, carreras por entrada y box score**.
3. Anota: ¿qué botón te costó encontrar?, ¿cuánto tardas por turno?, ¿te faltó
   algún resultado (wild pitch, passed ball, balk)?, ¿se vio bien al sol?
4. Mándame lo que anotes: es lo que más valor tiene para priorizar la etapa 9.

## Siguiente

Etapa 9: optimización (tamaño de la app, rendimiento y batería).
