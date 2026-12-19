import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tolochafuel/core/services/plataforma_actualizaciones.dart';
import 'package:tolochafuel/features/actualizaciones/ui/actualizaciones_controller.dart';
import 'package:tolochafuel/features/actualizaciones/ui/aviso_actualizacion.dart';
import 'package:tolochafuel/features/configuracion/ui/acerca_de_pantalla.dart';
import 'package:tolochafuel/features/configuracion/ui/configuracion_controller.dart';

import '../support/falsos_actualizaciones.dart';

final _ahoraFijo = DateTime(2026, 12, 19, 12);

Future<ConfiguracionController> _configuracion() async {
  SharedPreferences.setMockInitialValues({});
  final controller = ConfiguracionController();
  await controller.cargar();
  return controller;
}

ActualizacionesController _controlador({
  required FakeServicioActualizaciones servicio,
  required ConfiguracionController configuracion,
  FakeServicioInstalador? instalador,
  String versionInstalada = '0.10.1',
  PlataformaActualizacion plataforma = PlataformaActualizacion.android,
  FakeAperturaEnlaces? apertura,
}) {
  return ActualizacionesController(
    servicio: servicio,
    instalador: instalador ?? FakeServicioInstalador(),
    configuracion: configuracion,
    versionInstalada: versionInstalada,
    plataforma: plataforma,
    abrirEnlace: (apertura ?? FakeAperturaEnlaces()).call,
    ahora: () => _ahoraFijo,
  );
}

PackageInfo _info({String version = '0.10.1', String build = '21'}) {
  return PackageInfo(
    appName: 'TolochaFuel',
    packageName: 'com.izquierdojl.tolochafuel',
    version: version,
    buildNumber: build,
  );
}

