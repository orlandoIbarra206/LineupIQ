# Arquitectura

Diagramas en **Mermaid**: se ven directo en GitHub y en VS Code (con la extensión
"Markdown Preview Mermaid Support"). Reflejan el código a fecha de la etapa 10.

## Capas

La regla: **las flechas solo van hacia abajo**. `presentation` conoce `domain`;
`domain` no conoce Flutter ni la base de datos; `data` implementa las interfaces
de `domain`. Las pruebas sustituyen `data` por versiones en memoria.

```mermaid
flowchart TB
  subgraph app["app/ — arranque, rutas y guardia de acceso"]
    lineup_app[LineupIqApp]
    enrutador[enrutador GoRouter]
    guardia[GuardiaDeAcceso]
    proveedores[proveedores Riverpod]
  end

  subgraph features["features/ — una carpeta por función"]
    auth[auth: cuenta, bloqueo, recuperar]
    equipo[equipo: jugadores y perfil]
    juegos[juegos: lista, formulario, orden al bat, box score]
    captura[captura: captura en vivo]
    estadisticas[estadisticas: cálculo y gráficas]
    exportar[exportar: imagen y PDF]
    inicio[inicio]
    ajustes[ajustes y seguridad]
    lineup[lineup - pantalla reservada]
  end

  subgraph ds["design_system/ — tokens, tema y componentes Liq*"]
    tokens[LiqTokens]
    componentes[LiqButton, LiqCard, LiqDiamond, LiqResultGrid...]
  end

  subgraph domain["core/domain — Dart puro, sin Flutter"]
    entidades[Equipo, Jugador, Juego, EventoTurno...]
    interfaces[Repositorios, AlmacenDeLlaveRapida, DerivadorDeClave]
    reglas[ReglasModalidad, EstadoAcceso, ReglasContrasena]
  end

  subgraph data["core/data — SQLite, archivos y plataforma"]
    drift[Repositorios Drift + BaseDeDatos]
    cifrado[Cifrado: SQLite3MC, LlaveDeDatos, PBKDF2]
    archivo[PreferenciaRepositorioArchivo acceso.json]
    seguro[AlmacenDeLlaveRapidaSegura Keystore]
  end

  app --> features
  features --> ds
  features --> domain
  app --> domain
  data -. implementa .-> domain
  app --> data
```

## Dónde vive cada dato

```mermaid
flowchart LR
  subgraph tel["Teléfono (todo local, sin nube)"]
    db[(lineupiq.sqlite<br/>CIFRADA)]
    json[acceso.json<br/>usuario, credenciales con la llave<br/>envuelta, intentos fallidos]
    ks[(Keystore / Keychain<br/>llave protegida por el PIN)]
    mem[Memoria<br/>sesión abierta y llave]
  end
  pass([Contraseña o código]) -->|PBKDF2 150 000 it| json
  json -->|desenvuelve| mem
  ks -->|PIN del teléfono| mem
  mem -->|abre| db
```

## Navegación

```mermaid
flowchart LR
  cargando[/cargando/] --> estado{acceso}
  estado -->|sin cuenta| bienvenida[crear cuenta y equipo]
  estado -->|bloqueada| bloqueo[bloqueo] --> recuperar
  bienvenida --> codigo[código de recuperación]
  estado -->|abierta| tabs

  subgraph tabs["Pestañas con barra inferior"]
    inicio_t[Inicio] --- juegos_t[Juegos] --- equipo_t[Equipo] --- stats_t[Stats] --- lineup_t[Lineup]
  end

  inicio_t --> ajustes_p[Ajustes] --> equipo_aj[Equipo] & seg[Seguridad]
  juegos_t --> nuevo[Nuevo juego] --> asist[Asistencia] & orden[Orden al bat]
  juegos_t --> detalle[Detalle del juego] --> captura_p[Captura en vivo]
  equipo_t --> perfil[Perfil del jugador] --> editar[Editar jugador]
  stats_t --> exportar_p[Exportar box score]
```
