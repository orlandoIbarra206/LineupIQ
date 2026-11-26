# Base de datos

SQLite con **Drift**, cifrada con SQLite3 Multiple Ciphers (ChaCha20-Poly1305).
Versión del esquema: **1** (sin migraciones todavía). Los nombres de las tablas
están en `snake_case` y los de las columnas en `snake_case`; el código de Dart
los llama en `camelCase`.

Todas las tablas menos `preferencia` comparten estas columnas:
`id` (texto, UUID), `creado_en`, `actualizado_en` y `eliminado_en` (nulo =
vigente; así se borra sin perder historia).

```mermaid
erDiagram
  equipo ||--o{ jugador : tiene
  equipo ||--o{ juego : disputa
  equipo ||--o{ temporada : tiene
  temporada |o--o{ juego : agrupa
  juego ||--o| alineacion : "orden al bat"
  alineacion ||--o{ alineacion_jugador : contiene
  jugador ||--o{ alineacion_jugador : participa
  juego ||--o{ asistencia : registra
  jugador ||--o{ asistencia : asiste
  juego ||--o{ evento_turno : compone
  jugador ||--o{ evento_turno : protagoniza
  juego ||--o{ carrera_rival : "por entrada"

  equipo {
    text id PK
    text nombre "1 a 80"
    text tipo_juego "FASTPITCH o SLOWPITCH"
  }
  jugador {
    text id PK
    text equipo_id FK
    text nombre "1 a 80"
    text posicion "P C 1B 2B 3B SS LF CF RF DH EF"
    int numero "opcional"
  }
  temporada {
    text id PK
    text equipo_id FK
    text nombre
    bool activa
  }
  juego {
    text id PK
    text equipo_id FK
    text temporada_id FK "opcional"
    text categoria "TEMPORADA o AMISTOSO"
    text tipo_juego "FASTPITCH o SLOWPITCH"
    text rival "1 a 80"
    int fecha_hora
    text lugar "opcional"
    text estado "PROGRAMADO EN_CURSO FINALIZADO CANCELADO"
    bool somos_locales
    int entradas_programadas
    int bateadores_en_orden
    int iniciado_en "opcional"
    int finalizado_en "opcional"
  }
  asistencia {
    text id PK
    text juego_id FK
    text jugador_id FK
    bool presente "unica por juego y jugador"
  }
  alineacion {
    text id PK
    text juego_id FK "unica: una por juego"
  }
  alineacion_jugador {
    text id PK
    text alineacion_id FK
    text jugador_id FK
    int orden "orden al bat"
  }
  evento_turno {
    text id PK
    text juego_id FK
    int secuencia "unica por juego"
    text jugador_id FK "bateador, o el corredor en un robo"
    text resultado "ver TipoResultado"
    int entrada
    text mitad "ALTA o BAJA"
    int outs_antes
    int outs_generados
    int carreras_anotadas
    int carreras_impulsadas
    text movimientos "JSON: jugador_id, desde, hasta"
    int marca_tiempo
  }
  carrera_rival {
    text id PK
    text juego_id FK
    int entrada "unica por juego"
    int carreras
  }
  preferencia {
    text clave PK
    text valor
    int actualizado_en
  }
```

## Lo que **no** está en la base

| Dato | Dónde vive | Por qué |
|---|---|---|
| Usuario, credenciales (verificador y llave envuelta) y contador de intentos | `acceso.json` (carpeta privada de la app) | Hace falta leerlo **antes** de poder abrir la base cifrada |
| Llave de la base protegida por el PIN | Keystore (Android) o Keychain (iOS) | Solo sale tras identificarse ante el teléfono |
| Situación del juego (outs, corredores, bateador), marcador y estadísticas | **No se guardan**: se derivan de `evento_turno` y `carrera_rival` | Deshacer nunca deja un estado inconsistente |
| Bloqueo automático, vibración y fecha del último respaldo | Tabla `preferencia` (dentro de la base cifrada) | Preferencias de la app |
| Respaldo (`.lineupiq`) | Un archivo que la persona guarda donde quiera | La base **ya cifrada** (copiada con `VACUUM INTO`) más las credenciales de la cuenta, para abrirla con la contraseña que tenía al hacerlo. Ver `decisiones/0012` |

## Reglas de integridad

- `evento_turno (juego_id, secuencia)` es único: la secuencia no se reutiliza
  aunque se deshaga un evento.
- `carrera_rival (juego_id, entrada)` es único.
- `alineacion.juego_id` es único: un juego tiene un solo orden al bat.
- `alineacion_jugador`: el orden y el jugador son únicos dentro de cada alineación.
- `asistencia (juego_id, jugador_id)` es único.
- Las llaves foráneas se activan al abrir la base (`PRAGMA foreign_keys = ON`).
- El repositorio valida el máximo de bateadores del orden y rechaza duplicados.
