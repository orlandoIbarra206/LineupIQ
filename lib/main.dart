import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/lineup_app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Solo prepara Firebase (la cuenta y la base en la nube); no necesita señal.
  await Firebase.initializeApp(options: opcionesDeFirebase);
  runApp(const ProviderScope(child: LineupIqApp()));
}
