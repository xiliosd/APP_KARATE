# APP_KARATE

## 1. Nombre y descripción

**Karate** (`app_karate`): aplicación Android que evalúa posturas (dachi) de karate Shotokan con
la cámara del teléfono. Las imágenes nunca salen del teléfono. Es multilenguaje (es/en) y la
primera versión es de uso personal del autor.

## 2. Enlaces de documentación

- [Diseño (spec)](docs/superpowers/specs/2026-12-21-app-karate-design.md)
- [Plan de la fase 1 (dachi)](docs/superpowers/plans/2026-12-21-fase-1-dachi.md)
- [Changelog](CHANGELOG.md)

## 3. Referencias de API

No aplica (sin API en v1).

## 4. Autores

Oscar (autor) con asistencia de Claude (Anthropic).

## 5. Distintivos

No aplica (sin CI aún).

## 6. Ambiente de pruebas

```sh
flutter test --coverage
dart run tool/check_coverage.dart coverage/lcov.info
```

El gate sale con código 1 si `lib/domain/` queda por debajo de 80 % o el total de `lib/` por
debajo de 60 % (se excluye `lib/l10n/`, código generado).

Pre-commit (formato, `flutter analyze` y `gitleaks` si está instalado):

```sh
git config core.hooksPath tool/hooks
```

`lib/data/pose/ml_kit_pose_camera.dart` y `lib/main.dart` dependen de la cámara y de ML Kit y no
se cargan en las pruebas; la lógica que sí se puede probar (mapeo de puntos, rotación y
NV21→JPEG, repositorio de grabaciones, controlador) está en unidades separadas con pruebas.

### Verificación en el teléfono (modo grabación)

1. Conectar el Android con depuración USB y ejecutar `flutter run`.
2. Aceptar el permiso de cámara. Ir a **Ajustes → Modo grabación**.
3. Apoyar el teléfono a 2–3 m, de lado (vista lateral). Escribir el elemento `zenkutsu-dachi`,
   la etiqueta `correcta`, elegir **Lateral** y pulsar **Grabar**; colocarse durante la cuenta
   regresiva de 5 s, sostener la postura unos segundos y pulsar **Detener y guardar**.
4. Copiar las grabaciones al PC:

   ```sh
   adb pull /sdcard/Android/data/co.appkarate.app_karate/files/recordings
   ```

5. Revisar el JSON (`<elemento>__<etiqueta>__<yyyyMMdd-HHmmss>.json`): solo las claves
   `formatVersion`, `elementId`, `label`, `expectedView`, `recordedAt` y `frames`; cada cuadro
   con `t`, `w`, `h` y `lm` de **33 puntos** `[x, y, z, likelihood]`; en piernas (índices 23–32:
   cadera, rodilla, tobillo, talón y punta del pie) `likelihood > 0.5` en la mayoría de cuadros.
   Si ML Kit no detecta bien a 2–3 m, anotarlo antes de seguir.

## 7. Deployment

Con el teléfono Android conectado (depuración USB activada):

```sh
flutter run --release
# o, con el APK ya compilado:
flutter install
```

## 8. Environment variables

No aplica (sin secretos en v1).

## 9. Screenshots

Pendiente.

## 10. Tech stack

- Flutter 3.47 / Dart 3.13, solo Android (`minSdk` 24, requisito de ML Kit).
- Localización con `flutter_localizations` + `intl` (gen-l10n, `lib/l10n/*.arb`).
- Cámara: `camera` 0.12.2 (flutter.dev), detección de pose: `google_mlkit_pose_detection` 1.0.3
  (flutter-ml.dev, modelo `accurate` en modo `stream`), `image` 4.13.1 (taosengine.com, NV21→JPEG
  en el teléfono), `path_provider` 2.1.7 (flutter.dev); pruebas: `fake_async` 1.3.3 (dart.dev).
- Lints: `flutter_lints`; formato: `dart format`.

## 11. Usage / examples

```sh
flutter pub get
flutter gen-l10n
flutter run
```

**Modo grabación** (Ajustes → Modo grabación): graba secuencias etiquetadas de puntos del
cuerpo (nunca imágenes) para calibrar criterios con datos reales. Etiquetas sugeridas:
`correcta` o `error: <qué está mal>`. Los archivos quedan en el almacenamiento externo de la app
(`files/recordings`); ver los pasos en *Ambiente de pruebas*.

La interfaz usa el idioma del teléfono si es español o inglés; con cualquier otro idioma usa
español (idioma por defecto). Textos en `lib/l10n/app_es.arb` y
`app_en.arb`.

## Notas de convenciones

- **Excepción de nombres (Dart):** los archivos van en `snake_case` y las constantes en
  `lowerCamelCase`, según la convención oficial de Dart y su linter, en lugar de `kebab-case` y
  `SCREAMING_SNAKE_CASE` de los lineamientos generales.
- **Proyecto personal:** sin Docker (es una app móvil) y con commits directos en `main`.
