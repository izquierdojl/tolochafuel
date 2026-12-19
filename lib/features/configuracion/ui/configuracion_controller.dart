import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:flutter/foundation.dart';

import '../../../app/shell/seccion_app.dart';
import '../../../core/models/criterio_economicas.dart';
import '../data/configuracion_repositorio.dart';

class ConfiguracionController extends ChangeNotifier {
  ConfiguracionController({ConfiguracionRepositorio? repositorio})
    : repositorio = repositorio ?? ConfiguracionRepositorio();

  final ConfiguracionRepositorio repositorio;

  Ajustes ajustes = const Ajustes();
  bool cargado = false;
  String? aviso;

  ThemeMode get tema => ajustes.tema;

  double get radioKm => ajustes.radioKm;

  SeccionApp get pantallaInicial => ajustes.pantallaInicial;

  bool get comprobarActualizaciones => ajustes.comprobarActualizaciones;

  DateTime? get ultimaComprobacionActualizacion =>
      ajustes.ultimaComprobacionActualizacion;

  String? get versionActualizacionDescartada =>
      ajustes.versionActualizacionDescartada;

  Future<void> cargar() async {
    try {
      ajustes = await repositorio.cargar();
    } catch (_) {
      ajustes = const Ajustes();
      aviso = 'No se pudo leer la configuración guardada.';
    }
    cargado = true;
    notifyListeners();
  }

  Future<void> cambiarTema(ThemeMode modo) =>
      _aplicar(ajustes.copyWith(tema: modo));

  Future<void> cambiarRadio(double km) => _aplicar(
    ajustes.copyWith(
      radioKm: km
          .clamp(Ajustes.radioMinimoKm, Ajustes.radioMaximoKm)
          .toDouble(),
    ),
  );

  Future<void> cambiarPantallaInicial(SeccionApp seccion) {
    if (seccion == SeccionApp.configuracion) return Future.value();
    return _aplicar(ajustes.copyWith(pantallaInicial: seccion));
  }

  Future<void> cambiarCriterioEconomicas(CriterioEconomicas criterio) =>
      _aplicar(ajustes.copyWith(criterioEconomicas: criterio));

  Future<void> cambiarComprobacionActualizaciones(bool valor) =>
      _aplicar(ajustes.copyWith(comprobarActualizaciones: valor));

  Future<void> registrarComprobacionActualizacion(DateTime cuando) =>
      _aplicar(ajustes.copyWith(ultimaComprobacionActualizacion: cuando));

  Future<void> descartarVersionActualizacion(String etiqueta) =>
      _aplicar(ajustes.copyWith(versionActualizacionDescartada: etiqueta));

  Future<void> _aplicar(Ajustes nuevos) async {
    ajustes = nuevos;
    notifyListeners();
    try {
      await repositorio.guardar(nuevos);
    } catch (_) {
      aviso = 'No se pudo guardar la configuración en este dispositivo.';
      notifyListeners();
    }
  }
}
