import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tolochafuel/app/shell/seccion_app.dart';
import 'package:tolochafuel/core/models/meta_datos.dart';
import 'package:tolochafuel/features/configuracion/data/configuracion_repositorio.dart';
import 'package:tolochafuel/features/configuracion/ui/acerca_de_pantalla.dart';
import 'package:tolochafuel/features/configuracion/ui/configuracion_controller.dart';
import 'package:tolochafuel/features/configuracion/ui/configuracion_pantalla.dart';

class RepositorioFalso extends ConfiguracionRepositorio {
  RepositorioFalso({this.inicial = const Ajustes()});

  Ajustes inicial;
  Ajustes? guardados;

  @override
  Future<Ajustes> cargar() async => inicial;

  @override
  Future<void> guardar(Ajustes ajustes) async {
    guardados = ajustes;
  }
}

Widget _pantalla(ConfiguracionController controller) =>
    ChangeNotifierProvider.value(
      value: controller,
      child: const MaterialApp(home: Scaffold(body: ConfiguracionPantalla())),
    );

void main() {
  Set<ThemeMode> seleccionado(WidgetTester tester) => tester
      .widget<SegmentedButton<ThemeMode>>(
        find.byType(SegmentedButton<ThemeMode>),
      )
      .selected;

  testWidgets('el selector de tema marca Sistema por defecto', (tester) async {
    final controller = ConfiguracionController(repositorio: RepositorioFalso());
    await controller.cargar();

    await tester.pumpWidget(_pantalla(controller));
    await tester.pumpAndSettle();

    expect(find.text('Sistema'), findsOneWidget);
    expect(find.text('Claro'), findsOneWidget);
    expect(find.text('Oscuro'), findsOneWidget);
    expect(seleccionado(tester), {ThemeMode.system});
  });

  testWidgets('cambia el tema al instante y lo persiste', (tester) async {
    final repositorio = RepositorioFalso();
    final controller = ConfiguracionController(repositorio: repositorio);
    await controller.cargar();

    await tester.pumpWidget(_pantalla(controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Claro'));
    await tester.pumpAndSettle();

    expect(controller.tema, ThemeMode.light);
    expect(repositorio.guardados!.tema, ThemeMode.light);
    expect(seleccionado(tester), {ThemeMode.light});

    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();

    expect(controller.tema, ThemeMode.dark);
    expect(repositorio.guardados!.tema, ThemeMode.dark);

    await tester.tap(find.text('Sistema'));
    await tester.pumpAndSettle();

    expect(controller.tema, ThemeMode.system);
    expect(repositorio.guardados!.tema, ThemeMode.system);
    expect(seleccionado(tester), {ThemeMode.system});
  });

  testWidgets('el selector de tema cabe en 320 px de ancho', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = ConfiguracionController(repositorio: RepositorioFalso());
    await controller.cargar();

    await tester.pumpWidget(_pantalla(controller));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Sistema'), findsOneWidget);
  });

  testWidgets('el radio va de 10 a 50 km con nota del máximo de la API', (
    tester,
  ) async {
    final controller = ConfiguracionController(repositorio: RepositorioFalso());
    await controller.cargar();

    await tester.pumpWidget(_pantalla(controller));
    await tester.pumpAndSettle();

    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.min, Ajustes.radioMinimoKm);
    expect(slider.max, Ajustes.radioMaximoKm);
    expect(find.text('Radio de búsqueda: 25 km'), findsOneWidget);
    expect(find.textContaining('máximo que permite la API'), findsOneWidget);

    await controller.cambiarRadio(40);
    await tester.pumpAndSettle();
    expect(find.text('Radio de búsqueda: 40 km'), findsOneWidget);
  });

  testWidgets('elige la pantalla inicial sin ofrecer Configuración', (
    tester,
  ) async {
    final repositorio = RepositorioFalso();
    final controller = ConfiguracionController(repositorio: repositorio);
    await controller.cargar();

    await tester.pumpWidget(_pantalla(controller));
    await tester.pumpAndSettle();
    expect(find.text('Cercanas'), findsOneWidget);

    await tester.tap(find.byType(DropdownButton<SeccionApp>));
    await tester.pumpAndSettle();
    expect(find.text('Configuración'), findsNothing);

    await tester.tap(find.text('Buscar').last);
    await tester.pumpAndSettle();

    expect(controller.pantallaInicial, SeccionApp.buscar);
    expect(repositorio.guardados!.pantallaInicial, SeccionApp.buscar);
    expect(find.text('Buscar'), findsOneWidget);
  });

  testWidgets('el interruptor de actualizaciones refleja y persiste el valor', (
    tester,
  ) async {
    final repositorio = RepositorioFalso();
    final controller = ConfiguracionController(repositorio: repositorio);
    await controller.cargar();

    await tester.pumpWidget(_pantalla(controller));
    await tester.pumpAndSettle();

    final interruptor = find.widgetWithText(
      SwitchListTile,
      'Comprobar actualizaciones al abrir la app',
    );
    await tester.scrollUntilVisible(interruptor, 200);
    await tester.pumpAndSettle();

    expect(find.textContaining('una vez al día'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(interruptor).value, isTrue);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(controller.comprobarActualizaciones, isFalse);
    expect(repositorio.guardados!.comprobarActualizaciones, isFalse);
    expect(tester.widget<SwitchListTile>(interruptor).value, isFalse);
  });

  testWidgets('Acerca de muestra atribución y licencias CC BY 4.0 y MIT', (
    tester,
  ) async {
    final controller = ConfiguracionController(repositorio: RepositorioFalso());
    await controller.cargar();

    await tester.pumpWidget(_pantalla(controller));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Acerca de…'), 200);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Acerca de…'));
    await tester.pumpAndSettle();

    expect(find.byType(AcercaDePantalla), findsOneWidget);
    expect(find.text('TolochaFuel'), findsOneWidget);
    expect(find.textContaining('Ministerio'), findsWidgets);
    expect(find.text(MetaDatos.atribucionPorDefecto), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Licencia CC BY 4.0'), 200);
    await tester.pumpAndSettle();

    expect(find.textContaining('CC BY 4.0'), findsOneWidget);
    expect(find.text('Licencia MIT del código'), findsOneWidget);
    expect(find.textContaining('código'), findsWidgets);

    await tester.scrollUntilVisible(find.text('Código en GitHub'), 200);
    await tester.pumpAndSettle();

    expect(find.text('Código en GitHub'), findsOneWidget);
  });
}
