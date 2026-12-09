import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/data/abrir_base_de_datos.dart';
import '../core/data/almacen_llave_rapida_segura.dart';
import '../core/data/base_de_datos.dart';
import '../core/data/datos_del_telefono.dart';
import '../core/data/derivador_pbkdf2.dart';
import '../core/data/llave_de_datos.dart';
import '../core/data/nube_firebase.dart';
import '../core/data/preferencia_archivo.dart';
import '../core/data/repositorio_autenticacion_local.dart';
import '../core/data/repositorio_equipo_drift.dart';
import '../core/data/repositorio_evento_drift.dart';
import '../core/data/repositorio_juego_drift.dart';
import '../core/data/repositorio_jugador_drift.dart';
import '../core/data/repositorio_preferencia_drift.dart';
import '../core/data/repositorio_temporada_drift.dart';
import '../core/data/selector_de_archivo_sistema.dart';
import '../core/data/servicio_compartir_share_plus.dart';
import '../core/data/servicio_respaldo_local.dart';
import '../core/data/sincronizador.dart';
import '../core/domain/acceso.dart';
import '../core/domain/entidades.dart';
import '../core/domain/nube.dart';
import '../core/domain/repositorios.dart';
import '../core/domain/respaldo.dart';
import '../core/domain/servicios.dart';

/// Proveedores raíz: la base de datos y los repositorios.
///
/// Las pruebas sustituyen [baseDeDatosProvider] por una base en memoria; el
/// resto de la aplicación solo conoce las interfaces de `core/domain`.

/// La base de datos cifrada. Con cuenta, no se abre hasta que la contraseña
/// desbloquea la llave ([llaveDeBaseProvider]).
final Provider<BaseDeDatos> baseDeDatosProvider = Provider<BaseDeDatos>((
  Ref ref,
) {
  final BaseDeDatos db = abrirBaseDeDatos(ref.watch(llaveDeBaseProvider));
  // La cuenta no puede leer este proveedor (sería un ciclo): le deja aquí cómo
  // cifrar esta base cuando se cree la cuenta.
  ref
      .watch(_cifradorDeBaseProvider)
      .registrar((List<int> llave) => cifrarBaseAbierta(db, llave));
  ref.onDispose(db.close);
  return db;
});

/// Punto de encuentro entre la base de datos y la cuenta, que no pueden
/// depender una de la otra: la base registra aquí cómo se cifra y la cuenta lo
/// pide al crearse.
final class _CifradorDeBase {
  Future<void> Function(List<int> llave)? _cifrar;

  void registrar(Future<void> Function(List<int> llave) cifrar) =>
      _cifrar = cifrar;

  Future<void> cifrar(List<int> llave) async {
    final Future<void> Function(List<int> llave)? cifrar = _cifrar;
    if (cifrar == null) {
      // Mejor fallar que dejar la base sin cifrar sin avisar.
      throw StateError('La base de datos todavía no está lista para cifrarse');
    }
    await cifrar(llave);
  }
}

final Provider<_CifradorDeBase> _cifradorDeBaseProvider =
    Provider<_CifradorDeBase>((Ref ref) => _CifradorDeBase());

final idGeneradorProvider = Provider<IdGenerador>((Ref ref) {
  const Uuid uuid = Uuid();
  return () => uuid.v4();
});

final relojProvider = Provider<Reloj>((Ref ref) => DateTime.now);

final equipoRepositorioProvider = Provider<EquipoRepositorio>(
  (Ref ref) => RepositorioEquipoDrift(
    ref.watch(baseDeDatosProvider),
    ref.watch(idGeneradorProvider),
    ref.watch(relojProvider),
  ),
);

final jugadorRepositorioProvider = Provider<JugadorRepositorio>(
  (Ref ref) => RepositorioJugadorDrift(
    ref.watch(baseDeDatosProvider),
    ref.watch(idGeneradorProvider),
    ref.watch(relojProvider),
  ),
);

