import 'dart:convert';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/servicios.dart';
import '../errors/falla.dart';

/// Guarda la llave de la base en el Keystore de Android (o el Keychain de iOS),
/// protegida por el **PIN, patrón, contraseña o huella del teléfono**.
///
/// En Android la llave que cifra lo guardado es una llave AES del Keystore
/// (respaldada por el hardware seguro cuando el teléfono lo tiene) que **exige
/// identificarse ante el sistema en cada uso**: sin el PIN, ni siquiera la app
/// puede descifrar lo guardado. Por eso `requireBiometricsPerOperation` va
/// activado: sin él, el plugin desbloquea una vez por arranque y deja de pedir
/// el PIN mientras la app siga abierta. Si el teléfono cambia su bloqueo de
/// pantalla o se agrega una huella, el sistema invalida la llave y hay que
/// activar la entrada rápida otra vez.
///
/// Requiere Android 9 o más y un bloqueo de pantalla en el teléfono. En iOS se
/// usa el control de acceso de presencia del usuario (Face ID, Touch ID o código
/// del teléfono); no se pudo probar sin un Mac.
class AlmacenDeLlaveRapidaSegura implements AlmacenDeLlaveRapida {
  AlmacenDeLlaveRapidaSegura({FlutterSecureStorage? almacen})
    : _almacen = almacen ?? _crear();

  static const String _clave = 'llave_de_la_base';

  final FlutterSecureStorage _almacen;

  static FlutterSecureStorage _crear() => const FlutterSecureStorage(
    aOptions: AndroidOptions.biometric(
      enforceBiometrics: true,
      requireBiometricsPerOperation: true,
      // Cancelar el PIN no debe borrar lo guardado.
      resetOnError: false,
      biometricPromptTitle: 'Abrir LineupIQ',
      biometricPromptSubtitle: 'Usa el PIN, patrón o huella de tu teléfono',
      biometricPromptNegativeButton: 'Cancelar',
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.passcode,
      accessControlFlags: <AccessControlFlag>[AccessControlFlag.userPresence],
    ),
  );

  @override
  Future<bool> guardar(List<int> llave) async {
    try {
      await _almacen.write(key: _clave, value: base64Url.encode(llave));
      return true;
    } on PlatformException catch (e) {
      if (_canceloLaPersona(e)) return false;
      throw _traducir(e);
    }
  }

  @override
  Future<List<int>?> leer() async {
    try {
      final String? texto = await _almacen.read(key: _clave);
      if (texto == null) {
        throw const FallaDatos('La llave guardada en el teléfono ya no existe');
      }
      return base64Url.decode(base64Url.normalize(texto));
    } on PlatformException catch (e) {
      if (_canceloLaPersona(e)) return null;
      throw _traducir(e);
    } on FormatException {
      throw const FallaDatos('La llave guardada en el teléfono está dañada');
    }
  }

  @override
  Future<void> borrar() async {
    try {
      await _almacen.delete(key: _clave);
    } on PlatformException catch (e) {
      throw _traducir(e);
    }
  }

  /// El sistema avisa de que la persona cerró el cuadro del PIN (código 10), tocó
  /// "Cancelar" (13) o el cuadro se canceló (5); en iOS es el error -128.
  static bool _canceloLaPersona(PlatformException e) {
    final String texto = '${e.message} ${e.details}';
    return RegExp(r'Biometric authentication error \[(5|10|13)\]')
            .hasMatch(texto) ||
        texto.contains('-128') ||
        texto.toLowerCase().contains('user canceled') ||
        texto.toLowerCase().contains('user cancelled');
  }

  static Falla _traducir(PlatformException e) {
    final String texto = '${e.message}';
    if (texto.contains('BIOMETRIC_UNAVAILABLE')) {
      return FallaNoDisponible(texto);
    }
    return FallaDatos('No se pudo usar la llave del teléfono: $texto');
  }
}