Widget _conControlador(
  ConfiguracionController configuracion,
  ActualizacionesController actualizaciones,
  Widget hijo,
) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: configuracion),
      ChangeNotifierProvider.value(value: actualizaciones),
    ],
    child: MaterialApp(home: hijo),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Acerca de muestra la versión y confirma estar al día', (
    tester,
  ) async {
    final servicio = FakeServicioActualizaciones(
      release: releaseDePrueba(etiqueta: 'v0.10.1', version: '0.10.1'),
    );
    final controlador = _controlador(
      servicio: servicio,
      configuracion: await _configuracion(),
    );

    await tester.pumpWidget(
      _conControlador(
        controlador.configuracion,
        controlador,
        AcercaDePantalla(obtenerInformacion: () async => _info()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Versión 0.10.1 (21)'), findsOneWidget);
    expect(find.text('Comprobar ahora'), findsOneWidget);

    await tester.tap(find.text('Comprobar ahora'));
    await tester.pumpAndSettle();

    expect(find.text('Ya estás en la última versión.'), findsOneWidget);
    expect(servicio.llamadasObtener, 1);
  });

  testWidgets('Acerca de: versión no disponible no bloquea la comprobación', (
    tester,
  ) async {
    final servicio = FakeServicioActualizaciones(
      release: releaseDePrueba(etiqueta: 'v0.10.1', version: '0.10.1'),
    );
    final controlador = _controlador(
      servicio: servicio,
      configuracion: await _configuracion(),
    );

    await tester.pumpWidget(
      _conControlador(
        controlador.configuracion,
        controlador,
        AcercaDePantalla(
          obtenerInformacion: () =>
              Future<PackageInfo>.error(Exception('sin datos')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Versión no disponible'), findsOneWidget);
    expect(find.text('Comprobar ahora'), findsOneWidget);

    await tester.tap(find.text('Comprobar ahora'));
    await tester.pumpAndSettle();
    expect(find.text('Ya estás en la última versión.'), findsOneWidget);
  });

  testWidgets('Acerca de sin conexión muestra el aviso en español', (
    tester,
  ) async {
    final servicio = FakeServicioActualizaciones(fallarObtener: true);
    final controlador = _controlador(
      servicio: servicio,
      configuracion: await _configuracion(),
    );

    await tester.pumpWidget(
      _conControlador(
        controlador.configuracion,
        controlador,
        AcercaDePantalla(obtenerInformacion: () async => _info()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Comprobar ahora'));
    await tester.pumpAndSettle();

    expect(find.textContaining('No se pudo comprobar'), findsOneWidget);
  });

  testWidgets('Acerca de en Windows ofrece descargar el ZIP', (tester) async {
    final release = releaseDePrueba(tamanoBytes: 13698535);
    final servicio = FakeServicioActualizaciones(release: release);
    final apertura = FakeAperturaEnlaces();
    final controlador = _controlador(
      servicio: servicio,
      configuracion: await _configuracion(),
      plataforma: PlataformaActualizacion.windows,
      apertura: apertura,
    );
    await controlador.comprobarManual();

    await tester.pumpWidget(
      _conControlador(
        controlador.configuracion,
        controlador,
        AcercaDePantalla(obtenerInformacion: () async => _info()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('v0.11.0'), findsWidgets);
    expect(find.text('Descargar'), findsOneWidget);

    await tester.tap(find.text('Descargar'));
    await tester.pumpAndSettle();

    expect(apertura.urls, [release.urlAsset]);
  });

  testWidgets('el banner se muestra y «Ahora no» lo oculta en la sesión', (
    tester,
  ) async {
    final servicio = FakeServicioActualizaciones(
      release: releaseDePrueba(tamanoBytes: 56708710),
    );
    final controlador = _controlador(
      servicio: servicio,
      configuracion: await _configuracion(),
    );
    await controlador.comprobarManual();

    await tester.pumpWidget(
      _conControlador(
        controlador.configuracion,
        controlador,
        const Scaffold(body: AvisoActualizacion()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nueva versión disponible'), findsOneWidget);
    expect(find.textContaining('v0.11.0'), findsOneWidget);
    expect(find.textContaining('54 MB'), findsOneWidget);

    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();

    expect(find.text('Nueva versión disponible'), findsNothing);
  });

  testWidgets('el banner «No avisar» persiste el descarte de esa versión', (
    tester,
  ) async {
    final servicio = FakeServicioActualizaciones(release: releaseDePrueba());
    final configuracion = await _configuracion();
    final controlador = _controlador(
      servicio: servicio,
      configuracion: configuracion,
    );
    await controlador.comprobarManual();

    await tester.pumpWidget(
      _conControlador(
        configuracion,
        controlador,
        const Scaffold(body: AvisoActualizacion()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('No avisar de esta versión'));
    await tester.pumpAndSettle();

    expect(find.text('Nueva versión disponible'), findsNothing);
    expect(configuracion.versionActualizacionDescartada, 'v0.11.0');
  });

  testWidgets('en Android el diálogo muestra el error de huella', (
    tester,
  ) async {
    final servicio = FakeServicioActualizaciones(
      release: releaseDePrueba(),
      descargaInvalida: true,
    );
    final instalador = FakeServicioInstalador();
    final controlador = _controlador(
      servicio: servicio,
      configuracion: await _configuracion(),
      instalador: instalador,
    );
    await controlador.comprobarManual();

    await tester.pumpWidget(
      _conControlador(
        controlador.configuracion,
        controlador,
        const Scaffold(body: AvisoActualizacion()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Actualizar'));
    await tester.pumpAndSettle();

    expect(find.text('Actualizar TolochaFuel'), findsOneWidget);
    expect(find.textContaining('huella'), findsOneWidget);
    expect(find.text('Entendido'), findsOneWidget);
    expect(instalador.rutasAbiertas, isEmpty);

    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    expect(find.text('Actualizar TolochaFuel'), findsNothing);
  });

  testWidgets('en Linux el banner abre la release y avisa si falla', (
    tester,
  ) async {
    final release = releaseDePrueba();
    final servicio = FakeServicioActualizaciones(release: release);
    final apertura = FakeAperturaEnlaces(resultado: false);
    final controlador = _controlador(
      servicio: servicio,
      configuracion: await _configuracion(),
      plataforma: PlataformaActualizacion.linux,
      apertura: apertura,
    );
    await controlador.comprobarManual();

    await tester.pumpWidget(
      _conControlador(
        controlador.configuracion,
        controlador,
        const Scaffold(body: AvisoActualizacion()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ver descarga'), findsOneWidget);

    await tester.tap(find.text('Ver descarga'));
    await tester.pumpAndSettle();

    expect(apertura.urls, [release.urlRelease]);
    expect(find.textContaining('navegador'), findsOneWidget);
  });
}
