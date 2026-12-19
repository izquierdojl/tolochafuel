import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/models/version_release.dart';
import '../../../core/services/actualizaciones.dart';
import '../../../core/services/instalador.dart';
import '../../../core/services/plataforma_actualizaciones.dart';
import '../../configuracion/ui/configuracion_controller.dart';

Future<bool> _abrirEnlacePorDefecto(String url) async {
  try {
    return await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } on Object {
    return false;
  }
}

class ActualizacionesController extends ChangeNotifier {
  ActualizacionesController({
    required this.servicio,
    required this.instalador,
    required this.configuracion,
    required this.versionInstalada,
    required this.plataforma,
    Future<bool> Function(String url)? abrirEnlace,
    DateTime Function()? ahora,
  }) : _abrirEnlace = abrirEnlace ?? _abrirEnlacePorDefecto,
       _ahora = ahora ?? DateTime.now {
    configuracion.addListener(_propagarConfiguracion);
  }

  final ServicioActualizaciones servicio;
  final ServicioInstalador instalador;
  final ConfiguracionController configuracion;
  final String? versionInstalada;
  final PlataformaActualizacion plataforma;
  final Future<bool> Function(String url) _abrirEnlace;
  final DateTime Function() _ahora;

  VersionRelease? _ultimaRelease;
  bool _comprobando = false;
  bool _estaAlDia = false;
  String? _errorComprobacion;
  String? _etiquetaOcultaEnSesion;
  bool _descargando = false;
  bool _actualizando = false;
  bool _cancelarDescarga = false;
  bool _instaladorAbierto = false;
  int _progresoRecibidos = 0;
  int _progresoTotal = 0;
  String? _errorDescarga;
  String? _mensajePermiso;

  VersionRelease? get ultimaRelease => _ultimaRelease;
  bool get comprobando => _comprobando;
  bool get estaAlDia => _estaAlDia;
  String? get errorComprobacion => _errorComprobacion;
  bool get descargando => _descargando;
  bool get actualizando => _actualizando;
  int get progresoRecibidos => _progresoRecibidos;
  int get progresoTotal => _progresoTotal;
  String? get errorDescarga => _errorDescarga;
  String? get mensajePermiso => _mensajePermiso;
  bool get instaladorAbierto => _instaladorAbierto;

  double? get progresoFraccion {
    if (_progresoTotal <= 0) return null;
    final fraccion = _progresoRecibidos / _progresoTotal;
    return fraccion.clamp(0, 1).toDouble();
  }

  bool get hayActualizacion {
    final release = _ultimaRelease;
    final instalada = versionInstalada;
    return release != null &&
        instalada != null &&
        esVersionMayor(release.version, instalada);
  }

  VersionRelease? get actualizacionDisponible =>
      hayActualizacion ? _ultimaRelease : null;

  bool get avisoVisible {
    final release = actualizacionDisponible;
    if (release == null) return false;
    if (_etiquetaOcultaEnSesion == release.etiqueta) return false;
    return configuracion.versionActualizacionDescartada != release.etiqueta;
  }

  String get etiquetaAccion => switch (plataforma) {
    PlataformaActualizacion.android => 'Actualizar',
    PlataformaActualizacion.windows => 'Descargar',
    PlataformaActualizacion.linux => 'Ver descarga',
    PlataformaActualizacion.otro => 'Actualizar',
  };

  Future<void> comprobarAlAbrir() async {
    if (_comprobando || _actualizando) return;
    if (!configuracion.comprobarActualizaciones) return;
    final ultima = configuracion.ultimaComprobacionActualizacion;
    if (ultima != null &&
        _ahora().difference(ultima) < const Duration(hours: 24)) {
      return;
    }
    await _comprobar(manual: false);
  }

  Future<void> comprobarManual() async {
    if (_comprobando || _actualizando) return;
    await _comprobar(manual: true);
  }

