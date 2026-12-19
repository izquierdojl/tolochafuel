# Design

## Context

Ver `proposal.md` (motivación) y las specs de este change (comportamiento observable).
Restricciones del estado actual que determinan el diseño:

- El flujo de release ya publica en cada `vX.Y.Z` los cinco assets con nombre estable
  (`tolochafuel.apk`, `tolochafuel-windows-x64.zip`, `tolochafuel-linux-x64.tar.gz`,
  `.AppImage`, `.flatpak`) firmados con el keystore de release, y la API pública de
  GitHub devuelve por asset `size` y `digest` (`sha256:...`) — verificado contra la
  release `v0.10.1` al explorar. No hace falta tocar CI ni `release.yml`.
- `izquierdojl/tolochatracks` ya resolvió este problema solo para Android (change
  archivado `feature-09c144cf-actualizacion-desde-github-releases`): de ahí se portan
  el modelo de versión, el throttle diario, el descarte por versión, la descarga con
  sha256 en el stream y el canal del instalador. TolochaFuel añade escritorio
  (Windows y Linux), donde el patrón no aplica igual (ver Decisión 1).
- El `MainActivity.kt` de TolochaFuel es un stub vacío: no hay FileProvider, ni
  `res/xml/file_paths.xml`, ni dependencia `androidx.core` en gradle.
- Faltan en `pubspec.yaml` `crypto`, `path`, `path_provider` y `package_info_plus`;
  `http` ya es dependencia (la usa `ApiClient` para la API de precios).
- `AcercaDePantalla` es `StatelessWidget` y hoy no muestra la versión instalada;
  `ConfiguracionController` expone `ajustes` y aplica cambios con `_aplicar()` +
  `copyWith`, patrón que seguirán las claves nuevas.
- La shell (`ShellPantalla`) pone el `IndexedStack` directamente en el `body` del
  `Scaffold`; no existe el concepto de «sesión activa» de TolochaTracks que obligaba
  a diferir el aviso durante la grabación.

## Goals / Non-Goals

**Goals:**

- Comprobar la última release estable con una única petición pequeña, tanto al abrir
  la app (limitada) como a demanda, en las tres plataformas, sin bloquear el arranque.
- En Android, descargar el APK dentro de la app con progreso, cancelación y
  verificación de integridad, y entregarlo al instalador del sistema sin pasar por
  el navegador.
- En escritorio, ofrecer la descarga correcta (ZIP en Windows, página de la release
  en Linux) sin intentar sustituir binarios en ejecución.
- Mantener la app totalmente usable sin red y sin esta capacidad (consulta de
  precios, favoritos y avisos intactos si GitHub no responde).

**Non-Goals:**

- Auto-reemplazo de binarios en Windows/Linux, instalaciones desatendidas,
  pre-descarga automática, comprobaciones en segundo plano o reanudación de
  descargas (ver «Fuera de alcance» de la propuesta).
- Mostrar las notas de la release (`body`) más allá de versión y tamaño.

## Decisions

### 1. Fuente de datos: API pública de GitHub, un GET, asset por plataforma

`GET https://api.github.com/repos/izquierdojl/tolochafuel/releases/latest`
sin token, con cabecera
`User-Agent: TolochaFuel` (la API la exige). De la respuesta se usan `tag_name`,
`html_url` y el asset de la plataforma actual (`browser_download_url`, `size`,
`digest`):

| Plataforma | Asset buscado | Uso de su URL |
|---|---|---|
| Android | `tolochafuel.apk` | Descarga in-app y digest para verificar |
| Windows | `tolochafuel-windows-x64.zip` | Abrir en el navegador (`url_launcher_ext`) |
| Linux | `tolochafuel-linux-x64.tar.gz` | Solo existencia/tamaño de referencia; la acción abre `html_url` (página de la release) para que el usuario elija formato |

La plataforma se resuelve con una función inyectable construida sobre `dart:io`
`Platform` (patrón análogo al de `plataforma_avisos.dart`), sustituible en tests.
`/releases/latest` excluye por construcción pre-releases y borradores, que es justo
el canal deseado.

*Alternativas descartadas:* adivinar el formato de Linux (AppImage por env
`APPIMAGE`, Flatpak por `/.flatpak-info`) para descargar el asset exacto — frágil y
en Flatpak la descarga no podría instalarse desde el sandbox; descargar
`releases/latest/download/<asset>` directamente — no da versión, tamaño ni digest en
la misma petición; token autenticado — secretos en el APK, innecesario (el límite
sin token de 60 peticiones/hora por IP sobra con una comprobación diaria por
dispositivo).

### 2. Servicio inyectable sobre el paquete `http` ya presente

