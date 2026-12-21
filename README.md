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
- Lints: `flutter_lints`; formato: `dart format`.

## 11. Usage / examples

```sh
flutter pub get
flutter gen-l10n
flutter run
```

La interfaz usa el idioma del teléfono si es español o inglés; con cualquier otro idioma usa
español (idioma por defecto). Textos en `lib/l10n/app_es.arb` y
`app_en.arb`.

## Notas de convenciones

- **Excepción de nombres (Dart):** los archivos van en `snake_case` y las constantes en
  `lowerCamelCase`, según la convención oficial de Dart y su linter, en lugar de `kebab-case` y
  `SCREAMING_SNAKE_CASE` de los lineamientos generales.
- **Proyecto personal:** sin Docker (es una app móvil) y con commits directos en `main`.
