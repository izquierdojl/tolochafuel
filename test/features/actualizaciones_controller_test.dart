import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tolochafuel/core/services/plataforma_actualizaciones.dart';
import 'package:tolochafuel/features/actualizaciones/ui/actualizaciones_controller.dart';
import 'package:tolochafuel/features/configuracion/ui/configuracion_controller.dart';
import 'package:tolochafuel/features/configuracion/data/configuracion_repositorio.dart';

import '../support/falsos_actualizaciones.dart';

final _ahoraFijo = DateTime(2026, 12, 19, 12);

Future<ConfiguracionController> _configuracion({
  bool comprobar = true,
  DateTime? ultima,
  String? descartada,
}) async {
  final valores = <String, Object>{};
  if (!comprobar) {
    valores[ConfiguracionRepositorio.claveComprobarActualizaciones] = false;
  }
  if (ultima != null) {
    valores[ConfiguracionRepositorio.claveUltimaComprobacion] =
        ultima.millisecondsSinceEpoch;
  }
  if (descartada != null) {
    valores[ConfiguracionRepositorio.claveVersionDescartada] = descartada;
  }
  SharedPreferences.setMockInitialValues(valores);
  final controller = ConfiguracionController();
  await controller.cargar();
  return controller;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ActualizacionesController crear({
    required FakeServicioActualizaciones servicio,
    FakeServicioInstalador? instalador,
    required ConfiguracionController configuracion,
    String? versionInstalada = '0.10.1',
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

  test('automática: dentro del plazo diario no pide nada a GitHub', () async {
    final servicio = FakeServicioActualizaciones(release: releaseDePrueba());
    final controller = crear(
      servicio: servicio,
      configuracion: await _configuracion(
        ultima: _ahoraFijo.subtract(const Duration(hours: 3)),
      ),
    );

    await controller.comprobarAlAbrir();

    expect(servicio.llamadasObtener, 0);
    expect(controller.hayActualizacion, isFalse);
  });

  test('automática: fuera de plazo comprueba y sella la fecha', () async {
    final servicio = FakeServicioActualizaciones(release: releaseDePrueba());
    final configuracion = await _configuracion(
      ultima: _ahoraFijo.subtract(const Duration(days: 2)),
    );
    final controller = crear(servicio: servicio, configuracion: configuracion);

    await controller.comprobarAlAbrir();

    expect(servicio.llamadasObtener, 1);
    expect(controller.hayActualizacion, isTrue);
    expect(controller.avisoVisible, isTrue);
    expect(configuracion.ultimaComprobacionActualizacion, _ahoraFijo);
  });

  test('automática desactivada nunca comprueba al abrir', () async {
    final servicio = FakeServicioActualizaciones(release: releaseDePrueba());
    final controller = crear(
      servicio: servicio,
      configuracion: await _configuracion(comprobar: false),
    );

    await controller.comprobarAlAbrir();
    expect(servicio.llamadasObtener, 0);

    await controller.comprobarManual();
    expect(servicio.llamadasObtener, 1);
    expect(controller.hayActualizacion, isTrue);
  });

  test('sin red: la automática calla y no sella; la manual avisa', () async {
    final servicio = FakeServicioActualizaciones(fallarObtener: true);
    final configuracion = await _configuracion();
    final controller = crear(servicio: servicio, configuracion: configuracion);

    await controller.comprobarAlAbrir();
    expect(controller.errorComprobacion, isNull);
    expect(configuracion.ultimaComprobacionActualizacion, isNull);

    await controller.comprobarManual();
    expect(controller.errorComprobacion, contains('No se pudo comprobar'));
  });

  test('estando al día la manual lo dice sin ofrecer descarga', () async {
    final servicio = FakeServicioActualizaciones(
      release: releaseDePrueba(etiqueta: 'v0.10.1', version: '0.10.1'),
    );
    final controller = crear(
      servicio: servicio,
      configuracion: await _configuracion(),
    );

    await controller.comprobarManual();

    expect(controller.estaAlDia, isTrue);
    expect(controller.hayActualizacion, isFalse);
    expect(controller.actualizacionDisponible, isNull);
  });

  test('sin versión instalada conocida no ofrece actualización', () async {
    final servicio = FakeServicioActualizaciones(release: releaseDePrueba());
    final controller = crear(
      servicio: servicio,
      configuracion: await _configuracion(),
      versionInstalada: null,
    );

    await controller.comprobarManual();

    expect(controller.hayActualizacion, isFalse);
    expect(controller.estaAlDia, isFalse);
  });

  test('«Ahora no» oculta en la sesión sin persistir el descarte', () async {
    final servicio = FakeServicioActualizaciones(release: releaseDePrueba());
    final configuracion = await _configuracion();
    final controller = crear(servicio: servicio, configuracion: configuracion);
    await controller.comprobarManual();
    expect(controller.avisoVisible, isTrue);

    controller.descartarAhora();

    expect(controller.avisoVisible, isFalse);
    expect(configuracion.versionActualizacionDescartada, isNull);
  });

  test('«No avisar de esta versión» solo suprime esa versión', () async {
    final servicio = FakeServicioActualizaciones(release: releaseDePrueba());
    final configuracion = await _configuracion();
    final controller = crear(servicio: servicio, configuracion: configuracion);
    await controller.comprobarManual();

    await controller.descartarVersion();
    expect(controller.avisoVisible, isFalse);
    expect(configuracion.versionActualizacionDescartada, 'v0.11.0');

    servicio.release = releaseDePrueba(etiqueta: 'v0.12.0', version: '0.12.0');
    await controller.comprobarManual();
    expect(controller.avisoVisible, isTrue);
  });

  test('Android: actualizar descarga y abre el instalador', () async {
    final servicio = FakeServicioActualizaciones(release: releaseDePrueba());
    final instalador = FakeServicioInstalador();
    final controller = crear(
      servicio: servicio,
      instalador: instalador,
      configuracion: await _configuracion(),
    );
    await controller.comprobarManual();

    final ok = await controller.actualizar();

    expect(ok, isTrue);
    expect(controller.instaladorAbierto, isTrue);
    expect(instalador.rutasAbiertas, hasLength(1));
    expect(instalador.rutasAbiertas.single, endsWith('tolochafuel.apk'));
  });

  test(
    'Android: cancelar la descarga no abre el instalador ni avisa error',
    () async {
      final servicio = FakeServicioActualizaciones(
        release: releaseDePrueba(),
        pausarEntreTrozos: true,
        trozos: const [10, 10, 10, 10, 10, 10, 10, 10],
      );
      final instalador = FakeServicioInstalador();
      final controller = crear(
        servicio: servicio,
        instalador: instalador,
        configuracion: await _configuracion(),
      );
      await controller.comprobarManual();

      final futuro = controller.actualizar();
      var intentos = 0;
      while (!controller.descargando && intentos++ < 100) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      expect(controller.descargando, isTrue);
      controller.cancelarDescarga();
      final ok = await futuro;

      expect(ok, isFalse);
      expect(controller.errorDescarga, isNull);
      expect(instalador.rutasAbiertas, isEmpty);
    },
  );

  test('Android: huella no coincidente no abre el instalador', () async {
    final servicio = FakeServicioActualizaciones(
      release: releaseDePrueba(),
      descargaInvalida: true,
    );
    final instalador = FakeServicioInstalador();
    final controller = crear(
      servicio: servicio,
      instalador: instalador,
      configuracion: await _configuracion(),
    );
    await controller.comprobarManual();

    final ok = await controller.actualizar();

    expect(ok, isFalse);
    expect(controller.errorDescarga, contains('huella'));
    expect(instalador.rutasAbiertas, isEmpty);
  });

  test('Android: sin permiso deriva a ajustes sin descargar', () async {
    final servicio = FakeServicioActualizaciones(release: releaseDePrueba());
    final instalador = FakeServicioInstalador(puede: false);
    final controller = crear(
      servicio: servicio,
      instalador: instalador,
      configuracion: await _configuracion(),
    );
    await controller.comprobarManual();

    final ok = await controller.actualizar();

    expect(ok, isFalse);
    expect(instalador.llamadasPermiso, 1);
    expect(servicio.llamadasDescarga, 0);
    expect(controller.mensajePermiso, contains('Android necesita'));
  });

  test('Windows: actualizar abre el ZIP y no descarga en la app', () async {
    final release = releaseDePrueba();
    final servicio = FakeServicioActualizaciones(release: release);
    final instalador = FakeServicioInstalador();
    final apertura = FakeAperturaEnlaces();
    final controller = crear(
      servicio: servicio,
      instalador: instalador,
      configuracion: await _configuracion(),
      plataforma: PlataformaActualizacion.windows,
      apertura: apertura,
    );
    await controller.comprobarManual();

    final ok = await controller.actualizar();

    expect(ok, isTrue);
    expect(apertura.urls, [release.urlAsset]);
    expect(servicio.llamadasDescarga, 0);
    expect(instalador.rutasAbiertas, isEmpty);
    expect(controller.etiquetaAccion, 'Descargar');
  });

  test('Linux: actualizar abre la página de la release', () async {
    final release = releaseDePrueba();
    final servicio = FakeServicioActualizaciones(release: release);
    final apertura = FakeAperturaEnlaces();
    final controller = crear(
      servicio: servicio,
      configuracion: await _configuracion(),
      plataforma: PlataformaActualizacion.linux,
      apertura: apertura,
    );
    await controller.comprobarManual();

    final ok = await controller.actualizar();

    expect(ok, isTrue);
    expect(apertura.urls, [release.urlRelease]);
    expect(controller.etiquetaAccion, 'Ver descarga');
  });

  test('Escritorio: si falla el navegador se avisa en español', () async {
    final servicio = FakeServicioActualizaciones(release: releaseDePrueba());
    final apertura = FakeAperturaEnlaces(resultado: false);
    final controller = crear(
      servicio: servicio,
      configuracion: await _configuracion(),
      plataforma: PlataformaActualizacion.windows,
      apertura: apertura,
    );
    await controller.comprobarManual();

    final ok = await controller.actualizar();

    expect(ok, isFalse);
    expect(controller.errorDescarga, contains('navegador'));
  });
}
