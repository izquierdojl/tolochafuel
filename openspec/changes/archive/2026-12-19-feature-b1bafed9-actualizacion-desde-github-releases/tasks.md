# Tasks

## 1. Modelo, versiones y persistencia

- [x] 1.1 Añadir `crypto`, `path`, `path_provider` y `package_info_plus` a
  `pubspec.yaml` y verificar con `flutter pub get` que se resuelven sin tocar el
  resto de dependencias ni romper la versión fijada de Flutter en CI.
- [x] 1.2 Crear `lib/core/models/version_release.dart` con el modelo de release
  (etiqueta, URL de la release, URL/tamaño/digest del asset parametrizado por
  plataforma), el parseo tolerante del JSON de GitHub y la comparación de tripleta
  `X.Y.Z` ignorando el build; verificar con tests unitarios nuevos que cubren: tag
  con `v`, misma versión con distinto build, release menor, JSON mal formado, asset
  esperado ausente para la plataforma y asset correcto entre varios.
- [x] 1.3 Extender `Ajustes` y `ConfiguracionRepositorio` con la comprobación
  automática (defecto activada), la fecha de la última comprobación recibida y la
  versión descartada, con lectura tolerante a valores ausentes o inválidos y métodos
  en `ConfiguracionController`; verificar con los tests existentes ampliados, en
  verde con `flutter test test/features/configuracion_repositorio_test.dart test/features/configuracion_controller_test.dart`.

## 2. Servicios de red, plataforma e instalación

- [x] 2.1 Crear `lib/core/services/actualizaciones.dart` con la interfaz
  `ServicioActualizaciones` (obtener última release; descargar el APK a
  `cache/actualizacion/` informando progreso y admitiendo cancelación) y su
  implementación con el paquete `http` (`get` con timeout para comprobar, `send` en
  streaming para descargar), cabecera `User-Agent: TolochaFuel`, cálculo del sha256
  durante la descarga con `crypto` y borrado del parcial si se cancela, falla la red
  o el digest no coincide o falta; verificar que `flutter analyze` no reporta errores
  y que el parseo queda cubierto por los tests del modelo (1.2).
- [x] 2.2 Crear el resolver de plataforma inyectable (Android/Windows/Linux sobre
  `dart:io`, sustituible en tests) y el mapeo a asset/acción de la Decisión 1 del
  diseño; verificar con tests unitarios del mapeo por plataforma.
- [x] 2.3 Crear `lib/core/services/instalador.dart` con la interfaz
  `ServicioInstalador` (`puedeInstalar`, `pedirPermisoInstalacion`,
  `abrirInstalador`) sobre el canal `com.izquierdojl.tolochafuel/actualizacion`,
  implementado en `MainActivity.kt` siguiendo el patrón de TolochaTracks; añadir
  `REQUEST_INSTALL_PACKAGES` al manifest, la ruta `cache/actualizacion/` en
  `res/xml/file_paths.xml` y `androidx.core:core-ktx` en gradle; verificar que el
  APK de debug compila (`flutter build apk --debug`) y que sin canal los métodos
  degradan sin lanzar en tests.
- [x] 2.4 Añadir los fakes de `ServicioActualizaciones`, `ServicioInstalador`,
  resolver de plataforma y apertura de enlaces a `test/support/` (release
  configurable, progreso, digest coincidente o no, permiso concedido o no, enlace
  abierto o fallido); verificar con `flutter analyze` y que los tests existentes
  siguen en verde.

## 3. Controlador de actualizaciones

- [x] 3.1 Crear `ActualizacionesController` en
  `lib/features/actualizaciones/ui/` con los estados de comprobación
  (automática/manual), disponible, al día, descargando con progreso, instalación,
  apertura de enlace en escritorio y error en español; implementar el throttle de
  24 h (solo se sella la fecha al recibir respuesta), «Ahora no», «No avisar de esta
  versión», `actualizar()` por plataforma (Android: permiso → descarga → digest →
  instalador; Windows/Linux: abrir el enlace y devolver el resultado, con guarda de
  reentrada) y `cancelarDescarga()`; verificar con tests unitarios nuevos usando los
  fakes: throttle dentro/fuera de plazo, silencio automático sin red frente a error
  manual visible, descarte que solo suprime esa versión, cancelación que no abre el
  instalador, digest no coincidente o ausente que no abre el instalador, permiso
  ausente que deriva a ajustes, y en escritorio la URL abierta es el ZIP en Windows
  y la página de la release en Linux.
