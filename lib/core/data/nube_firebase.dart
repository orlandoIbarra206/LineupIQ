import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/nube.dart';
import '../errors/falla.dart';
import 'sincronizador.dart';

/// Colección raíz: un documento por persona (`usuarios/{uid}`) con su perfil, y
/// debajo sus datos. Las reglas de seguridad solo dejan entrar a su dueño.
const String _usuarios = 'usuarios';

/// Convierte los errores de Firebase en [FallaNube].
Future<T> _traducir<T>(Future<T> Function() accion) async {
  try {
    return await accion();
  } on FirebaseAuthException catch (e) {
    throw FallaNube(_motivoDeAcceso(e.code), '${e.code}: ${e.message}');
  } on FirebaseException catch (e) {
    throw FallaNube(
      e.code == 'unavailable' ? MotivoNube.sinInternet : MotivoNube.otro,
      '${e.code}: ${e.message}',
    );
  }
}

MotivoNube _motivoDeAcceso(String codigo) => switch (codigo) {
  'email-already-in-use' => MotivoNube.correoEnUso,
  'invalid-email' => MotivoNube.correoInvalido,
  'weak-password' => MotivoNube.contrasenaDebil,
  'wrong-password' ||
  'user-not-found' ||
  'invalid-credential' ||
  'user-disabled' => MotivoNube.credenciales,
  'too-many-requests' => MotivoNube.demasiadosIntentos,
  'network-request-failed' => MotivoNube.sinInternet,
  'requires-recent-login' || 'user-token-expired' => MotivoNube.sinSesion,
  _ => MotivoNube.otro,
};

/// La cuenta de Firebase Authentication (correo y contraseña).
class CuentaNubeFirebase implements CuentaNube {
  CuentaNubeFirebase(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _perfil(String uid) =>
      _db.collection(_usuarios).doc(uid);

  @override
  String? get correoActual => _auth.currentUser?.email;

  @override
  Future<void> registrar({
    required String correo,
    required String contrasena,
    required String nombre,
  }) => _traducir(() async {
    final UserCredential credencial = await _auth
        .createUserWithEmailAndPassword(
          email: correo.trim(),
          password: contrasena,
        );
    final User usuario = credencial.user!;
    await usuario.updateDisplayName(nombre);
    // El perfil se encola: si la señal falla justo aquí, se sube solo después.
    unawaited(
      _perfil(usuario.uid)
          .set(<String, Object?>{
            'nombre': nombre,
            'correo': correo.trim(),
            'creadoEn': FieldValue.serverTimestamp(),
          })
          .catchError((Object _) {}),
    );
  });

  @override
  Future<String?> entrar({
    required String correo,
    required String contrasena,
  }) => _traducir(() async {
    final UserCredential credencial = await _auth.signInWithEmailAndPassword(
      email: correo.trim(),
      password: contrasena,
    );
    final User usuario = credencial.user!;
    try {
      final DocumentSnapshot<Map<String, dynamic>> perfil = await _perfil(
        usuario.uid,
      ).get();
      final Object? nombre = perfil.data()?['nombre'];
      if (nombre is String && nombre.isNotEmpty) return nombre;
    } on FirebaseException {
      // El nombre es un detalle: se usa el de la cuenta.
    }
    return usuario.displayName;
  });

  @override
  Future<void> cambiarContrasena({
    required String actual,
    required String nueva,
  }) => _traducir(() async {
    final User? usuario = _auth.currentUser;
    final String? correo = usuario?.email;
    if (usuario == null || correo == null) {
      throw const FallaNube(MotivoNube.sinSesion, 'No hay sesión en la nube');
    }
    await usuario.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: correo, password: actual),
    );
    await usuario.updatePassword(nueva);
  });

  @override
  Future<void> restablecerPorCorreo(String correo) =>
      _traducir(() => _auth.sendPasswordResetEmail(email: correo.trim()));

  @override
  Future<void> salir() => _traducir(_auth.signOut);
}

/// Los datos en Cloud Firestore, bajo `usuarios/{uid}/<colección>/<id>`.
///
/// Firestore guarda en el teléfono lo que no ha podido subir y lo envía solo al
/// volver la señal: por eso escribir no espera al servidor.
class AlmacenNubeFirestore implements AlmacenNube {
  AlmacenNubeFirestore(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  /// Cuánto se espera la respuesta del servidor antes de dar la escritura por
  /// encolada (sin señal, `commit` no termina hasta que vuelve).
  static const Duration _plazo = Duration(seconds: 8);

  /// El límite de Firestore es de 500 operaciones por lote.
  static const int _porLote = 400;

  DocumentReference<Map<String, dynamic>> get _propio {
    final String? uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const FallaNube(MotivoNube.sinSesion, 'No hay sesión en la nube');
    }
    return _db.collection(_usuarios).doc(uid);
  }

  @override
  Future<void> escribir(List<DocumentoNube> documentos) => _traducir(() async {
    final DocumentReference<Map<String, dynamic>> propio = _propio;
    for (int i = 0; i < documentos.length; i += _porLote) {
      final WriteBatch lote = _db.batch();
      for (final DocumentoNube d in documentos.skip(i).take(_porLote)) {
        lote.set(propio.collection(d.coleccion).doc(d.id), d.campos);
      }
      try {
        await lote.commit().timeout(_plazo);
      } on TimeoutException {
        // Sin señal: quedó en la cola de Firestore.
      }
    }
  });

  @override
  Future<Map<String, List<Map<String, Object?>>>> leerTodo() => _traducir(
    () async {
      final DocumentReference<Map<String, dynamic>> propio = _propio;
      final Map<String, List<Map<String, Object?>>> todo =
          <String, List<Map<String, Object?>>>{};
      for (final String coleccion in Sincronizador.colecciones) {
        final QuerySnapshot<Map<String, dynamic>> foto = await propio
            .collection(coleccion)
            .get(const GetOptions(source: Source.server));
        todo[coleccion] = <Map<String, Object?>>[
          for (final QueryDocumentSnapshot<Map<String, dynamic>> d in foto.docs)
            d.data(),
        ];
      }
      return todo;
    },
  );

  @override
  Future<bool> confirmarSubida(Duration plazo) => _traducir(() async {
    try {
      await _db.waitForPendingWrites().timeout(plazo);
      return true;
    } on TimeoutException {
      return false;
    }
  });
}
