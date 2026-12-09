import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// El proyecto de Firebase de LineupIQ (`lineupiq-a601a`): una app registrada
/// para Android y otra para iPhone, cada una con su identificador.
///
/// La clave de API de Firebase **no es un secreto**: va dentro de cualquier app
/// que use Firebase y solo identifica al proyecto. Lo que protege los datos son
/// las reglas de seguridad (`firestore.rules`): cada persona lee y escribe solo
/// lo suyo, y para eso hace falta haber iniciado sesión.
FirebaseOptions get opcionesDeFirebase =>
    defaultTargetPlatform == TargetPlatform.iOS
    ? _opcionesIos
    : _opcionesAndroid;

/// Datos de `google-services.json` de la app de Android.
const FirebaseOptions _opcionesAndroid = FirebaseOptions(
  apiKey: 'AIzaSyBn7pkIElY32z3dBU-oo1jCeUd9JxuoYjA',
  appId: '1:373681100827:android:81883140bb8f139c8e80be',
  messagingSenderId: '373681100827',
  projectId: 'lineupiq-a601a',
  storageBucket: 'lineupiq-a601a.firebasestorage.app',
);

/// App de iOS registrada en Firebase (`com.example.lineupiq`). Usa la misma
/// clave de API del proyecto, que acepta cualquier app.
const FirebaseOptions _opcionesIos = FirebaseOptions(
  apiKey: 'AIzaSyBn7pkIElY32z3dBU-oo1jCeUd9JxuoYjA',
  appId: '1:373681100827:ios:18c7ab29358073418e80be',
  messagingSenderId: '373681100827',
  projectId: 'lineupiq-a601a',
  storageBucket: 'lineupiq-a601a.firebasestorage.app',
  iosBundleId: 'com.example.lineupiq',
);
