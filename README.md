# LineupIQ

App móvil para registrar juegos, jugadores y jugadas de béisbol y softbol
amateur, con estadísticas y gráficas por jugador. Proyecto de la clase de
aplicaciones móviles. Flutter + Dart, español de México.

Documentos de trabajo en `docs/`:

- `docs/plan-etapa-5.md`: arquitectura, esquema de base de datos y fases.
- `docs/decisiones/`: decisiones de diseño y arquitectura.

## Preparar el proyecto en una máquina nueva

El código generado (Drift y localización) **no se guarda en git**; se crea con:

```powershell
flutter pub get
dart run build_runner build
flutter gen-l10n
```

Después de cambiar tablas de `lib/core/data/base_de_datos.dart` o cadenas de
`lib/core/l10n/app_es.arb`, vuelve a ejecutar el comando que corresponda.

## Comprobaciones

```powershell
dart format lib test
flutter analyze
flutter test
```

## Base de datos

SQLite local con Drift. Cada cambio de esquema sube `schemaVersion`, añade un
paso en la migración y un volcado nuevo con:

```powershell
dart run drift_dev schema dump lib/core/data/base_de_datos.dart drift_schemas/
```

## Catálogo del sistema de diseño

En modo debug, Inicio muestra el botón "Abrir catálogo de diseño". No existe en
las versiones de producción.
