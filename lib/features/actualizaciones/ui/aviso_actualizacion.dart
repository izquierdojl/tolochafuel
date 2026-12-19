import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/services/plataforma_actualizaciones.dart';
import '../../../core/utilidades/formato.dart';
import 'actualizaciones_controller.dart';
import 'dialogo_descarga.dart';

class AvisoActualizacion extends StatelessWidget {
  const AvisoActualizacion({super.key});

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
    final controlador = context.watch<ActualizacionesController?>();
    if (controlador == null || !controlador.avisoVisible) {
      return const SizedBox.shrink();
    }
    final release = controlador.actualizacionDisponible!;
    final tema = Theme.of(context);
    final extra = switch (controlador.plataforma) {
      PlataformaActualizacion.windows =>
        ' Después de descargar el ZIP, extrae su contenido sobre la carpeta '
            'de la app con TolochaFuel cerrado.',
      PlataformaActualizacion.linux =>
        ' Elige el formato para tu equipo (tar.gz, AppImage o Flatpak) en la '
            'página que se abre.',
      _ => '',
    };
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      color: tema.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.system_update, color: tema.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Nueva versión disponible',
                    style: tema.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'TolochaFuel ${release.etiqueta} está disponible '
              '(${formatearTamanoArchivo(release.tamanoBytes)}).$extra',
              style: tema.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => _actualizar(context),
                  icon: const Icon(Icons.download),
                  label: Text(controlador.etiquetaAccion),
                ),
                TextButton(
                  onPressed: controlador.descartarAhora,
                  child: const Text('Ahora no'),
                ),
                TextButton(
                  onPressed: controlador.descartarVersion,
                  child: const Text('No avisar de esta versión'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
