# Estados y flujos

## Ciclo de vida de un juego

```mermaid
stateDiagram-v2
  [*] --> PROGRAMADO : crear
  PROGRAMADO --> EN_CURSO : iniciar (hace falta orden al bat)
  PROGRAMADO --> CANCELADO : cancelar
  EN_CURSO --> FINALIZADO : terminar
  FINALIZADO --> [*]
  CANCELADO --> [*]
  note right of EN_CURSO
    Se anotan turnos y robos.
    Un juego en curso no se cancela: se termina.
  end note
```

## Acceso a la app

```mermaid
stateDiagram-v2
  [*] --> SinCuenta : primer uso
  SinCuenta --> Abierta : crear cuenta y equipo
  [*] --> Bloqueada : abrir la app (siempre)
  Bloqueada --> Abierta : contraseña correcta
  Bloqueada --> Abierta : PIN del teléfono (si está activada)
  Bloqueada --> Abierta : restablecer con el código
  Abierta --> Bloqueada : cerrar sesión o bloqueo automático
  note left of Bloqueada
    5 fallos seguidos: espera de 30 s,
    luego 1, 5, 15 min y 1 h.
    La espera se guarda: reiniciar no la salta.
  end note
```

## Un turno en la máquina de juego

La situación se deriva de los eventos; **nada** de lo de abajo se guarda salvo el
evento.

```mermaid
sequenceDiagram
  actor E as Entrenador
  participant UI as Captura (pantalla)
  participant VM as CapturaAcciones
  participant R as EventoRepositorio
  participant M as MaquinaJuego

  E->>UI: toca "1B"
  UI->>VM: registrar(juegoId, SENCILLO)
  VM->>R: leer juego, orden, eventos y carreras del rival
  VM->>M: derivar(eventos) → situación
  VM->>M: resolver(situación, SENCILLO, bateador)
  M-->>VM: Jugada (movimientos, outs, carreras)
  VM->>R: agregar(evento)
  R-->>UI: flujo de eventos → vista nueva (marcador, bases, bateador)
  Note over E,M: Deshacer = quitar el último evento y volver a derivar
```

## Robo de base

```mermaid
flowchart LR
  A[Toca Robo de base] --> B{¿Hay corredor con la<br/>base siguiente libre?}
  B -- no --> X[El botón no aparece]
  B -- sí --> C[Hoja: corredor + Robó / Out]
  C -->|Robó| D[Avanza una base<br/>los demás se quedan<br/>desde 3.ª: anota]
  C -->|Out| E[Corredor out<br/>+1 out; con 3 cierra la mitad]
  D & E --> F[Evento ROBO_BASE o ATRAPADO_ROBANDO<br/>NO avanza el orden al bat]
```

## Regla de misericordia

```mermaid
flowchart LR
  A[Entradas completas = entrada actual - 1] --> B{¿3 o más?}
  B -- no --> N[Sin aviso]
  B -- sí --> C{¿5 o más?}
  C -- no --> D[Límite: 15 carreras]
  C -- sí --> E[Límite: 10 carreras]
  D & E --> F{¿Diferencia >= límite?}
  F -- no --> N
  F -- sí --> G[Aviso con botón Terminar por misericordia<br/>la persona decide]
```

## Desbloqueo y llave de la base

```mermaid
sequenceDiagram
  actor E as Entrenador
  participant B as Pantalla de bloqueo
  participant A as RepositorioAutenticacionLocal
  participant F as acceso.json
  participant K as Keystore
  participant D as Base SQLite cifrada

  Note over D: La base NO se abre hasta tener la llave
  alt Con la contraseña
    E->>B: contraseña
    B->>A: iniciarSesion
    A->>F: credencial (sal, verificador, llave envuelta)
    A->>A: PBKDF2 150 000 it → comprueba y desenvuelve la llave
  else Con el PIN del teléfono
    E->>B: "Entrar con el PIN"
    B->>A: entrarConDispositivo
    A->>K: leer llave (pide PIN, patrón o huella)
    K-->>A: llave
  end
  A->>D: abre con la llave
  A-->>B: Abierta → el router vuelve a donde estabas
```

## Crear la cuenta

```mermaid
sequenceDiagram
  actor E as Entrenador
  participant A as RepositorioAutenticacionLocal
  participant F as acceso.json
  participant D as Base SQLite

  E->>A: usuario + contraseña
  A->>A: genera llave de 256 bits y código de recuperación
  A->>F: guarda 2 credenciales con la llave envuelta (usuario al final)
  A->>D: cifra la base abierta en su sitio (PRAGMA hexrekey)
  Note over A,D: Si el cifrado falla, se deshace la cuenta
  A-->>E: muestra el código UNA vez
```
