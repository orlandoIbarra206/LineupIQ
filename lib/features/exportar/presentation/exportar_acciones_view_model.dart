import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/proveedores.dart';
import '../../../core/domain/servicios.dart';
import '../../juegos/domain/box_score.dart';
import '../domain/formato_exportacion.dart';
import '../domain/pdf_box_score.dart';
import '../domain/textos_box_score.dart';
import 'exportar_providers.dart';

/// Qué falló al compartir.
enum ErrorExportar {
  /// No se pudo generar la imagen o el PDF.
  generar,

  /// Se generó, pero el sistema no pudo abrir el menú de compartir.
  compartir,
}

/// Estado de la acción de compartir.
sealed class ExportarEstado {
  const ExportarEstado();
}

final class ExportarInactivo extends ExportarEstado {
  const ExportarInactivo();
}

/// Preparando el archivo o abriendo el menú de compartir.
final class ExportarEnProceso extends ExportarEstado {
  const ExportarEnProceso(this.formato);

  final FormatoExportacion formato;
}

final class ExportarConError extends ExportarEstado {
  const ExportarConError(this.tipo);

  final ErrorExportar tipo;
}

/// Genera el archivo (imagen o PDF) y abre el menú de compartir del sistema.
class ExportarAcciones extends Notifier<ExportarEstado> {
  @override
  ExportarEstado build() => const ExportarInactivo();

  /// Quita un error mostrado (por ejemplo, al cambiar de formato).
  void limpiarError() {
    if (state is ExportarConError) state = const ExportarInactivo();
  }

  /// Genera el archivo de [formato] y lo comparte.
  ///
  /// [claveTarjeta] es la vista previa de la que sale la imagen; [texto]
  /// acompaña al archivo donde la otra app lo admite.
  Future<void> compartir({
    required FormatoExportacion formato,
    required DatosBoxScore datos,
    required TextosBoxScore textos,
    required GlobalKey claveTarjeta,
    required String texto,
    Rect? origen,
  }) async {
    if (state is ExportarEnProceso) return;
    // Todo lo que se necesita de `ref` se toma antes de la primera espera: el
    // notificador puede descartarse (si se cierra la pantalla) a mitad de la
    // acción.
    final ServicioCompartir servicio = ref.read(servicioCompartirProvider);
    final CapturadorImagen capturar = ref.read(capturadorImagenProvider);
    final Future<FuentesPdf> Function() cargarFuentes = ref.read(
      cargadorFuentesPdfProvider,
    );
    state = ExportarEnProceso(formato);

    final Uint8List bytes;
    try {
      bytes = switch (formato) {
        FormatoExportacion.imagen => await capturar(claveTarjeta),
        FormatoExportacion.pdf => await generarPdfBoxScore(
          datos,
          textos,
          await cargarFuentes(),
        ),
      };
    } on Object {
      if (ref.mounted) state = const ExportarConError(ErrorExportar.generar);
      return;
    }

    try {
      await servicio.compartirArchivo(
        bytes: bytes,
        nombreArchivo: nombreArchivoBoxScore(datos, formato),
        tipoMime: formato.tipoMime,
        texto: texto,
        asunto: textos.titulo,
        origen: origen,
      );
      if (ref.mounted) state = const ExportarInactivo();
    } on Object {
      if (ref.mounted) state = const ExportarConError(ErrorExportar.compartir);
    }
  }
}

final exportarAccionesProvider =
    NotifierProvider.autoDispose<ExportarAcciones, ExportarEstado>(
      ExportarAcciones.new,
    );
