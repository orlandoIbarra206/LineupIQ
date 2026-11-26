# Etapa 9 · Optimización y corrección de errores

Fecha: 26 de noviembre de 2026. Estado: **terminada** (lista de correcciones).
Las medidas de rendimiento son del **emulador** (Pixel 10 Pro XL en modo
profile): sirven para comparar y para descubrir problemas, no para prometer
cómo se siente en tu Galaxy A55. Ver "Límites".

## Lista de correcciones

| # | Qué | Dónde | Estado |
|---|---|---|---|
| 1 | Etiquetas partidas a media palabra con texto al 200 % (segmentos, tarjetas de números, "Corregir") | Etapa 7 | Corregido |
| 2 | Captura con texto muy grande: todo se desplaza junto en vez de dejar una rendija | Etapa 7 | Corregido |
| 3 | El archivo de la cuenta devolvía el valor viejo después de guardar | Etapa 8 | Corregido |
| 4 | Release más chico con `--split-debug-info --obfuscate` (−1.5 MB) | Esta etapa | Medido; **comando recomendado** |
| 5 | Prueba de rendimiento en modo profile (`flutter drive --profile --no-dds`) | Esta etapa | Agregada |
| 6 | El `GeneratedPluginRegistrant` de una corrida de pruebas rompía el release (`integration_test` no existe en release) | Esta etapa | Se evita compilando **sin** `--no-pub` |

## Tamaño de la app

APK de producción para tu teléfono (arm64), con `flutter build apk --release`:

| Medida | Tamaño |
|---|---|
| **Release arm64** | **24.7 MB** |
| Release arm64 con `--split-debug-info --obfuscate` | **23.2 MB** |
| (Debug, solo para desarrollo) | 162 MB |

De qué se compone el release de 24.7 MB:

| Pieza | Tamaño | Comentario |
|---|---|---|
| Motor de Flutter (`libflutter.so`) | 11.2 MB | Fijo; todo Flutter lo trae |
| Tu código y paquetes en Dart (`libapp.so`) | 9.2 MB | Abajo el detalle |
| SQLite con cifrado (`libsqlite3mc.so`) | 1.9 MB | El costo de cifrar la base |
| Fuentes (Fraunces, Manrope y Roboto del PDF) | 0.8 MB (0.5 comprimido) | |
| Android (`classes.dex`) | 0.6 MB | |

Dentro de lo que corre en Dart: el marco de Flutter 2.9 MB, el paquete `image`
0.8 MB (lo trae `pdf`), **tu código 0.7 MB**, los textos de Flutter en español
0.3 MB y `pdf` 0.2 MB. Los íconos de Material se **recortan solos** (de 1.6 MB a
6 KB).

**Valoración:** es un tamaño normal para una app Flutter con base de datos
cifrada, PDF y exportación de imágenes. No hay nada grande que quitar sin quitar
una función. Si se publica en Google Play como paquete `.aab`, cada teléfono
descarga solo lo suyo (unos 20 MB).

Comando recomendado para el release (guarda la carpeta `build/simbolos`, que hace
falta para leer los errores de producción):

    flutter build apk --release --target-platform android-arm64 `
      --split-debug-info=build/simbolos --obfuscate

## Rendimiento (modo profile, emulador)

**Hash de la contraseña** (150 000 iteraciones, en otro hilo, código ya
compilado):

| Acción | Tiempo |
|---|---|
| Entrar con la contraseña | **0.66 s** |
| Crear la cuenta (2 hashes: contraseña y código) | **1.1 s** |

(En debug eran 0.9 y 3 s.) Es lo bastante lento para frenar a quien adivina y lo
bastante rápido para no estorbar: se paga una vez por sesión. En el A55 puede
variar.

**Tiempos de cuadro** (presupuesto de 16.7 ms por cuadro a 60 cuadros por segundo):

| Escenario | Cuadros | Armado: promedio / peor | Dibujo: promedio / peor | Cuadros fuera de presupuesto |
|---|---|---|---|---|
| **Captura: 60 turnos seguidos** | 93 | 5.5 ms / 21.9 ms | 5.6 ms / 11.7 ms | 3 de armado (3 %), 0 de dibujo |
| **Estadísticas: desplazarse arriba y abajo** | 197 | 2.5 ms / 17.0 ms | 6.5 ms / 26.4 ms | 1 de armado, **9 de dibujo (4.6 %)** |

- **La captura va bien**: el promedio es una tercera parte del presupuesto y no hay
  cuadros lentos de dibujo.
- **Estadísticas** tiene algunos cuadros de dibujo lentos al desplazarse
  (gráfica con degradado y tarjetas). El emulador dibuja con una GPU simulada, así
  que **no se puede concluir que pase en un teléfono**; se deja anotado para medir
  en el A55.
- No se encontró una consulta repetida ni una lista que se arme entera: las listas
  son perezosas y cada acción de la captura lee la base solo cuatro veces.

## Batería

Revisión del código y del paquete final (no una medición):

- **Sin internet**: el paquete no pide el permiso `INTERNET`. El único permiso es
  `USE_BIOMETRIC` (el PIN del teléfono).
- **Sin trabajo en segundo plano**: no hay servicios, receptores, alarmas ni
  bloqueos de pantalla encendida.
- **Un solo temporizador**: la cuenta regresiva de 1 segundo, y solo mientras la
  pantalla de bloqueo espera tras demasiados intentos fallidos.
- **Una animación que no se repite**: la gráfica se dibuja una vez (450 ms).
- Al salir de la app solo hace trabajo un observador que anota la hora para el
  bloqueo automático.

Para medirlo de verdad: usa la app en un partido y luego mira Ajustes del teléfono
→ Batería → uso por app; si quieres, pásame el porcentaje y la duración.

## Límites: lo que no se midió

- **Jank y velocidad en el Galaxy A55.** Se puede medir con el mismo comando
  (`flutter drive --profile --no-dds -d <teléfono>`), pero instalar esa prueba
  **reemplaza tu app y borra tus datos** (cuenta, equipo y juegos), así que no lo
  hice. Dime cuándo y lo hacemos.
- **Consumo de batería real** y **arranque en frío** en tu teléfono.
- **iOS.**

## Antes de publicar (para la etapa 10)

Cosas que hoy son de desarrollo y hay que cambiar para una app de tienda:

- **Identificador de la app:** `com.example.lineupiq` es de plantilla; hace falta
  uno propio y único (no se puede cambiar después de publicar).
- **Firma de producción:** el release se firma hoy con la llave de depuración.
- **Nombre visible:** el nombre que muestra el teléfono es `lineupiq` en minúsculas.
- **Ícono y pantalla de inicio:** se usan los de la plantilla de Flutter.
- **Licencias de las fuentes** en la pantalla de licencias (decisión `0001`).

## Cómo repetir las medidas

    flutter build apk --release --analyze-size --target-platform android-arm64
    flutter drive --driver=test_driver/rendimiento_driver.dart `
      --target=integration_test/rendimiento_test.dart --profile --no-dds -d <dispositivo>

Los resúmenes quedan en `build/rendimiento_captura.timeline_summary.json` y
`build/rendimiento_estadisticas.timeline_summary.json`.

## Skills

No se cargaron Skills en esta etapa; se usó el análisis de tamaño y el resumen de
cuadros de Flutter.

## Siguiente

Etapa 10: revisión final de calidad.
