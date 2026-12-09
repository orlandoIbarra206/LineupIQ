import 'package:firebase_core/firebase_core.dart';

/// El proyecto de Firebase de LineupIQ (`lineupiq-a601a`), con los datos de
/// `google-services.json` de la app de Android.
///
/// La clave de API de Firebase **no es un secreto**: va dentro de cualquier app
/// que use Firebase y solo identifica al proyecto. Lo que protege los datos son
/// las reglas de seguridad (`firestore.rules`): cada persona lee y escribe solo
/// lo suyo, y para eso hace falta haber iniciado sesión.
const FirebaseOptions opcionesDeFirebase = FirebaseOptions(
  apiKey: 'AIzaSyBn7pkIElY32z3dBU-oo1jCeUd9JxuoYjA',
  appId: '1:373681100827:android:81883140bb8f139c8e80be',
  messagingSenderId: '373681100827',
  projectId: 'lineupiq-a601a',
  storageBucket: 'lineupiq-a601a.firebasestorage.app',
);