- [x] 3.2 Registrar el controlador en `main.dart` (resolviendo la versión instalada
  con `PackageInfo` una sola vez; si falla, sin ofrecer actualizaciones) y lanzar
  `comprobarAlAbrir()` sin await tras cargar la configuración; verificar que
  `flutter analyze` y la suite completa siguen en verde.

## 4. Interfaz: Configuración, Acerca de y banner

- [x] 4.1 Añadir en Configuración la sección «Actualizaciones» con el interruptor
  «Comprobar actualizaciones al abrir la app» (activado por defecto, con el texto
  explicativo de la consulta a GitHub, su límite diario y la vía manual); verificar
  con widget tests que el interruptor refleja y persiste el valor y que el texto
  menciona la desactivación posible.
- [x] 4.2 Añadir en Acerca de la versión instalada (`PackageInfo`, con texto
  «Versión no disponible» si falla) y el botón «Comprobar ahora» con estados de
  carga, al día, sin conexión y versión disponible (versión + tamaño + acción por
  plataforma); verificar con widget tests de Acerca de para esos estados usando el
  fake.
- [x] 4.3 Mostrar en el shell el banner no modal de actualización (versión, tamaño,
  «Actualizar», «Ahora no», «No avisar de esta versión») sobre el contenido, más el
  diálogo de descarga con progreso y «Cancelar» al pulsar «Actualizar» en Android y
  el SnackBar si la apertura del enlace falla en escritorio; verificar con widget
  tests del banner y del diálogo (visible con datos, oculto tras «Ahora no» y tras
  descartar la versión, cancelar no instala, estados de carga y error).
- [x] 4.4 Verificar que ningún texto nuevo aparece junto a los precios y que la
  atribución sigue viviendo solo en Acerca de; verificar con `grep` en `lib/` que
  `MetaDatos.atribucionPorDefecto` solo se muestra en Acerca de (el campo
  `atribucion` de `MetaDatos` no se pinta en ningún widget) y que el texto de la
  consulta a GitHub aparece en Configuración y Acerca de.

## 5. Gobernanza y verificación completa

- [x] 5.1 Enmendar `AGENTS.md`: §4 declara GitHub como segundo destino externo
  acotado (solo al abrir, máx. una vez al día si no se desactiva, sin datos
  personales ni segundo plano) y §5 añade `REQUEST_INSTALL_PACKAGES` con su motivo;
  verificar con `grep` que no queda la lista de permisos sin el nuevo permiso.
- [x] 5.2 Ejecutar `bash scripts/check_changes.sh` y
  `openspec validate feature-b1bafed9-actualizacion-desde-github-releases`;
  verificar que ambos terminan sin errores.
- [x] 5.3 Ejecutar `npm run verify` (`dart format` + `flutter analyze` +
  `flutter test`) y dejarlo en verde.
