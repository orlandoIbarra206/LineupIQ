# Modelo del dominio (diagrama de clases)

Refleja `lib/core/domain` y la lógica pura de `features/*/domain`. Los nombres de
las clases del diseño entregado se conservan donde existe equivalente; los cambios
están en `cambios-respecto-al-diseno-entregado.md`.

## Entidades y enumeraciones

```mermaid
classDiagram
  direction LR

  class Equipo { +String id +String nombre +TipoJuego tipoJuego }
  class Jugador { +String id +String equipoId +String nombre +Posicion posicion +int? numero }
  class Temporada { +String id +String equipoId +String nombre +bool activa }
  class Juego {
    +String id +String equipoId +String? temporadaId
    +CategoriaJuego categoria +TipoJuego tipoJuego
    +String rival +DateTime fechaHora +String? lugar
    +EstadoJuego estado +bool somosLocales
    +int entradasProgramadas +int bateadoresEnOrden
    +DateTime? iniciadoEn +DateTime? finalizadoEn
    +Mitad nuestraMitad
  }
  class Alineacion { +String id +String juegoId +List~String~ jugadorIds }
  class EventoTurno {
    +String id +int secuencia +DateTime marcaTiempo
    +String juegoId +String jugadorId +TipoResultado resultado
    +int entrada +Mitad mitad +int outsAntes +int outsGenerados
    +int carrerasAnotadas +int carrerasImpulsadas
  }
  class MovimientoCorredor { +String jugadorId +UbicacionCorredor desde +UbicacionCorredor hasta }
  class CarreraRival { +String juegoId +int entrada +int carreras }

  Equipo "1" o-- "*" Jugador : agrupa
  Equipo "1" o-- "*" Juego : disputa
  Equipo "1" o-- "*" Temporada
  Temporada "0..1" <-- "*" Juego
  Juego "1" *-- "0..1" Alineacion : orden al bat
  Juego "1" *-- "*" EventoTurno
  Juego "1" *-- "*" CarreraRival : por entrada
  Jugador "1" <-- "*" EventoTurno : protagoniza
  EventoTurno "1" *-- "1..*" MovimientoCorredor

  class TipoJuego { <<enum>> FASTPITCH SLOWPITCH }
  class EstadoJuego { <<enum>> PROGRAMADO EN_CURSO FINALIZADO CANCELADO }
  class CategoriaJuego { <<enum>> TEMPORADA AMISTOSO }
  class Posicion { <<enum>> P C 1B 2B 3B SS LF CF RF DH EF }
  class Mitad { <<enum>> ALTA BAJA }
  class UbicacionCorredor { <<enum>> BATEO B1 B2 B3 HOME OUT }
  class TipoResultado {
    <<enum>>
    SENCILLO DOBLE TRIPLE HOMERUN
    BASE_POR_BOLAS PONCHE OUT ERROR
    BATEADOR_GOLPEADO ELEVADO_SACRIFICIO JUGADA_SELECCION
    ROBO_BASE ATRAPADO_ROBANDO
    +esRobo bool
  }
  Equipo ..> TipoJuego
  Juego ..> EstadoJuego
  Juego ..> CategoriaJuego
```

## Lógica del deporte (funciones puras, sin Flutter ni base de datos)

La situación del juego **nunca se guarda**: se recalcula con `derivar(eventos)`.
Deshacer es quitar el último evento y volver a derivar.

```mermaid
classDiagram
  direction LR

  class MaquinaJuego {
    <<abstract final>>
    +resolver(situacion, resultado, bateadorId, correccion?) Jugada
    +resolverRobo(situacion, resultado, corredorId) Jugada
    +puedeRegistrar(situacion, resultado) bool
    +corredoresQueRoban(situacion) List
    +aplicar(situacion, jugada) SituacionJuego
    +aplicarEvento(situacion, evento) SituacionJuego
    +derivar(eventos) SituacionJuego
    +construirEvento(...) NuevoEventoTurno
  }
  class SituacionJuego { +int entrada +int outs +Bases bases +int turnosAlBat +int carrerasNosotros }
  class Bases { +String? primera +String? segunda +String? tercera }
  class Jugada { +TipoResultado resultado +String bateadorId +List movimientos +int outsGenerados +int carrerasAnotadas +int carrerasImpulsadas }
  class Marcador { +int nosotros +int rival +Map nosotrosPorEntrada +Map rivalPorEntrada }
  class VistaCaptura {
    +Juego juego +List orden +List eventos
    +SituacionJuego situacion +Marcador marcador
    +bateadorId String
    +entradasCompletas int
    +misericordia Misericordia?
    +corredoresQueRoban List
  }
  class ReglasModalidad {
    +int entradas +int bateadoresEnOrden
    +bool bateadorDesignado +bool permiteRobos
    +List misericordia
    +de(TipoJuego)$ ReglasModalidad
    +misericordiaCumplida(...) Misericordia?
  }
  class Misericordia { +int entradas +int diferencia +bool ganamos }

  class CalculadoraEstadisticas {
    +calcular(eventos) EstadisticasResumen
    +porJugador(eventos) Map
    +carrerasAnotadasPorJugador(eventos) Map
  }
  class EstadisticasResumen {
    +turnos +sencillos +dobles +triples +jonrones
    +basesPorBolas +ponches +outs +errores
    +golpeados +elevadosSacrificio +jugadasSeleccion
    +robos +atrapadoRobando +carrerasImpulsadas
    +alBat int
    +hits int
    +avg double?
    +obp double?
    +slg double?
    +ops double?
  }
  class DatosBoxScore { +marcador +lineas +bateadores +totales +golpeados +elevadosSacrificio +robos +atrapadosRobando }

  MaquinaJuego ..> SituacionJuego
  MaquinaJuego ..> Jugada
  SituacionJuego *-- Bases
  VistaCaptura o-- SituacionJuego
  VistaCaptura o-- Marcador
  VistaCaptura ..> ReglasModalidad
  ReglasModalidad ..> Misericordia
  CalculadoraEstadisticas ..> EstadisticasResumen
  DatosBoxScore ..> CalculadoraEstadisticas
```

