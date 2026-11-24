import 'package:drift_flutter/drift_flutter.dart';

import 'base_de_datos.dart';

/// Abre la base de datos real (archivo SQLite en el teléfono). Las pruebas
/// usan `BaseDeDatos(NativeDatabase.memory())` en su lugar.
BaseDeDatos abrirBaseDeDatos() => BaseDeDatos(driftDatabase(name: 'lineupiq'));