final juegoRepositorioProvider = Provider<JuegoRepositorio>(
  (Ref ref) => RepositorioJuegoDrift(
    ref.watch(baseDeDatosProvider),
    ref.watch(idGeneradorProvider),
    ref.watch(relojProvider),
  ),
);

final temporadaRepositorioProvider = Provider<TemporadaRepositorio>(
  (Ref ref) => RepositorioTemporadaDrift(
    ref.watch(baseDeDatosProvider),
    ref.watch(idGeneradorProvider),
    ref.watch(relojProvider),
  ),
);

final eventoRepositorioProvider = Provider<EventoRepositorio>(
  (Ref ref) => RepositorioEventoDrift(
    ref.watch(baseDeDatosProvider),
    ref.watch(idGeneradorProvider),
    ref.watch(relojProvider),
  ),
);

final preferenciaRepositorioProvider = Provider<PreferenciaRepositorio>(
  (Ref ref) => RepositorioPreferenciaDrift(
    ref.watch(baseDeDatosProvider),
    ref.watch(relojProvider),
  ),
);

/// El cálculo lento del hash de la contraseña, en otro hilo. Las pruebas lo
/// sustituyen por uno directo y con pocas iteraciones.
final derivadorDeClaveProvider = Provider<DerivadorDeClave>(
  (Ref ref) => const DerivadorPbkdf2EnHilo(),
);

/// Dónde vive la cuenta: un archivo aparte, **fuera de la base de datos**, para
/// poder leerla antes de abrir la base cifrada (que necesita la contraseña).
final preferenciaAccesoProvider = Provider<PreferenciaRepositorio>(
  (Ref ref) => PreferenciaRepositorioArchivo(() async {
    final Directory carpeta = await getApplicationSupportDirectory();
    return File(p.join(carpeta.path, 'acceso.json'));
  }),
);

/// La llave de la base protegida por el PIN del teléfono (entrada rápida). Las
/// pruebas la sustituyen por una en memoria.
final almacenLlaveRapidaProvider = Provider<AlmacenDeLlaveRapida>(
  (Ref ref) => AlmacenDeLlaveRapidaSegura(),
);

/// La cuenta local (vive en este teléfono) y, a la vez, quien entrega la llave
/// de la base de datos. Con cuentas en la nube se cambian solo los dos
/// proveedores de abajo.
final Provider<RepositorioAutenticacionLocal> _cuentaLocalProvider =
    Provider<RepositorioAutenticacionLocal>(
      (Ref ref) => RepositorioAutenticacionLocal(
        ref.watch(preferenciaAccesoProvider),
        ref.watch(derivadorDeClaveProvider),
        ref.watch(relojProvider),
        iteracionesCodigo:
            RepositorioAutenticacionLocal.iteracionesCodigoPorOmision,
        cifrarBase: ref.watch(_cifradorDeBaseProvider).cifrar,
        almacenRapida: ref.watch(almacenLlaveRapidaProvider),
      ),
    );

/// La cuenta y su contraseña.
final autenticacionRepositorioProvider = Provider<AutenticacionRepositorio>(
  (Ref ref) => ref.watch(_cuentaLocalProvider),
);

/// Quién entrega la llave con la que se abre la base de datos.
final llaveDeBaseProvider = Provider<LlaveDeBase>(
  (Ref ref) => ref.watch(_cuentaLocalProvider),
);

/// El menú de compartir del sistema. Las pruebas lo sustituyen por uno falso.
final servicioCompartirProvider = Provider<ServicioCompartir>(
  (Ref ref) => const ServicioCompartirSharePlus(),
);

/// El selector de archivos del sistema, para elegir un respaldo. Las pruebas lo
/// sustituyen por uno falso.
final selectorDeArchivoProvider = Provider<SelectorDeArchivo>(
  (Ref ref) => const SelectorDeArchivoSistema(),
);