## Repositorios (interfaces del dominio y sus implementaciones)

```mermaid
classDiagram
  direction LR
  class EquipoRepositorio { <<interface>> +observarActivo() +crear() +actualizar() }
  class JugadorRepositorio { <<interface>> }
  class JuegoRepositorio { <<interface>> +programar() +cambiarEstado() +guardarAlineacion() +guardarAsistencia() }
  class TemporadaRepositorio { <<interface>> }
  class EventoRepositorio { <<interface>> +agregar() +deshacerUltimo() +reemplazarUltimo() +observarPorJuego() +establecerCarrerasRival() }
  class PreferenciaRepositorio { <<interface>> +obtener() +guardar() +observar() +eliminar() }
  class AutenticacionRepositorio {
    <<interface>>
    +observarAcceso()
    +crearCuenta() +iniciarSesion() +cerrarSesion()
    +cambiarContrasena() +restablecerContrasena() +nuevoCodigoDeRecuperacion()
    +activarEntradaRapida() +desactivarEntradaRapida() +entrarConDispositivo()
  }
  class DerivadorDeClave { <<interface>> +derivar() }
  class AlmacenDeLlaveRapida { <<interface>> +guardar() +leer() +borrar() }
  class ServicioCompartir { <<interface>> +compartirArchivo() }

  class RepositorioEquipoDrift
  class RepositorioJuegoDrift
  class RepositorioEventoDrift
  class RepositorioPreferenciaDrift
  class PreferenciaRepositorioArchivo
  class RepositorioAutenticacionLocal
  class DerivadorPbkdf2EnHilo
  class AlmacenDeLlaveRapidaSegura
  class ServicioCompartirSharePlus

  EquipoRepositorio <|.. RepositorioEquipoDrift
  JuegoRepositorio <|.. RepositorioJuegoDrift
  EventoRepositorio <|.. RepositorioEventoDrift
  PreferenciaRepositorio <|.. RepositorioPreferenciaDrift
  PreferenciaRepositorio <|.. PreferenciaRepositorioArchivo
  AutenticacionRepositorio <|.. RepositorioAutenticacionLocal
  DerivadorDeClave <|.. DerivadorPbkdf2EnHilo
  AlmacenDeLlaveRapida <|.. AlmacenDeLlaveRapidaSegura
  ServicioCompartir <|.. ServicioCompartirSharePlus
  RepositorioAutenticacionLocal ..> PreferenciaRepositorioArchivo : guarda la cuenta
  RepositorioAutenticacionLocal ..> DerivadorPbkdf2EnHilo
  RepositorioAutenticacionLocal ..> AlmacenDeLlaveRapidaSegura
```

## Cuenta y acceso

```mermaid
classDiagram
  class EstadoAcceso { <<sealed>> }
  class SinCuenta
  class Bloqueada { +String usuario +int intentosFallidos +DateTime? esperaHasta +bool entradaRapida }
  class Abierta { +String usuario +bool entradaRapida }
  EstadoAcceso <|-- SinCuenta
  EstadoAcceso <|-- Bloqueada
  EstadoAcceso <|-- Abierta
  class Credencial { +int iteraciones +List sal +List hash +List llave }
  class LlaveDeDatos { <<abstract final>> +generar() +verificador() +envolver() +desenvolver() }
  class PoliticaIntentos { <<abstract final>> +espera(fallos) +restantes(fallos) }
  class Falla { <<sealed>> }
  Falla <|-- FallaValidacion
  Falla <|-- FallaRegla
  Falla <|-- FallaNoEncontrado
  Falla <|-- FallaDatos
  Falla <|-- FallaAcceso
  Falla <|-- FallaNoDisponible
```
