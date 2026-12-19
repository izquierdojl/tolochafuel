# Design

## Context

Ver `proposal.md` — Why. Estado relevante antes del change:

- SDK local: Flutter **3.50.3** / Dart **3.14.3**; CI y documentación fijan **3.50.1**.
  `pubspec.yaml` declara `environment.sdk: ^3.14.0`.
- Android: AGP 9.5.2, Gradle 9.9.2, Kotlin 2.4.21, `compileSdk = flutter.compileSdkVersion`
  (36 por defecto en 3.50.3), `minSdk = 24`, `targetSdk = flutter.targetSdkVersion` (36).
  El SDK local tiene instalada la plataforma API 37 (`platforms/android-37.0`).
- Dart directas: `fl_chart 1.3.1`, `flutter_local_notifications 22.3.3`,
  `flutter_svg 2.5.0`, `geolocator 14.1.2`, `http 1.6.0`, `material_ui 1.11.1`,
  `provider 6.1.5+1`; dev al día.
- Notificaciones: `NotificacionesLocales` usa `initialize`, `show`, `cancel` y
  `cancelAll` con parámetros nombrados; en Windows inicializa sin `groupName`. Android ya
  declara `POST_NOTIFICATIONS`.
- Node: commitlint 21.2.4. GitHub Actions, AGP, Gradle y Kotlin ya están en las últimas
  estables.

## Goals / Non-Goals

**Goals:**

- Que SDK local, CI y documentación fijen la misma versión (Flutter 3.50.3).
- Subir directas y transitivas Dart a la última versión resoluble, incluida la major
  `flutter_local_notifications` 23.
- Mantener Android, Linux y Windows compilando y la suite de tests en verde sin cambiar
  comportamiento visible.
- Documentar las dependencias bloqueadas sin recurrir a `dependency_overrides`.

**Non-Goals:**

- Forzar versiones no resolubles o retirar `flutter_launcher_icons` para desbloquear
  `flutter_svg`.
- Cambiar AGP, Gradle, Kotlin, las GitHub Actions ni la estrategia de release.
- Añadir jobs de Windows a la CI de PR (se valida en el job `windows` de `release.yml`).
- Cambios funcionales, visuales o de datos; iOS, web y Play Store.

## Decisions

### 1. Fijar Flutter 3.50.3 en CI y documentación

Se sustituye `3.50.1` por `3.50.3` en los cinco usos de `ci.yml` y `release.yml`, y en
`AGENTS.md` §2 y `docs/desarrollo.md`. Es un parche dentro de la misma stable y usa Dart
3.14.3, así que no cambia la restricción `^3.14.0`. Alternativa considerada: dejar la CI
en 3.50.1 y actualizar solo paquetes; se descarta porque el SDK local ya es 3.50.3 y
dejaría una deriva entre lo que se valida y lo que se desarrolla.

### 2. Actualización Dart guiada por el resolutor, sin overrides

Se ejecuta `flutter pub upgrade --major-versions` (sube la restricción de
`flutter_local_notifications` a `^23.2.0`) y después `flutter pub upgrade` para resolver
las transitivas al máximo compatible. Alternativa considerada: fijar versiones a mano;
se descarta porque el resolutor conoce los conflictos del grafo.

- **Se acepta `flutter_local_notifications 23.2.0`**: es la única major y es resoluble.
  No hay cambios de firma en los métodos usados; sus requisitos de plataforma son
  Flutter ≥3.44 / Dart ≥3.12 (cubiertos), AGP ≥9.1.1 (tenemos 9.5.2) y `compileSdk` 37
  (ver decisión 3). En Android usa Kotlin DSL y `minSdk` 24, que ya cumplimos.
- **`flutter_svg` se queda en 2.5.1**: 2.6.0 exige `vector_graphics_compiler ^1.3.6`, que
  exige `cli_util ^0.6.0`, mientras `flutter_launcher_icons 0.14.4` (última publicada)
  fija `cli_util ^0.4.1`. No se retira el generador de iconos por una mejora de filtros
  SVG; se revisará cuando el plugin amplíe su restricción.
- **Transitivas bloqueadas, sin forzar**: `dbus 0.8.1` y `gsettings 0.2.9` chocan con
  `geoclue 0.1.1` (depende de `dbus ^0.7.3`); `xml 7.2.0` y
  `vector_graphics_compiler 1.3.9` chocan con el tope de `flutter_svg`;
  `material_color_utilities 0.13.1` y `test_api 0.7.16` están fijadas por el SDK de
  Flutter; `jni_util 1.0.1` y `cli_util 0.6.2` dependen de la misma restricción de
  `flutter_launcher_icons`.

### 3. `compileSdk = 37` explícito en la app

El plugin 23 compila su módulo Android con `compileSdk 37`; Flutter 3.50.3 aún genera 36
por defecto. AGP exige que la app compile al menos contra el `compileSdk` de sus
dependencias, así que `android/app/build.gradle.kts` fija `compileSdk = 37` en lugar de
`flutter.compileSdkVersion`. `targetSdk` y `minSdk` no cambian. La plataforma API 37 ya
está instalada en local; en CI, AGP la descarga si falta. Alternativa considerada:
quedarse en `flutter_local_notifications 22.3.3`; se descarta porque deja el único major
pendiente y el proyecto ya supera los requisitos de AGP/Kotlin.

