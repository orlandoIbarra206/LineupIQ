# LineupIQ

LineupIQ es una app para el entrenador de béisbol y softbol recreativo: anota cada
turno al bat **en vivo, aun sin señal**, y calcula las estadísticas del equipo y de
cada jugador. Tus datos se guardan cifrados en tu teléfono y en tu cuenta en la
nube, donde solo tú puedes verlos (tampoco el equipo rival).

Proyecto de la clase de aplicaciones móviles, hecho con Flutter y Dart. Interfaz en
español (México).

## Qué problema resuelve

Llevar el marcador y las estadísticas en papel es lento y propenso a errores, y al
final de la temporada nadie quiere sumarlo todo. Con LineupIQ tocas el resultado de
cada turno y el marcador, los corredores, los outs y los promedios se calculan
solos.

## Principales funciones

- **Registro e inicio de sesión** con correo y contraseña; tus datos se copian solos
  a la nube y puedes recuperarlos en otro teléfono.
- **Anotación en vivo** con un toque por turno: sencillo, doble, triple, jonrón,
  base por bolas, ponche, out, error, golpeado, sacrificio y jugada de selección.
- **Robos de base**, corrección de corredores y **deshacer** el último turno.
- **Reglas de liga amateur:** 7 entradas, 10 bateadores, sin bateador designado y
  aviso de la regla de misericordia.
- **Estadísticas** AVG, OBP, SLG y OPS por equipo y por jugador, con gráficas de
  tendencia y filtros por temporada, últimos 5 juegos, amistosos y modalidad
  (Fastpitch o Slowpitch).
- **Box score** de cada juego para compartir como imagen o PDF.
- **Juegos programados**, asistencia y orden al bat arrastrando jugadores.
- **Hojas de cálculo** (CSV) para abrir en Excel o Google Sheets.

## Seguridad y privacidad

- Cuenta con correo y contraseña (Firebase Authentication), recuperación por correo,
  bloqueo automático y entrada con el PIN o la huella del teléfono.
- **Base de datos local cifrada:** sin la contraseña, el archivo no se puede leer.
- **Base de datos en la nube (Cloud Firestore)** con reglas que solo dejan leer y
  escribir a cada quien lo suyo ([`firestore.rules`](firestore.rules)).
- **Respaldo cifrado** en un archivo, además de la nube.
- **Funciona sin señal:** se anota en el teléfono y se sube cuando vuelve la
  conexión.

## Instalar en Android

1. Descarga `LineupIQ.apk` del **Release** más reciente de este repositorio.
2. Ábrelo en tu teléfono. Android te pedirá permitir instalar apps desde esa
   fuente.
3. Crea tu cuenta y tu equipo (o inicia sesión si ya tenías cuenta). La primera vez
   necesitas internet; después puedes anotar sin señal.

Requiere Android 7 o más reciente; la entrada con PIN o huella, Android 9. No hay
versión para iOS publicada.

## Documentación

- [`docs/decisiones/`](docs/decisiones/): decisiones de diseño y arquitectura.
- [`docs/diagramas/`](docs/diagramas/): arquitectura, clases, base de datos y flujos.
- [`docs/revision/`](docs/revision/): revisión visual, pruebas, rendimiento e
  informe final.

## Para desarrolladores

El código generado (Drift y localización) **no se guarda en git**; se crea con:

```powershell
flutter pub get
dart run build_runner build
flutter gen-l10n
```

Después de cambiar tablas de `lib/core/data/base_de_datos.dart` o cadenas de
`lib/core/l10n/app_es.arb`, vuelve a ejecutar el comando que corresponda.

Comprobaciones:

```powershell
dart format lib test integration_test
flutter analyze
flutter test
```

La prueba de integración recorre la app de punta a punta en un emulador Android.
**Al terminar desinstala la app**, así que no la corras en un teléfono con datos:

```powershell
flutter test integration_test/juego_completo_test.dart -d emulator-5554
```

Cada cambio de esquema de la base sube `schemaVersion`, añade un paso en la
migración y un volcado nuevo:

```powershell
dart run drift_dev schema dump lib/core/data/base_de_datos.dart drift_schemas/
```

El logo y las capturas de la tienda (con una temporada de ejemplo) se generan con:

```powershell
$env:GENERAR_MARCA = '1'; flutter test test/marca
```

En modo debug, Inicio muestra el botón "Abrir catálogo de diseño"; no existe en las
versiones de producción.
