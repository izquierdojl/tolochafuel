# Proposal

Tipo de change: `feature` (declarado en `meta.yaml`). Plataformas afectadas: todas
(Android | Windows | Linux), con acción de actualización distinta por plataforma.

## Why

TolochaFuel se distribuye como APK, ZIP de Windows y paquetes de Linux en GitHub
Releases, pero la app instalada no sabe si existe una versión más nueva: el usuario
tiene que enterarse por fuera, descargar el artefacto con el navegador e instalarlo
a mano. Un aviso dentro de la app, con comprobación automática limitada y manual,
y descarga e instalación iniciadas desde la propia app en Android, cierra ese ciclo
sin backend propio, aprovechando que cada release `vX.Y.Z` ya publica los assets con
nombre estable y su `digest` sha256 en la API de GitHub (verificado contra `v0.10.1`).
El patrón ya está probado en `izquierdojl/tolochatracks`
(change `feature-09c144cf-actualizacion-desde-github-releases`) y se porta aquí
adaptándolo a las tres plataformas de TolochaFuel.

## What Changes

- Nueva capacidad de **comprobación de actualizaciones** contra la API pública de
  GitHub (`releases/latest` del repositorio `izquierdojl/tolochafuel`), sin
  autenticación:
  - Comprobación **automática al abrir la app en frío, como mucho una vez al día**,
    desactivable en Configuración; si no hay red o la petición falla, se ignora en
    silencio y la app sigue funcionando sin conexión.
  - Comprobación **manual** desde Acerca de («Comprobar ahora»), siempre disponible,
    con respuesta inmediata («Ya estás en la última versión», la nueva versión
    disponible o un aviso de falta de conexión).
- Cuando la versión publicada es mayor que la instalada, la app muestra un **banner
  no modal** en el shell con la versión disponible, el tamaño de descarga y las
  acciones «Actualizar», «Ahora no» y «No avisar de esta versión».
- **Acción de actualización por plataforma** al pulsar «Actualizar»:
  - **Android**: descarga del asset `tolochafuel.apk` dentro de la app, con progreso
    y cancelación, verificación del sha256 contra el `digest` de la release y
    apertura del instalador del sistema Android vía FileProvider. Si falta el
    permiso de instalación por app, se guía al usuario a los ajustes de Android una
    sola vez.
  - **Windows**: apertura en el navegador del asset `tolochafuel-windows-x64.zip`;
    el usuario lo extrae sobre la carpeta portable después de cerrar la app.
  - **Linux**: apertura en el navegador de la página de la release, para que el
    usuario elija entre tar.gz, AppImage y Flatpak; sin auto-reemplazo del binario.
- Nueva preferencia persistente en Configuración: «Comprobar actualizaciones al
  abrir la app» (activada por defecto).
- Acerca de muestra la versión instalada y gana el botón de comprobación manual;
  `AGENTS.md` se enmienda (§4 y §5) para declarar la consulta a GitHub como segundo
  destino externo, solo al abrir la app, sin datos personales ni envíos en segundo
  plano, y el permiso `REQUEST_INSTALL_PACKAGES` con su motivo.

## Capabilities

### New Capabilities

- `actualizaciones`: comprobación automática y manual de la última release en GitHub,
  comparación de versiones, aviso no intrusivo con descarte por versión, descarga e
  instalación in-app del APK en Android y descarga dirigida al navegador en
  escritorio (Windows: ZIP; Linux: página de la release).

### Modified Capabilities

- `configuracion`: la pantalla de Configuración gana el interruptor «Comprobar
  actualizaciones al abrir la app» persistente (activado por defecto), y Acerca de
  muestra la versión instalada y el botón de comprobación manual con su resultado.
  En TolochaFuel «Acerca de» es parte de esta capacidad, no una spec separada.

## Fuera de alcance

- **Instalación silenciosa o auto-reemplazo en escritorio**: en Windows el ejecutable
  en ejecución no se puede sobreescribir y en Linux convivirían tar.gz, AppImage y
  Flatpak con mecanismos distintos; la auto-actualización de binarios de escritorio,
  si se quiere, será un change aparte por plataforma.
- **Instalación desatendida en Android**: el instalador del sistema siempre pide
  confirmación; no se usará ningún mecanismo de device-owner.
- **Pre-descarga automática** de la nueva versión al detectarla: la descarga solo
  empieza cuando el usuario pulsa «Actualizar» (el APK ocupa ~56 MB).
- **Comprobaciones en segundo plano** con la app cerrada: no se reutiliza
  `workmanager` (reservado a los avisos de precios); la única automática es al abrir
  la app, una vez al día como máximo.
- **Canales distintos de la release estable**: `/releases/latest` excluye
  pre-releases y borradores; no habrá canal beta ni downgrade a versiones anteriores.
- **Play Store** y cualquier backend propio: la fuente sigue siendo GitHub Releases.
- **Reanudación de descargas interrumpidas** (rangos/resume): cancelar borra el
  parcial; se podrá descargar de nuevo.

## Impact

- **Nuevo código Dart**: servicio de actualizaciones inyectable tras interfaz en
  `lib/core/services/` (siguiendo la nomenclatura existente de `services`, no
  `servicios`), modelo `VersionRelease` con el nombre de asset parametrizable por
  plataforma y comparación de versiones como funciones puras en `lib/core/models/`,
  controlador de la feature `lib/features/actualizaciones/` (`data/` + `ui/`),
  banner en `lib/app/shell/` y ayuda `formatearTamanoArchivo` en
  `lib/core/utilidades/formato.dart`.
- **Nuevas dependencias**: `crypto` (sha256 de la descarga), `path` y
  `path_provider` (ruta temporal de descarga) y `package_info_plus` (versión
  instalada). La descarga usa el paquete `http` ya presente en streaming, sin tocar
  `ApiClient` de la API de precios.
- **Android**: permiso `REQUEST_INSTALL_PACKAGES` en el manifest (enmienda a la
  lista cerrada de permisos), nueva ruta `cache-path` para las descargas en
  `res/xml/file_paths.xml`, dependencia `androidx.core:core-ktx` para FileProvider
  y un canal `com.izquierdojl.tolochafuel/actualizacion` en `MainActivity.kt`
  (hoy stub vacío) para consultar el permiso, abrir los ajustes correspondientes y
  lanzar el instalador.
- **Persistencia**: nuevas claves en `ConfiguracionRepositorio` (interruptor de
  comprobación automática, fecha de la última comprobación recibida, versión
  descartada), con lectura tolerante a valores ausentes o inválidos.
- **UI**: sección «Actualizaciones» con interruptor en Configuración, versión y
  botón «Comprobar ahora» en Acerca de, banner en el shell y diálogo de descarga
  con progreso solo en Android; textos que explican la consulta a GitHub y su
  desactivación.
- **Sin cambios en CI ni en `release.yml`**: los assets ya tienen nombre estable y
  `digest` sha256 publicado por la propia API de GitHub.
- **Gobernanza**: enmienda de `AGENTS.md` §4 (GitHub como segundo destino externo
  acotado) y §5 (permiso de instalación justificado) en la misma rama del change.
- **Sin red**: todo el flujo degrada a silencio o a un aviso «sin conexión»; la
  consulta de precios, favoritos y avisos no dependen de esta capacidad.
