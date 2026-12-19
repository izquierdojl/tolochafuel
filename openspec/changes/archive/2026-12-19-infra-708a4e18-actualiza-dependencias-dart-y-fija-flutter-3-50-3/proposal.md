# Proposal

## Why

El SDK local ya está en Flutter 3.50.3 / Dart 3.14.3, pero la CI y la documentación
siguen fijando 3.50.1, y el proyecto arrastra actualizaciones pendientes: seis
dependencias directas con versiones menores o parches, una major
(`flutter_local_notifications` 22 → 23) y 21 transitivas bloqueadas en el lock.
Alinear SDK, CI y paquetes evita diferencias entre lo que se prueba y lo que se publica,
incorpora correcciones y cierra la única actualización mayor pendiente mientras sigue
siendo resoluble.

## What Changes

- Fijar **Flutter 3.50.3** (stable, Dart 3.14.3) en `.github/workflows/ci.yml` (2 jobs)
  y `.github/workflows/release.yml` (3 jobs), y actualizar `AGENTS.md` §2 y
  `docs/desarrollo.md`.
- Actualizar el lock de dependencias Dart a la última versión resoluble:
  - Menores/parches: `fl_chart` 1.3.2, `flutter_svg` 2.5.1, `geolocator` 14.2.0,
    `http` 1.7.0, `material_ui` 1.14.0 y `provider` 6.1.6.
  - `flutter_local_notifications` **23.2.0** (**BREAKING** de plataforma: exige
    `compileSdk` 37, AGP 9.1.1 y Flutter 3.44/Dart 3.12; Windows pide C++20 y
    `groupName` para cancelar sin identidad de paquete).
  - Resolver las transitivas al máximo compatible con `flutter pub upgrade`.
- Subir `compileSdk` a **37** en `android/app/build.gradle.kts`: Flutter 3.50.3 fija 36
  por defecto y el plugin 23 exige 37.
- Añadir `groupName: grupo` a `WindowsInitializationSettings` para que `cancel(id)`
  siga retirando avisos en Windows sin MSIX.
- Alinear `@commitlint/cli` y `@commitlint/config-conventional` a **21.3.0** y regenerar
  `package-lock.json`.
- Verificar con `npm run verify`, `flutter build apk --release` y
  `flutter build linux --release`; Windows se valida en CI/release.
- Archivar el change, commitear en `dev` y publicar; al fusionar en `main`, el flujo
  aplica el patch automático.

Plataformas afectadas: todas. Android cambia por `compileSdk`; Windows por `groupName`;
Linux solo recibe las dependencias nuevas.

## Capabilities

### New Capabilities

_(ninguna: es infraestructura; no cambia comportamiento observable del producto)_

### Modified Capabilities

_(ninguna: no hay requisitos de producto nuevos ni alterados, por lo que el change
declara `skip_specs: true`)_

## Impact

- `pubspec.yaml` y `pubspec.lock` (directas y transitivas).
- `android/app/build.gradle.kts` (`compileSdk = 37`).
- `lib/features/avisos/services/notificaciones_locales.dart` (`groupName` en Windows).
- `.github/workflows/ci.yml` y `.github/workflows/release.yml`; `AGENTS.md` y
  `docs/desarrollo.md`.
- `package.json` y `package-lock.json` (commitlint).
- Release: artefactos reconstruidos con Flutter 3.50.3; sin cambios de UI ni de datos.

## Fuera de alcance

- Forzar `flutter_svg` 2.6.0: queda bloqueado por `flutter_launcher_icons` → `cli_util`;
  se revisará cuando el plugin actualice su restricción.
- Forzar transitivas no resolubles (`dbus`/`gsettings` por `geoclue`, `xml`/
  `vector_graphics_compiler` por el tope de `flutter_svg`, `material_color_utilities`/
  `test_api` por el SDK); no se usan `dependency_overrides`.
- Cambiar AGP, Gradle, Kotlin ni las GitHub Actions: ya están en las últimas estables.
- Cambios funcionales, de UI, datos o de la API; iOS, web, Play Store y Docker.
- Cambiar la estrategia de release, los secretos de firma o las ramas; subir a `1.0.0`.
