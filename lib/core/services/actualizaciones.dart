import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/version_release.dart';
import 'plataforma_actualizaciones.dart';

class DescargaCanceladaException implements Exception {
  const DescargaCanceladaException();
}

class DescargaInvalidaException implements Exception {
  const DescargaInvalidaException();
}

class DescargaFallidaException implements Exception {
  const DescargaFallidaException();
}

typedef ProgresoDescarga = void Function(int recibidos, int total);

class _DigestCapturer implements Sink<Digest> {
  Digest? _valor;

  Digest get valor => _valor!;

  @override
  void add(Digest data) {
    _valor = data;
  }

  @override
  void close() {}
}

abstract interface class ServicioActualizaciones {
  Future<VersionRelease?> obtenerUltimaRelease(
    PlataformaActualizacion plataforma,
  );

  Future<File> descargarApk(
    VersionRelease release, {
    ProgresoDescarga? progreso,
    bool Function()? cancelado,
  });
}

class ServicioActualizacionesHttp implements ServicioActualizaciones {
  const ServicioActualizacionesHttp();

  static const _urlApi =
      'https://api.github.com/repos/izquierdojl/tolochafuel/releases/latest';
  static const _userAgent = 'TolochaFuel';

  static const _cabeceras = {
    'User-Agent': _userAgent,
    'Accept': 'application/vnd.github+json',
  };

  @override
  Future<VersionRelease?> obtenerUltimaRelease(
    PlataformaActualizacion plataforma,
  ) async {
    final nombreAsset = plataforma.nombreAssetEsperado;
    if (nombreAsset == null) return null;
    final cliente = http.Client();
    try {
      final respuesta = await cliente
          .get(Uri.parse(_urlApi), headers: _cabeceras)
          .timeout(const Duration(seconds: 15));
      if (respuesta.statusCode != HttpStatus.ok) return null;
      return VersionRelease.desdeJson(
        jsonDecode(utf8.decode(respuesta.bodyBytes)),
        nombreAsset: nombreAsset,
      );
    } on Object {
      return null;
    } finally {
      cliente.close();
    }
  }

  @override
  Future<File> descargarApk(
    VersionRelease release, {
    ProgresoDescarga? progreso,
    bool Function()? cancelado,
  }) async {
    final temporal = await getTemporaryDirectory();
    final carpeta = Directory(p.join(temporal.path, 'actualizacion'));
    if (!await carpeta.exists()) {
      await carpeta.create(recursive: true);
    }
    final archivo = File(p.join(carpeta.path, 'tolochafuel.apk'));
    if (await archivo.exists()) await archivo.delete();

    final cliente = http.Client();
    try {
      final peticion = http.Request('GET', Uri.parse(release.urlAsset))
        ..headers.addAll(_cabeceras);
      final respuesta = await cliente.send(peticion);
      if (respuesta.statusCode != HttpStatus.ok) {
        throw const DescargaFallidaException();
      }
      final longitud = respuesta.contentLength ?? 0;
      final total = longitud > 0 ? longitud : release.tamanoBytes;
      final digestSink = _DigestCapturer();
      final hashSink = sha256.startChunkedConversion(digestSink);
      final salida = archivo.openWrite();
      var recibidos = 0;
      try {
        await for (final chunk in respuesta.stream) {
          if (cancelado?.call() ?? false) {
            throw const DescargaCanceladaException();
          }
          salida.add(chunk);
          hashSink.add(chunk);
          recibidos += chunk.length;
          progreso?.call(recibidos, total);
        }
      } finally {
        await salida.close();
        hashSink.close();
      }
      if (!_digestCoincide(digestSink.valor.toString(), release.digest)) {
        throw const DescargaInvalidaException();
      }
      return archivo;
    } on DescargaCanceladaException {
      await _borrarSiExiste(archivo);
      rethrow;
    } on DescargaInvalidaException {
      await _borrarSiExiste(archivo);
      rethrow;
    } on DescargaFallidaException {
      await _borrarSiExiste(archivo);
      rethrow;
    } on Object {
      await _borrarSiExiste(archivo);
      rethrow;
    } finally {
      cliente.close();
    }
  }

  static bool _digestCoincide(String calculado, String? esperado) {
    if (esperado == null) return false;
    final limpio = esperado.trim().toLowerCase();
    final hexEsperado = limpio.startsWith('sha256:')
        ? limpio.substring('sha256:'.length)
        : limpio;
    return calculado.toLowerCase() == hexEsperado;
  }

  static Future<void> _borrarSiExiste(File archivo) async {
    try {
      if (await archivo.exists()) await archivo.delete();
    } on Object {
      // El temporal se limpia solo; no hay nada que avisar.
    }
  }
}
