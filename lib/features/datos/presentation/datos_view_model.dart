import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/data/convertidores.dart';
import '../../../core/domain/entidades.dart';
import '../../../core/domain/repositorios.dart';
import '../../../core/domain/respaldo.dart';
import '../../../core/domain/servicios.dart';
import '../../../core/errors/falla.dart';
import '../domain/exportacion_csv.dart';
import 'datos_providers.dart';

/// Lo que se puede hacer desde la pantalla de Datos.
enum AccionDatos { respaldo, estadisticas, juegos, turnos }

/// Qué falló.
enum ErrorDatos {
  /// No se pudo preparar el respaldo (la base no se pudo copiar).
  respaldo,

  /// No se pudo preparar la hoja de cálculo.
  exportar,

  /// Se preparó el archivo, pero el sistema no pudo abrir el menú de compartir.
  compartir,
}

/// Estado de la pantalla de Datos: qué acción está en marcha y si falló.
final class DatosEstado {
  const DatosEstado({this.enProceso, this.error});

  final AccionDatos? enProceso;
  final ErrorDatos? error;
}

/// Hace el respaldo y exporta las hojas de cálculo, y lo entrega al menú de
/// compartir del sistema: desde ahí la persona lo guarda en Drive, lo manda por
/// WhatsApp o correo, o lo guarda en el teléfono.
class DatosAcciones extends Notifier<DatosEstado> {
  @override
  DatosEstado build() => const DatosEstado();

  /// Quita un error mostrado.
  void limpiarError() {
    if (state.error != null) state = const DatosEstado();
  }

  /// Genera el respaldo cifrado y lo comparte. Si la persona elige dónde
  /// guardarlo, anota la fecha como último respaldo; si cierra el menú sin
  /// elegir, no.
  Future<void> hacerRespaldo({required String texto, Rect? origen}) async {
    if (state.enProceso != null) return;
    // Todo lo de `ref` se toma antes de la primera espera: el notificador puede
    // descartarse si se cierra la pantalla a mitad de la acción.
    final ServicioRespaldo servicio = ref.read(servicioRespaldoProvider);
    final ServicioCompartir compartir = ref.read(servicioCompartirProvider);
    final PreferenciaRepositorio preferencias = ref.read(
      preferenciaRepositorioProvider,
    );
    final Reloj ahora = ref.read(relojProvider);
    state = const DatosEstado(enProceso: AccionDatos.respaldo);

    final ArchivoRespaldo archivo;
    try {
      archivo = await servicio.crear();
    } on Object {
      if (ref.mounted) state = const DatosEstado(error: ErrorDatos.respaldo);
      return;
    }

    try {
      final ResultadoCompartir resultado = await compartir.compartirArchivo(
        bytes: archivo.bytes,
        nombreArchivo: archivo.nombre,
        tipoMime: 'application/octet-stream',
        texto: texto,
        origen: origen,
      );
      if (resultado != ResultadoCompartir.cancelado) {
        await preferencias.guardar(
          clavePreferenciaUltimoRespaldo,
          '${aMilisegundos(ahora())}',
        );
      }
      if (ref.mounted) state = const DatosEstado();
    } on Object {
      if (ref.mounted) state = const DatosEstado(error: ErrorDatos.compartir);
    }
  }

  /// Genera la hoja de cálculo [que] (estadísticas, juegos o turnos) y la
  /// comparte como CSV.
  Future<void> exportar(
    AccionDatos que, {
    required String texto,
    Rect? origen,
  }) async {
    if (state.enProceso != null || que == AccionDatos.respaldo) return;
    final EquipoRepositorio equipos = ref.read(equipoRepositorioProvider);
    final JugadorRepositorio jugadores = ref.read(jugadorRepositorioProvider);
    final JuegoRepositorio juegos = ref.read(juegoRepositorioProvider);
    final EventoRepositorio eventos = ref.read(eventoRepositorioProvider);
    final ServicioCompartir compartir = ref.read(servicioCompartirProvider);
    final Reloj ahora = ref.read(relojProvider);
    state = DatosEstado(enProceso: que);

    final ArchivoCsv archivo;
    try {
      final Equipo? equipo = await equipos.observarActivo().first;
      if (equipo == null) throw const FallaNoEncontrado('No hay equipo');
      final DatosParaExportar datos = DatosParaExportar(
        equipo: equipo,
        jugadores: await jugadores.observarTodosPorEquipo(equipo.id).first,
        idsJugadoresActivos: <String>{
          for (final Jugador j
              in await jugadores.observarPorEquipo(equipo.id).first)
            j.id,
        },
        juegos: await juegos.observarPorEquipo(equipo.id).first,
        eventos: await eventos.observarPorEquipo(equipo.id).first,
        carrerasRival: await eventos
            .observarCarrerasRivalPorEquipo(equipo.id)
            .first,
      );
      archivo = switch (que) {
        AccionDatos.estadisticas => ExportacionCsv.estadisticas(datos, ahora()),
        AccionDatos.juegos => ExportacionCsv.juegos(datos, ahora()),
        AccionDatos.turnos => ExportacionCsv.turnos(datos, ahora()),
        AccionDatos.respaldo => throw StateError('No es una hoja de cálculo'),
      };
    } on Object {
      if (ref.mounted) state = const DatosEstado(error: ErrorDatos.exportar);
      return;
    }

    try {
      final Uint8List bytes = archivo.bytes;
      await compartir.compartirArchivo(
        bytes: bytes,
        nombreArchivo: archivo.nombre,
        tipoMime: 'text/csv',
        texto: texto,
        origen: origen,
      );
      if (ref.mounted) state = const DatosEstado();
    } on Object {
      if (ref.mounted) state = const DatosEstado(error: ErrorDatos.compartir);
    }
  }
}

final datosAccionesProvider =
    NotifierProvider.autoDispose<DatosAcciones, DatosEstado>(DatosAcciones.new);