  Future<void> _comprobar({required bool manual}) async {
    _comprobando = true;
    if (manual) {
      _errorComprobacion = null;
      _estaAlDia = false;
    }
    notifyListeners();
    try {
      final release = await servicio.obtenerUltimaRelease(plataforma);
      if (release == null) {
        if (manual) {
          _errorComprobacion =
              'No se pudo comprobar si hay una versión nueva. '
              'Revisa tu conexión e inténtalo de nuevo.';
        }
        return;
      }
      _ultimaRelease = release;
      if (_etiquetaOcultaEnSesion != null &&
          _etiquetaOcultaEnSesion != release.etiqueta) {
        _etiquetaOcultaEnSesion = null;
      }
      final instalada = versionInstalada;
      _estaAlDia =
          instalada != null && !esVersionMayor(release.version, instalada);
      await configuracion.registrarComprobacionActualizacion(_ahora());
    } on Object {
      if (manual) {
        _errorComprobacion =
            'No se pudo comprobar si hay una versión nueva. '
            'Revisa tu conexión e inténtalo de nuevo.';
      }
    } finally {
      _comprobando = false;
      notifyListeners();
    }
  }

  void descartarAhora() {
    _etiquetaOcultaEnSesion = actualizacionDisponible?.etiqueta;
    notifyListeners();
  }

  Future<void> descartarVersion() async {
    final release = actualizacionDisponible;
    if (release == null) return;
    await configuracion.descartarVersionActualizacion(release.etiqueta);
    notifyListeners();
  }

  Future<bool> actualizar() async {
    if (_actualizando) return false;
    final release = actualizacionDisponible;
    if (release == null) return false;
    _actualizando = true;
    _errorDescarga = null;
    _mensajePermiso = null;
    _instaladorAbierto = false;
    try {
      if (!plataforma.esAndroid) {
        return await _actualizarEnEscritorio(release);
      }
      if (!await instalador.puedeInstalar()) {
        await instalador.pedirPermisoInstalacion();
        _mensajePermiso =
            'Android necesita que permitas a TolochaFuel instalar '
            'actualizaciones. Hazlo en Ajustes y vuelve a pulsar Actualizar.';
        return false;
      }
      _descargando = true;
      _cancelarDescarga = false;
      _progresoRecibidos = 0;
      _progresoTotal = release.tamanoBytes;
      notifyListeners();
      final archivo = await servicio.descargarApk(
        release,
        progreso: (recibidos, total) {
          _progresoRecibidos = recibidos;
          _progresoTotal = total;
          notifyListeners();
        },
        cancelado: () => _cancelarDescarga,
      );
      _descargando = false;
      final abierto = await instalador.abrirInstalador(archivo.path);
      if (abierto) {
        _instaladorAbierto = true;
        return true;
      }
      _errorDescarga =
          'No se pudo abrir el instalador de Android. '
          'Inténtalo de nuevo en unos minutos.';
      return false;
    } on DescargaCanceladaException {
      _errorDescarga = null;
      return false;
    } on DescargaInvalidaException {
      _errorDescarga =
          'La descarga no es válida: la huella del archivo no coincide. '
          'Inténtalo de nuevo.';
      return false;
    } on Object {
      _errorDescarga =
          'No se pudo descargar la actualización. '
          'Revisa tu conexión e inténtalo de nuevo.';
      return false;
    } finally {
      _actualizando = false;
      _descargando = false;
      notifyListeners();
    }
  }

  Future<bool> _actualizarEnEscritorio(VersionRelease release) async {
    final url = plataforma.urlParaActualizar(release);
    if (url == null) return false;
    final abierto = await _abrirEnlace(url);
    if (!abierto) {
      _errorDescarga =
          'No se pudo abrir el navegador para descargar la actualización. '
          'Inténtalo de nuevo.';
    }
    return abierto;
  }

  void cancelarDescarga() {
    _cancelarDescarga = true;
  }

  void _propagarConfiguracion() {
    notifyListeners();
  }

  @override
  void dispose() {
    configuracion.removeListener(_propagarConfiguracion);
    super.dispose();
  }
}