/// Respaldo y restauración de todos los datos del teléfono. Las pruebas lo
/// sustituyen por uno falso o lo arman con una carpeta temporal.
final servicioRespaldoProvider = Provider<ServicioRespaldo>(
  (Ref ref) => ServicioRespaldoLocal(
    base: ref.watch(baseDeDatosProvider),
    acceso: ref.watch(preferenciaAccesoProvider),
    derivador: ref.watch(derivadorDeClaveProvider),
    ahora: ref.watch(relojProvider),
    carpetaDeBase: getApplicationDocumentsDirectory,
    almacenRapida: ref.watch(almacenLlaveRapidaProvider),
  ),
);

/// Vuelve a leer la cuenta del archivo y a abrir la base de datos, como si la
/// app arrancara de nuevo. Se llama después de restaurar un respaldo, que
/// cambia los dos por debajo: el estado en memoria (sin cuenta, base abierta en
/// claro) ya no vale. Arrastra a todo lo que depende de ellos: los
/// repositorios, el acceso y las pantallas que los escuchan.
final reiniciarCuentaYBaseProvider = Provider<void Function()>(
  (Ref ref) =>
      () => ref.invalidate(_cuentaLocalProvider),
);

/// La cuenta en la nube (Firebase Authentication). Las pruebas la sustituyen por
/// una falsa.
final cuentaNubeProvider = Provider<CuentaNube>(
  (Ref ref) =>
      CuentaNubeFirebase(FirebaseAuth.instance, FirebaseFirestore.instance),
);

/// La base de datos en la nube (Cloud Firestore).
final almacenNubeProvider = Provider<AlmacenNube>(
  (Ref ref) =>
      AlmacenNubeFirestore(FirebaseAuth.instance, FirebaseFirestore.instance),
);

/// Sube lo que cambia y baja los datos en un teléfono nuevo.
final sincronizadorProvider = Provider<Sincronizador>(
  (Ref ref) => Sincronizador(
    ref.watch(baseDeDatosProvider),
    ref.watch(almacenNubeProvider),
    ref.watch(preferenciaRepositorioProvider),
  ),
);

/// El correo de la cuenta en la nube de este teléfono, o `null` si la cuenta es
/// solo local (de antes de la nube o restaurada de un respaldo).
final correoVinculadoProvider = StreamProvider<String?>(
  (Ref ref) =>
      ref.watch(preferenciaAccesoProvider).observar(clavePreferenciaCorreo),
);

/// Borrar la cuenta y los datos de este teléfono (al salir de la cuenta).
final datosDelTelefonoProvider = Provider<DatosDelTelefono>(
  (Ref ref) => DatosDelTelefonoLocal(
    base: ref.watch(baseDeDatosProvider),
    acceso: ref.watch(preferenciaAccesoProvider),
    carpetaDeBase: getApplicationDocumentsDirectory,
    almacenRapida: ref.watch(almacenLlaveRapidaProvider),
  ),
);

/// El equipo activo, o `null` si todavía no se creó ninguno.
final equipoActivoProvider = StreamProvider<Equipo?>(
  (Ref ref) => ref.watch(equipoRepositorioProvider).observarActivo(),
);

/// Quién puede usar la app ahora: sin cuenta, con la cuenta bloqueada (hay que
/// escribir la contraseña) o con la sesión abierta.
final accesoProvider = StreamProvider<EstadoAcceso>(
  (Ref ref) => ref.watch(autenticacionRepositorioProvider).observarAcceso(),
);

/// El código de recuperación recién generado, que hay que mostrar antes de
/// seguir. Solo vive en memoria: en cuanto la persona confirma que lo guardó se
/// descarta y no se puede volver a ver (en la base solo queda su hash).
class CodigoPendiente extends Notifier<String?> {
  @override
  String? build() => null;

  void mostrar(String codigo) => state = codigo;

  void descartar() => state = null;
}

final codigoPendienteProvider = NotifierProvider<CodigoPendiente, String?>(
  CodigoPendiente.new,
);