Interfaz `ServicioActualizaciones` en `lib/core/services/actualizaciones.dart` (la
nomenclatura existente del repo es `services`, no la `servicios` de TolochaTracks)
con dos operaciones: obtener la última release y descargar el APK a un `File`
informando del progreso por bytes con cancelación cooperativa. La implementación usa
`http`: `get` con timeout de 15 s para la comprobación y `send` (respuesta en
streaming) para la descarga, que sigue redirecciones —necesarias para el enlace de
descarga de GitHub— y escribe en `getTemporaryDirectory()/actualizacion/`, igual que
el temporal de compartir en otras apps. No se toca `ApiClient` de precios: es otro
problema (JSON pequeño, errores RFC 9457) y la constitución reserva `lib/core/api`
para la API de precios.

*Alternativa descartada:* portar literal el `HttpClient` de `dart:io` de
TolochaTracks — funciona, pero AGENTS.md §2 fija «HTTP con el paquete `http`» como
parte del stack cerrado y `http` ya está en dependencias; tras la interfaz el coste
de adaptación es pequeño y los tests usan fakes en ambos casos.

### 3. Modelo y comparación de versiones como funciones puras

Modelo inmutable en `lib/core/models/version_release.dart` con el parseo tolerante
del JSON (tag, URL de la release, URL/tamaño/digest del asset parametrizado por
plataforma; cualquier campo ausente o mal formado → resultado nulo) y la comparación
de la tripleta `X.Y.Z` (se ignora el `+build` de `PackageInfo.version` y la `v`
inicial de la etiqueta). Todo ello es unit-testeable sin plataforma, como el resto de
modelos del repo.

### 4. sha256 calculado durante la descarga (`crypto`), solo en Android

Se añaden `crypto` (oficial del equipo de Dart), `path` y `path_provider`. El digest
se calcula alimentando el mismo stream que escribe el archivo — sin releer ~56 MB al
terminar — y se compara contra el `digest` del asset (`sha256:<hex>`) de la misma
respuesta. Si el digest viniera ausente, se trata como no verificable: se borra la
descarga y no se abre el instalador (falla seguro). En escritorio no hay descarga
in-app y por tanto no hay verificación que hacer: la integridad la cubren HTTPS y la
descarga del navegador.

*Alternativa descartada:* calcular el hash en Kotlin con `MessageDigest` dentro del
canal de instalación — duplica la lógica fuera de Dart y no es testeable con los
fakes actuales; el instalador de Android ya rechaza APKs firmados con otra clave.

### 5. Controlador de la feature con estado observable

`ActualizacionesController` (`ChangeNotifier`,
`lib/features/actualizaciones/ui/`), registrado en el `MultiProvider` de `main.dart`
como el resto de controladores. Recibe el servicio de red, el servicio de instalador
(solo se usa en Android), la versión instalada (resuelta una vez en `main` desde
`PackageInfo`; si no se puede leer, el controlador no ofrece actualizaciones), el
`ConfiguracionController`, el resolver de plataforma y una función inyectable de
apertura de enlaces sobre `url_launcher`. Estados: sin comprobar, comprobando (solo
manual), al día, actualización disponible (con su `VersionRelease`), descargando
(bytes/total, solo Android), y error ya traducido a mensaje en español para la UI.
La UI no conoce GitHub ni Kotlin: solo observa estados y llama a `comprobarAlAbrir()`,
`comprobarManual()`, `descartarAhora()`, `descartarVersion()`, `actualizar()` y
`cancelarDescarga()`. En escritorio `actualizar()` abre el enlace y devuelve si lo
logró, para que el widget muestre un SnackBar si falla; en Android ejecuta el flujo
permiso → descarga → digest → instalador, con guarda de reentrada.

### 6. Throttle, descarte y preferencia en `ConfiguracionRepositorio`

Tres claves nuevas siguiendo el patrón tolerante existente (valor ausente o inválido
→ defecto, sin romper el arranque), con métodos en `ConfiguracionController`:

- `config.actualizaciones.auto` (bool, defecto `true`) — expone el interruptor.
- `config.actualizaciones.ultima` (int, millis epoch) — última comprobación **con
  respuesta recibida** (también manual): si la petición falla por red no se sella la
  fecha, para reintentarlo en el siguiente arranque en frío.
- `config.actualizaciones.descartada` (String) — etiqueta `vX.Y.Z` cuyo aviso se
  suprimió con «No avisar de esta versión».

El throttle automático es «han pasado ≥24 h desde `ultima`». «Ahora no» no persiste
nada: solo oculta el aviso en la sesión actual del controlador.

### 7. Comprobación al abrir sin bloquear el arranque

En `main()`, tras cargar favoritos/configuración/alias, se construye el controlador
y se lanza `comprobarAlAbrir()` **sin await** (fire-and-forget con captura de
errores): el arranque no espera a la red. El resultado llega por el controlador y el
banner aparece cuando la UI lo observe.

### 8. Banner en el shell, sin supresión por sesión

