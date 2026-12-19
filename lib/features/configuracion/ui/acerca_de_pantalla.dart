import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/models/meta_datos.dart';
import '../../../core/services/plataforma_actualizaciones.dart';
import '../../../core/utilidades/formato.dart';
import '../../actualizaciones/ui/actualizaciones_controller.dart';
import '../../actualizaciones/ui/dialogo_descarga.dart';

class AcercaDePantalla extends StatefulWidget {
  const AcercaDePantalla({super.key, this.obtenerInformacion});

  final Future<PackageInfo> Function()? obtenerInformacion;

  @override
  State<AcercaDePantalla> createState() => _AcercaDePantallaState();
}

class _AcercaDePantallaState extends State<AcercaDePantalla> {
  static const _urlLicencia = 'https://creativecommons.org/licenses/by/4.0/';
  static const _urlLicenciaMit = 'https://opensource.org/license/mit';
  static const _urlRepositorio = 'https://github.com/izquierdojl/tolochafuel';

  late final Future<PackageInfo> _info =
      (widget.obtenerInformacion ?? PackageInfo.fromPlatform)();

  Future<void> _abrirEnlace(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      // Sin navegador disponible: el texto de la licencia sigue visible.
    }
  }

  Future<void> _actualizar(BuildContext context) async {
    final controlador = context.read<ActualizacionesController>();
    if (controlador.plataforma.esAndroid) {
      await mostrarDialogoActualizacion(context);
      return;
    }
    final ok = await controlador.actualizar();
    if (!context.mounted || ok) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          controlador.errorDescarga ??
              'No se pudo abrir el navegador para descargar la actualización.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final secundario = tema.textTheme.bodyMedium?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
    );
    final actualizaciones = context.watch<ActualizacionesController?>();
    return Scaffold(
      appBar: AppBar(title: const Text('Acerca de TolochaFuel')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('TolochaFuel', style: tema.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            'Precios de carburantes de las gasolineras cercanas en España.',
            style: secundario,
          ),
          const SizedBox(height: 4),
          FutureBuilder<PackageInfo>(
            future: _info,
            builder: (context, snapshot) {
              final info = snapshot.data;
              final String texto;
              if (info != null) {
                texto = info.buildNumber.isEmpty
                    ? 'Versión ${info.version}'
                    : 'Versión ${info.version} (${info.buildNumber})';
              } else if (snapshot.hasError) {
                texto = 'Versión no disponible';
              } else {
                texto = 'Cargando versión…';
              }
              return Text(texto, style: secundario);
            },
          ),
          const SizedBox(height: 24),
          Text('Actualizaciones', style: tema.textTheme.titleSmall),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.system_update,
                        color: tema.colorScheme.tertiary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Buscar actualizaciones',
                        style: tema.textTheme.titleSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    actualizaciones == null
                        ? 'Consulta en GitHub si ya hay una versión '
                              'más nueva que la instalada.'
                        : actualizaciones.comprobando
                        ? 'Consultando la última versión en GitHub…'
                        : actualizaciones.hayActualizacion
                        ? 'La versión ${actualizaciones.actualizacionDisponible!.etiqueta} '
                              'está disponible '
                              '(${formatearTamanoArchivo(actualizaciones.actualizacionDisponible!.tamanoBytes)}).'
                        : actualizaciones.errorComprobacion ??
                              (actualizaciones.estaAlDia
                                  ? 'Ya estás en la última versión.'
                                  : 'Consulta en GitHub si ya hay una versión '
                                        'más nueva que la instalada.'),
                    style: tema.textTheme.bodySmall?.copyWith(
                      color:
                          actualizaciones != null &&
                              actualizaciones.errorComprobacion != null &&
                              !actualizaciones.hayActualizacion &&
                              !actualizaciones.estaAlDia
                          ? tema.colorScheme.error
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (actualizaciones != null &&
                      actualizaciones.hayActualizacion)
                    FilledButton.tonalIcon(
                      onPressed: actualizaciones.actualizando
                          ? null
                          : () => _actualizar(context),
                      icon: const Icon(Icons.download),
                      label: Text(actualizaciones.etiquetaAccion),
                    )
                  else
                    FilledButton.tonalIcon(
                      onPressed:
                          actualizaciones == null ||
                              actualizaciones.comprobando ||
                              actualizaciones.actualizando
                          ? null
                          : actualizaciones.comprobarManual,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Comprobar ahora'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Fuente de los datos', style: tema.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            'Los precios son los oficiales que las gasolineras comunican al '
            'Ministerio para la Transición Ecológica y el Reto Demográfico, '
            'servidos por Gasolina hoy. Se actualizan dos veces al día '
            '(sobre las 8:00 y las 20:00), así que no son precios en tiempo '
            'real.',
            style: secundario,
          ),
          const SizedBox(height: 16),
          Text('Atribución', style: tema.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(MetaDatos.atribucionPorDefecto, style: secundario),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.open_in_new, color: tema.colorScheme.primary),
            title: const Text('Licencia CC BY 4.0'),
            subtitle: const Text(
              'Datos reutilizables citando la fuente (Creative Commons '
              'Atribución 4.0).',
            ),
            onTap: () => _abrirEnlace(_urlLicencia),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.balance, color: tema.colorScheme.primary),
            title: const Text('Licencia MIT del código'),
            subtitle: const Text(
              'El código de TolochaFuel es abierto: puedes usarlo, '
              'modificarlo y distribuirlo citando la autoría.',
            ),
            onTap: () => _abrirEnlace(_urlLicenciaMit),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.code, color: tema.colorScheme.primary),
            title: const Text('Código en GitHub'),
            subtitle: const Text('izquierdojl/tolochafuel'),
            onTap: () => _abrirEnlace(_urlRepositorio),
          ),
        ],
      ),
    );
  }
}
