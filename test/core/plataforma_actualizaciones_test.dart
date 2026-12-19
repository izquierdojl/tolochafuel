import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tolochafuel/core/models/version_release.dart';
import 'package:tolochafuel/core/services/plataforma_actualizaciones.dart';

const _release = VersionRelease(
  etiqueta: 'v0.11.0',
  version: '0.11.0',
  urlRelease: 'https://github.com/izquierdojl/tolochafuel/releases/tag/v0.11.0',
  urlAsset: 'https://example.com/asset',
  tamanoBytes: 123,
);

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('el resolver mapea la plataforma actual', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(plataformaActualizacionActual(), PlataformaActualizacion.android);

    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(plataformaActualizacionActual(), PlataformaActualizacion.windows);

    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(plataformaActualizacionActual(), PlataformaActualizacion.linux);

    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(plataformaActualizacionActual(), PlataformaActualizacion.otro);
  });

  test('cada plataforma espera su asset', () {
    expect(
      PlataformaActualizacion.android.nombreAssetEsperado,
      'tolochafuel.apk',
    );
    expect(
      PlataformaActualizacion.windows.nombreAssetEsperado,
      'tolochafuel-windows-x64.zip',
    );
    expect(
      PlataformaActualizacion.linux.nombreAssetEsperado,
      'tolochafuel-linux-x64.tar.gz',
    );
    expect(PlataformaActualizacion.otro.nombreAssetEsperado, isNull);
  });

  test('la URL de actualización depende de la plataforma', () {
    expect(
      PlataformaActualizacion.android.urlParaActualizar(_release),
      _release.urlAsset,
    );
    expect(
      PlataformaActualizacion.windows.urlParaActualizar(_release),
      _release.urlAsset,
    );
    expect(
      PlataformaActualizacion.linux.urlParaActualizar(_release),
      _release.urlRelease,
    );
    expect(PlataformaActualizacion.otro.urlParaActualizar(_release), isNull);
  });
}
