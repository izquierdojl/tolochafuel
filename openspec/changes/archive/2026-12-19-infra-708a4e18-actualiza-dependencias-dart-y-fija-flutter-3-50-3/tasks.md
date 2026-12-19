# Tasks

## 1. SDK y documentación

- [x] 1.1 Cambiar `flutter-version` de `3.50.1` a `3.50.3` en los dos jobs de
  `.github/workflows/ci.yml` y en los tres de `.github/workflows/release.yml`;
  verificar con `grep -rn "3.50.1" .github/` que no queda ninguna referencia.
- [x] 1.2 Actualizar la versión fijada en `AGENTS.md` (§2) y `docs/desarrollo.md` a
  Flutter 3.50.3 / Dart 3.14.3; verificar con `grep -rn "3.50.1" AGENTS.md docs/` que
  no queda ninguna referencia y que `flutter analyze` y `flutter test` siguen en verde.

## 2. Dependencias Dart

- [x] 2.1 Ejecutar `flutter pub upgrade --major-versions` y `flutter pub upgrade`;
  verificar que `pubspec.yaml` sube `flutter_local_notifications` a `^23.2.0`, que
  `pubspec.lock` resuelve las directas (`fl_chart` 1.3.2, `flutter_svg` 2.5.1,
  `geolocator` 14.2.0, `http` 1.7.0, `material_ui` 1.14.0, `provider` 6.1.6) y que
  `flutter pub outdated` solo deja las bloqueadas documentadas en `design.md`.
- [x] 2.2 Fijar `compileSdk = 37` en `android/app/build.gradle.kts`; verificar con
  `flutter build apk --release` que el APK se genera y que no aparece el aviso de
  `compileSdk` del plugin 23.
- [x] 2.3 Añadir `groupName: grupo` a `WindowsInitializationSettings` en
  `lib/features/avisos/services/notificaciones_locales.dart`; verificar con
  `flutter analyze` y `flutter test` (incluidos los tests de avisos) en verde.
- [x] 2.4 Corregir cualquier rotura de API o aviso de deprecación de `material_ui`
  1.14.0, `geolocator` 14.2.0, `http` 1.7.0 o `fl_chart` 1.3.2 sin cambiar
  comportamiento; no hay estados de UI nuevos, así que la suite de widget tests
  existente (carga, error, vacío y con datos) debe seguir verde junto con
  `flutter analyze`.

## 3. Dependencias Node

- [x] 3.1 Actualizar `@commitlint/cli` y `@commitlint/config-conventional` a `^21.3.0`
  con `npm install --save-dev`, regenerar `package-lock.json` y validar `npx commitlint`
  sobre un commit reciente; verificar que `npm ci` sigue siendo reproducible.

## 4. Verificación e integración

- [x] 4.1 Ejecutar `npm run verify` y comprobar que formato, changes, análisis y tests
  quedan en verde.
- [x] 4.2 Compilar `flutter build apk --release` y `flutter build linux --release`;
  verificar que los artefactos existen y que el APK tiene la firma esperada (release si
  hay `android/key.properties`; debug en caso contrario).
- [x] 4.3 Revisar `flutter pub outdated` y dejar constancia en el change de las
  dependencias que siguen bloqueadas (`flutter_svg` 2.6.0, `dbus`/`gsettings`, `xml`,
  `material_color_utilities`, `test_api`); verificar que no queda ninguna directa
  actualizable salvo `flutter_svg`.

## Workflow follow-up

- Archivar el change con `openspec archive` y comprobar que `openspec/specs` no cambia
  (no hay deltas).
- Commitear todo en `dev` con `git status` limpio y hacer push.
- Vigilar la CI de `dev`; al fusionar en `main`, el bump automático de patch publica los
  artefactos y el job `windows` valida la compilación en Windows.
