import 'package:flutter/foundation.dart';

import '../models/version_release.dart';

enum PlataformaActualizacion { android, windows, linux, otro }

PlataformaActualizacion plataformaActualizacionActual() =>
    switch (defaultTargetPlatform) {
      TargetPlatform.android => PlataformaActualizacion.android,
      TargetPlatform.windows => PlataformaActualizacion.windows,
      TargetPlatform.linux => PlataformaActualizacion.linux,
      _ => PlataformaActualizacion.otro,
    };

extension PlataformaActualizacionExtension on PlataformaActualizacion {
  String? get nombreAssetEsperado => switch (this) {
    PlataformaActualizacion.android => 'tolochafuel.apk',
    PlataformaActualizacion.windows => 'tolochafuel-windows-x64.zip',
    PlataformaActualizacion.linux => 'tolochafuel-linux-x64.tar.gz',
    PlataformaActualizacion.otro => null,
  };

  bool get esAndroid => this == PlataformaActualizacion.android;

  String? urlParaActualizar(VersionRelease release) => switch (this) {
    PlataformaActualizacion.android ||
    PlataformaActualizacion.windows => release.urlAsset,
    PlataformaActualizacion.linux => release.urlRelease,
    PlataformaActualizacion.otro => null,
  };
}