### 4. Windows: `groupName` para conservar `cancel(id)`

`flutter_local_notifications` 23.1 añade paridad para apps Windows sin identidad de
paquete (el ZIP portable). Sin `groupName`, Windows no puede retirar una notificación
por tag; la app llama a `cancelar(id)` desde los avisos. Se añade `groupName: grupo`
(`avisos_precio`) a `WindowsInitializationSettings`. Es el único cambio de código de
plataforma y no afecta a Android ni Linux. Efecto conocido: las notificaciones mostradas
antes de actualizar no se podrán cancelar por id (son efímeras); un `cancelAll()` las
limpia si hiciera falta.

### 5. Commitlint 21.3.0 y verificación por capas

Se actualizan `@commitlint/cli` y `@commitlint/config-conventional` a `^21.3.0` con
`npm install --save-dev` y se regenera `package-lock.json`; es un minor de tooling y se
valida con un commit del historial.

La verificación es: `dart format`, `flutter analyze`, `flutter test` y `npm run verify`;
después `flutter build apk --release` y `flutter build linux --release`. Windows no se
puede compilar en Linux: lo valida el job `windows` de `release.yml` al fusionar en
`main`. Si el job fallara por C++20/CMake o por `groupName`, se corrige en un patch o se
revierte solo el salto de `flutter_local_notifications` y se documenta.

## Risks / Trade-offs

- **`compileSdk 37` no disponible en el runner de CI/release** → el SDK local ya la
  tiene; AGP la descarga automáticamente en `ubuntu-latest`. Si el runner la bloqueara,
  se añade `sdkmanager "platforms;android-37"` al job correspondiente.
- **`flutter_local_notifications 23` rompe el build Windows (C++20/CMake/`groupName`)** →
  el plugin ya fija `CXX_STANDARD 20` y el runner tiene CMake ≥3.14; el código añade
  `groupName`. Se valida en `release.yml`; si falla, se revierte solo esa major.
- **`material_ui` 1.14.0 o `http` 1.7.0 introducen avisos o cambios de comportamiento** →
  `flutter analyze` y `flutter test` los detectan; se corrigen de forma mínima sin
  cambiar comportamiento.
- **`geolocator 14.2.0` actualiza sus implementaciones de plataforma** → el build APK y
  Linux y los tests de ubicación lo cubren.
- **`flutter pub upgrade` resuelve menos de lo esperado** → se compara `flutter pub
  outdated` antes/después y se documenta lo bloqueado; no se usan overrides.
- **Rollback**: revertir el commit del change; el lock y las restricciones anteriores
  quedan en el historial y no se pierde ninguna publicación.

## Migration Plan

1. Actualizar la versión de Flutter en CI, `AGENTS.md` y `docs/desarrollo.md`.
2. Ejecutar `flutter pub upgrade --major-versions` y `flutter pub upgrade`; revisar
   `pubspec.yaml` y `pubspec.lock`.
3. Fijar `compileSdk = 37` y añadir `groupName` en Windows.
4. Corregir cualquier rotura de análisis/tests sin cambiar comportamiento.
5. Actualizar commitlint y regenerar el lock de Node.
6. Ejecutar `npm run verify`, `flutter build apk --release` y
   `flutter build linux --release`.
7. Archivar el change, commitear en `dev` y hacer push; vigilar la CI. Al fusionar en
   `main`, el flujo publica el patch y el job `windows` valida Windows.

## Open Questions

_(ninguna)_

## Resultado de la verificación

- `npm run verify` en verde: formato, `check_changes`, `flutter analyze` sin avisos y
  277 tests.
- `flutter build apk --release` genera
  `build/app/outputs/flutter-apk/app-release.apk` (56,8 MB) sin avisos de `compileSdk`.
  Sin `android/key.properties` en local queda firmado con la clave debug
  (`CN=Android Debug`), como define `android/app/build.gradle.kts`.
- `flutter build linux --release` genera `build/linux/x64/release/bundle/tolochafuel`.
  El entorno no tenía `clang` instalado (dependencia documentada en
  `docs/desarrollo.md`); la verificación se hizo con el clang 19 incluido en el NDK de
  Android (`~/Android/Sdk/ndk/28.2.13676358/toolchains/llvm/prebuilt/linux-x86_64/bin`)
  añadido al `PATH`, sin cambios en el proyecto.
- Windows no se puede compilar en Linux; lo valida el job `windows` de `release.yml`.
- `flutter pub outdated` tras la actualización: la única directa con versión `latest`
  no resoluble es `flutter_svg` 2.5.1 → 2.6.0; dev dependencies al día. Transitivas
  bloqueadas: `dbus` 0.7.15 → 0.8.1, `gsettings` 0.2.8 → 0.2.9, `jni_util` 1.0.0 →
  1.0.1, `material_color_utilities` 0.13.0 → 0.13.1, `vector_graphics_compiler`
  1.3.4 → 1.3.9, `xml` 7.0.1 → 7.2.0, `cli_util` 0.4.2 → 0.6.2 y `test_api` 0.7.14 →
  0.7.16.
