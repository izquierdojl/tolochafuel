import 'dart:async';
import 'dart:io';

import 'package:tolochafuel/core/models/version_release.dart';
import 'package:tolochafuel/core/services/actualizaciones.dart';
import 'package:tolochafuel/core/services/instalador.dart';
import 'package:tolochafuel/core/services/plataforma_actualizaciones.dart';

class FakeServicioActualizaciones implements ServicioActualizaciones {
  FakeServicioActualizaciones({
    this.release,
    this.fallarObtener = false,
    this.descargaInvalida = false,
    this.descargaFallida = false,
    this.trozos = const [40, 40, 20],
    this.pausarEntreTrozos = false,
  });

  VersionRelease? release;
  bool fallarObtener;
  bool descargaInvalida;
  bool descargaFallida;
  final List<int> trozos;
  final bool pausarEntreTrozos;

  int llamadasObtener = 0;
  int llamadasDescarga = 0;
  PlataformaActualizacion? ultimaPlataformaPedida;

  @override
  Future<VersionRelease?> obtenerUltimaRelease(
    PlataformaActualizacion plataforma,
  ) async {
    llamadasObtener++;
    ultimaPlataformaPedida = plataforma;
    if (fallarObtener) return null;
    return release;
  }

  @override
  Future<File> descargarApk(
    VersionRelease release, {
    ProgresoDescarga? progreso,
    bool Function()? cancelado,
  }) async {
    llamadasDescarga++;
    if (descargaInvalida) throw const DescargaInvalidaException();
    if (descargaFallida) throw const DescargaFallidaException();
    final total = trozos.fold<int>(0, (suma, trozo) => suma + trozo);
    var recibidos = 0;
    for (final trozo in trozos) {
      if (cancelado?.call() ?? false) {
        throw const DescargaCanceladaException();
      }
      if (pausarEntreTrozos) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        if (cancelado?.call() ?? false) {
          throw const DescargaCanceladaException();
        }
      }
      recibidos += trozo;
      progreso?.call(recibidos, total);
    }
    final directorio = await Directory.systemTemp.createTemp(
      'fake-actualizacion',
    );
    final archivo = File('${directorio.path}/tolochafuel.apk');
    await archivo.writeAsBytes(List<int>.filled(total, 1));
    return archivo;
  }
}

class FakeServicioInstalador implements ServicioInstalador {
  FakeServicioInstalador({this.puede = true, this.abrirResultado = true});

  bool puede;
  bool abrirResultado;
  int llamadasPermiso = 0;
  final List<String> rutasAbiertas = [];

  @override
  Future<bool> puedeInstalar() async => puede;

  @override
  Future<void> pedirPermisoInstalacion() async {
    llamadasPermiso++;
  }

  @override
  Future<bool> abrirInstalador(String rutaArchivo) async {
    rutasAbiertas.add(rutaArchivo);
    return abrirResultado;
  }
}

class FakeAperturaEnlaces {
  FakeAperturaEnlaces({this.resultado = true});

  bool resultado;
  final List<String> urls = [];

  Future<bool> call(String url) async {
    urls.add(url);
    return resultado;
  }
}

VersionRelease releaseDePrueba({
  String etiqueta = 'v0.11.0',
  String version = '0.11.0',
  int tamanoBytes = 100,
  String? digest = 'sha256:abc',
}) {
  return VersionRelease(
    etiqueta: etiqueta,
    version: version,
    urlRelease:
        'https://github.com/izquierdojl/tolochafuel/releases/tag/$etiqueta',
    urlAsset: 'https://example.com/tolochafuel-$etiqueta.apk',
    tamanoBytes: tamanoBytes,
    digest: digest,
  );
}
