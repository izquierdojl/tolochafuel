import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el manifiesto principal de Android declara el permiso de red', () {
    final manifiesto = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(manifiesto, contains('android.permission.INTERNET'));
  });

  test(
    'el manifiesto declara el permiso de instalación de actualizaciones',
    () {
      final manifiesto = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();

      expect(
        manifiesto,
        contains('android.permission.REQUEST_INSTALL_PACKAGES'),
      );
      expect(manifiesto, contains('androidx.core.content.FileProvider'));
    },
  );

  test('el manifiesto principal declara el permiso de notificaciones', () {
    final manifiesto = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(manifiesto, contains('android.permission.POST_NOTIFICATIONS'));
  });
}