La pantalla principal (`ShellPantalla`) muestra el aviso como banner no modal sobre
el contenido cuando el controlador tiene una versión disponible no descartada. El
`IndexedStack` pasa a vivir en un `Column [AvisoActualizacion, Expanded(...)]`.
A diferencia de TolochaTracks no hay supresión por grabación: aquí no hay ninguna
operación en curso que interrumpir y el diálogo de descarga (solo Android) solo lo
abre la pulsación de «Actualizar», nunca en solitario. En escritorio la pulsación
abre directamente el enlace en el navegador.

### 9. Instalador del sistema vía nuevo canal, y apertura de enlaces en escritorio

Interfaz `ServicioInstalador` en `lib/core/services/instalador.dart` sobre el canal
`com.izquierdojl.tolochafuel/actualizacion`, con tres operaciones en
`MainActivity.kt` (hoy stub vacío; `configureFlutterEngine` con un único canal):

- `puedeInstalar()` → `packageManager.canRequestPackageInstalls()`.
- `pedirPermisoInstalacion()` → `Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES)`
  con la URI del paquete.
- `abrirInstalador(ruta)` → `FileProvider.getUriForFile` + `ACTION_VIEW` con MIME
  `application/vnd.android.package-archive` y `FLAG_GRANT_READ_URI_PERMISSION`, sin
  chooser (el destino es único).

Cambios nativos asociados: permiso `REQUEST_INSTALL_PACKAGES` en el manifest, nueva
ruta en `res/xml/file_paths.xml`
(`<cache-path name="actualizacion" path="actualizacion/" />`) y dependencia
`androidx.core:core-ktx` en `android/app/build.gradle.kts` (la misma que usa
TolochaTracks para FileProvider). Si el permiso falta, el controlador ofrece primero
la pantalla de ajustes de Android y reintento al volver.

En Windows/Linux no hay canal nativo: la acción abre `browser_download_url` (ZIP) o
`html_url` (release) con `url_launcher` en modo aplicación externa, como ya hacen
los enlaces de Acerca de; el controlador devuelve éxito/fracaso para el aviso en la
UI. En escritorio el servicio de instalador nunca se invoca.

### 10. Enmiendas a la constitución

`AGENTS.md`: §4 pasa a enumerar un segundo destino externo acotado (la API pública
de GitHub, solo al abrir la app y como mucho una vez al día si no se desactiva, sin
datos personales — en particular sin los precios ni la ubicación — ni envíos en
segundo plano); §5 añade `REQUEST_INSTALL_PACKAGES` con su motivo (abrir el
instalador del sistema sobre el APK descargado). Esas dos enmiendas son tareas del
propio change, igual que en TolochaTracks.

## Risks / Trade-offs

- **[Límite de 60 peticiones/hora por IP de la API sin token, con IP compartidas
  (NAT móvil)]** → Mitigación: una petición al día por dispositivo en automático +
  manuales del usuario; un fallo por límite se trata como «sin respuesta» silencioso
  y se reintenta en el siguiente arranque.
- **[La descarga Android se pausa si el sistema congela el proceso con la app en
  segundo plano]** → Se acepta en esta versión: la descarga está ligada al diálogo en
  primer plano; cancelar o perder la red borra el parcial y se puede reintentar.
- **[El `digest` desaparece de la respuesta en el futuro]** → Falla seguro en
  Android: sin digest no hay instalación.
- **[Gasto de datos (~56 MB) sin que el usuario lo espere]** → La descarga solo
  arranca tras «Actualizar», y el banner/diálogo anuncia el tamaño antes de empezar.
- **[Play Protect intercepta la primera instalación de APKs descargados]** →
  Observado en TolochaTracks: pide un escaneo y dictamina «seguro» antes de instalar;
  es el comportamiento estándar de Android, no bloquea el flujo.
- **[Una build debug no puede actualizar la release publicada (firma distinta)]** →
  La verificación manual del change debe hacerse con una build release firmada con
  el keystore de release (como en TolochaTracks), en emulador y si es posible en un
  dispositivo real.
- **[Doble toque o reentrada (banner + Acerca de)]** → El controlador ignora
  `actualizar()`/`comprobarManual()` si ya hay una operación en curso; el diálogo es
  el único punto de entrada a la descarga en Android.
- **[En Linux el tamaño anunciado es el del tar.gz, no el del formato elegido]** →
  Se acepta: la página de la release muestra el tamaño real de cada formato antes de
  descargar; el aviso solo orienta sobre el orden de magnitud.

## Migration Plan

- Sin migración de datos: las claves nuevas de `SharedPreferences` son tolerantes
  (defecto activado, sin fecha, sin versión descartada) y el resto de ajustes no se
  toca.
- La capacidad llega con la release que dispare el merge a `dev` (flujo §8); las
  instalaciones anteriores simplemente no ofrecerán el aviso hasta actualizar a esa
  versión, que es exactamente el comportamiento buscado (el aviso solo puede
  mostrarse cuando el código que lo muestra ya está instalado).
- Rollback: revertir el change; las claves nuevas quedarían huérfanas en
  `SharedPreferences` sin efecto, y GitHub Releases no se ve afectado.