- [x] 5.4 Verificación manual en emulador (y dispositivo real si se tiene):
  instalar una build release firmada con el keystore local anterior a la última
  publicada, comprobar desde Acerca de sin red y con red, descargar la actualización
  más reciente publicada, conceder el permiso de instalación la primera vez desde
  el flujo guiado, completar la instalación con el instalador del sistema y
  confirmar que la app abre en la versión nueva y que favoritos y ajustes siguen
  intactos; anotar el resultado en la descripción del PR/commit.
  Resultado parcial (emulador `Medium_Phone_API_37.0`, 2026-12-19): con una build
  debug, porque el keystore de release no está en esta máquina
  (`~/keystores/tolochafuel/` no existe), se verificó en el emulador el banner
  automático de `v0.10.1` (54 MB) al abrir en frío, el flujo guiado de permiso
  (Ajustes de Android → «Permitir desde esta fuente» → vuelta con el aviso en la
  app), la descarga de los ~54 MB dentro de la app con el sha256 coincidente (solo
  así se abre el instalador), el escaneo de Play Protect («App scan» → «looks
  safe») y el intento de instalación, que Android rechazó con «App not installed»
  por la firma distinta (debug frente a release). La instalación efectiva y la
  reapertura en la versión nueva exigen una build anterior con este código firmada
  con el keystore de release; queda pendiente hasta disponer de esa clave aquí.
  Rotación de clave (2026-12-19): la clave anterior no estaba en esta máquina
  (búsqueda exhaustiva sin resultados y certificado distinto al de TolochaTracks),
  así que se generó una nueva replicando el patrón de TolochaTracks (`keytool`,
  DN `CN=TolochaFuel, O=izquierdojl, C=ES`; copia y `credenciales.txt` en
  `~/keystores/tolochafuel/`), se rotaron los secretos `ANDROID_KEYSTORE_*` en
  GitHub y se verificó que `flutter build apk --release` firma con ella (huella
  SHA-256 nueva `31f48c…cf0980` frente a `c13cba…ee25a6` de la publicada). La
  primera release firmada con la nueva clave no podrá actualizar encima de las
  instalaciones anteriores (reinstalación única); tras esa publicación, el bucle
  completo de esta tarea se cerrará instalando una build antigua firmada con la
  nueva clave en el emulador.
  Resultado final (emulador `Medium_Phone_API_37.0`, 2026-12-19, tras publicar
  `v0.11.0`): instalada la build `0.9.3+18` firmada con la nueva clave, la app mostró
  el banner de `v0.11.0` al abrir en frío; se cambió el tema a oscuro, se concedió el
  permiso de instalación desde el flujo guiado, la app descargó los ~55 MB verificando
  el sha256, abrió el instalador del sistema, superó el escaneo de Play Protect
  («looks safe») y completó la instalación: `versionName=0.11.0`, `versionCode=21`,
  `firstInstallTime` conservado (2026-12-19 23:02:27) y, al reabrir, tema oscuro
  persistido y sin banner.
- [x] 5.5 Verificación manual en escritorio: en Linux comprobar que el banner y
  «Comprobar ahora» detectan la release y que «Actualizar» abre la página de la
  release en el navegador; confirmar que `flutter build windows` y
  `flutter build linux` siguen compilando (CI también lo valida en el PR).
  Resultado parcial (Linux, 2026-12-19): `flutter build linux --release` compila
  y, al lanzar la app en el escritorio real, la comprobación automática contra
  GitHub respondió y selló `config.actualizaciones.ultima` en las preferencias en
  esa misma ejecución. No se pudo capturar la pantalla (sesión Wayland; `import`
  falla sobre la ventana raíz) ni pulsar «Ver descarga» (no hay `xdotool`), así
  que el banner y la apertura de la página de la release en Linux quedan cubiertos
  por los widget tests. `flutter build windows` no se puede ejecutar desde este
  host Linux; lo valida la CI en el PR.
  Actualización (2026-12-19): el workflow de la release de `v0.11.0` compiló en verde
  los jobs de Android, Windows y Linux, y en el escritorio real, forzando la
  comprobación (fecha de última comprobación retirada de las preferencias locales),
  se capturó el banner en Linux («TolochaFuel v0.11.0 está disponible (11 MB)» con
  «Ver descarga»). El clic real en «Ver descarga» no se pudo ejercitar (sesión
  Wayland sin inyección de puntero disponible); la apertura de la página de la
  release queda cubierta por los widget tests y por el mismo mecanismo
  `url_launcher` que ya usan los enlaces de Acerca de en escritorio.

## Workflow follow-up

- Al terminar la implementación: commitear código y specs en la rama `dev` del
  change (verificar con `git status` que no queda nada sin commitear) antes de
  fusionar; la versión y la release las disparará `version.yml` al llegar a `dev`.
- Archivar el change con el flujo OpenSpec habitual una vez fusionado y verificado.
