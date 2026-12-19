import 'package:flutter_test/flutter_test.dart';
import 'package:tolochafuel/core/models/version_release.dart';

Map<String, Object?> _releaseJson({
  String etiqueta = 'v0.11.0',
  List<Map<String, Object?>>? assets,
}) {
  return {
    'tag_name': etiqueta,
    'html_url':
        'https://github.com/izquierdojl/tolochafuel/releases/tag/$etiqueta',
    'assets':
        assets ??
        [
          {
            'name': 'tolochafuel.apk',
            'browser_download_url':
                'https://github.com/izquierdojl/tolochafuel/releases/download/$etiqueta/tolochafuel.apk',
            'size': 56708710,
            'digest': 'sha256:abc123',
          },
          {
            'name': 'tolochafuel-windows-x64.zip',
            'browser_download_url':
                'https://github.com/izquierdojl/tolochafuel/releases/download/$etiqueta/tolochafuel-windows-x64.zip',
            'size': 13698535,
            'digest': 'sha256:def456',
          },
        ],
  };
}

void main() {
  group('VersionRelease.desdeJson', () {
    test('extrae el asset de la plataforma pedida entre varios', () {
      final release = VersionRelease.desdeJson(
        _releaseJson(),
        nombreAsset: 'tolochafuel-windows-x64.zip',
      );

      expect(release, isNotNull);
      expect(release!.etiqueta, 'v0.11.0');
      expect(release.version, '0.11.0');
      expect(release.urlRelease, contains('/releases/tag/v0.11.0'));
      expect(release.urlAsset, endsWith('tolochafuel-windows-x64.zip'));
      expect(release.tamanoBytes, 13698535);
      expect(release.digest, 'sha256:def456');
    });

    test('sin asset esperado devuelve null', () {
      final release = VersionRelease.desdeJson(
        _releaseJson(),
        nombreAsset: 'tolochafuel-linux-x64.tar.gz',
      );

      expect(release, isNull);
    });

    test('JSON mal formado devuelve null', () {
      expect(
        VersionRelease.desdeJson(null, nombreAsset: 'tolochafuel.apk'),
        isNull,
      );
      expect(
        VersionRelease.desdeJson(
          'no es un mapa',
          nombreAsset: 'tolochafuel.apk',
        ),
        isNull,
      );
      expect(
        VersionRelease.desdeJson(
          _releaseJson(etiqueta: 'release-rara'),
          nombreAsset: 'tolochafuel.apk',
        ),
        isNull,
      );
      expect(
        VersionRelease.desdeJson({
          'tag_name': 'v0.11.0',
        }, nombreAsset: 'tolochafuel.apk'),
        isNull,
      );
      expect(
        VersionRelease.desdeJson(
          _releaseJson(assets: const []),
          nombreAsset: 'tolochafuel.apk',
        ),
        isNull,
      );
    });

    test('digest ausente queda null pero el parseo sigue siendo válido', () {
      final release = VersionRelease.desdeJson(
        _releaseJson(
          assets: [
            {
              'name': 'tolochafuel.apk',
              'browser_download_url': 'https://example.com/tolochafuel.apk',
              'size': 10,
            },
          ],
        ),
        nombreAsset: 'tolochafuel.apk',
      );

      expect(release, isNotNull);
      expect(release!.digest, isNull);
      expect(release.tamanoBytes, 10);
    });
  });

  group('compararVersiones y esVersionMayor', () {
    test('release mayor que la instalada', () {
      expect(esVersionMayor('0.11.0', '0.10.1'), isTrue);
      expect(compararVersiones('v0.11.0', '0.10.1'), greaterThan(0));
    });

    test('misma versión con distinto build no es mayor', () {
      expect(esVersionMayor('0.10.1', '0.10.1+21'), isFalse);
      expect(compararVersiones('v0.10.1', '0.10.1+99'), 0);
    });

    test('release menor no es mayor', () {
      expect(esVersionMayor('0.9.3', '0.10.1'), isFalse);
      expect(compararVersiones('0.9.3', '0.10.1'), lessThan(0));
    });

    test('versiones mal formadas no comparan', () {
      expect(esVersionMayor('rara', '0.10.1'), isFalse);
      expect(esVersionMayor('0.11.0', 'rara'), isFalse);
      expect(compararVersiones('1.2', '1.2.3'), isNull);
    });

    test('normalizarVersion limpia prefijos y sufijos', () {
      expect(normalizarVersion(' v1.2.3+45 '), '1.2.3');
      expect(normalizarVersion('V1.2.3-beta'), '1.2.3');
      expect(normalizarVersion('1.2'), isNull);
      expect(normalizarVersion('a.b.c'), isNull);
    });
  });
}
