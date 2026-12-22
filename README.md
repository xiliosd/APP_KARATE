# APP_KARATE

## 1. Nombre y descripción

**Karate** (`app_karate`) — *La precisión del tigre* / *The tiger's precision* (eslogan, en
Inicio bajo el nombre): aplicación Android que evalúa posturas (dachi) de karate Shotokan con
la cámara del teléfono. Las imágenes nunca salen del teléfono. Es multilenguaje (es/en) y la
primera versión es de uso personal del autor.

## 2. Enlaces de documentación

- [Diseño (spec)](docs/superpowers/specs/2026-12-21-app-karate-design.md)
- [Plan de la fase 1 (dachi)](docs/superpowers/plans/2026-12-21-fase-1-dachi.md)
- [Changelog](CHANGELOG.md)

## 3. Referencias de API

No aplica (sin API en v1).

## 4. Autores

xiliosd (autor, https://github.com/xiliosd) con asistencia de Claude (Anthropic).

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

### Validación con tu teléfono

Falta hacer esto con el teléfono físico (no se pudo en el desarrollo: no había dispositivo).
Mientras no haya grabaciones, `test/content/recorded_fixtures_test.dart` queda como una prueba
omitida ("skipped"); en cuanto copies grabaciones a `test/fixtures/recordings/` pasa a evaluarlas.

1. **Instalar:** conectar el Android con depuración USB y ejecutar `flutter install` (o
   `flutter run --release`). Aceptar el permiso de cámara.
2. **Grabar** con **Ajustes → Modo grabación** cada dachi evaluable del catálogo (zenkutsu,
   kiba, kokutsu, fudo, neko-ashi, sanchin, hachiji, heisoku y musubi): **3 grabaciones
   `correcta`** y **al menos 1 por cada error típico** de `docs/referencias/criterios-dachi.md`
   con la etiqueta `error: <idDelCriterio>` (el `id` del criterio en el JSON del programa).
   Apoyar el teléfono a 2–3 m en la vista que pide el dachi (lateral o de frente); la cuenta
   regresiva es de 5 s; sostener unos segundos y pulsar **Detener y guardar**.
3. **Traer las grabaciones:**

   ```sh
   adb pull /sdcard/Android/data/co.appkarate.app_karate/files/recordings test/fixtures/recordings
   ```

   (si la carpeta ya existe, `adb pull` crea `recordings/recordings/`: la prueba busca los
   `.json` en subcarpetas, no hace falta moverlos). Cada archivo es
   `<elemento>__<etiqueta>__<yyyyMMdd-HHmmss>.json` con `formatVersion`, `elementId`, `label`,
   `expectedView`, `recordedAt` y `frames` (33 puntos por cuadro; en piernas, índices 23–32,
   `likelihood > 0.5` en la mayoría). Si ML Kit no detecta bien a 2–3 m, anotarlo antes de seguir.
   La convención de etiquetas está en `test/fixtures/recordings/README.md`.
4. **Probar:** `flutter test test/content/recorded_fixtures_test.dart`. Una grabación `correcta`
   debe dar ≥ 80 y ninguna desviación; una `error: <id>` debe tener ese criterio como primera
   desviación.
5. **Ajustar** objetivos y tolerancias en `assets/programs/liga-bogota.json` hasta que pasen,
   **sin** bajar la exigencia por debajo de lo que sostienen las fuentes. Cada ajuste se anota en
   la tabla "Registro de ajustes" de `docs/referencias/criterios-dachi.md` (antes, después,
   grabaciones, fuente). **Regla:** un dachi que sigue dando correcciones falsas se pasa a
   `evaluation: none` (solo estudio) y se anota el motivo en ese mismo documento; nunca se deja
   una corrección inventada.
6. **Probar la voz** en español e inglés (Ajustes → Idioma) con los nombres japoneses (p. ej.
   "Zenkutsu-dachi", "Yame"). Si suenan mal, anotarlo en `docs/referencias/criterios-dachi.md`,
   sección "Voz con nombres japoneses" (la decisión de audio propio queda para después).

Después de ajustar: `flutter test --coverage`, `dart run tool/check_coverage.dart coverage/lcov.info`
y commit de las grabaciones junto con los cambios del JSON.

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

Pendiente de capturas en dispositivo.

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

**Pantallas** (navegación inferior):

- **Inicio:** tu grado y el botón **Practicar** (los elementos de ese grado que la cámara puede
  evaluar, en el orden del programa). Sin grado elegido te invita a elegirlo.
- **Programa:** los grados en orden; cada uno lista lo que pide el examen. Los elementos que la
  cámara todavía no evalúa llevan la insignia **Solo estudio** y no tienen botón de práctica.
  Desde un grado: **Practicar este grado** y **Usar como mi grado**. Cada elemento tiene su
  detalle (descripción, vista de la cámara y lo que la cámara no puede comprobar).
- **Progreso:** por elemento, mejor puntuación reciente, tendencia (flecha y texto) y error
  frecuente.
- **Ajustes:** idioma (teléfono, español, inglés; cambia la app al instante), exigencia
  (flexible, normal, estricta), segundos de sostén (2 a 10), voz, **Sonidos (gong)** y **Modo
  grabación**.

**Práctica:** colócate frente a la cámara con el cuerpo entero a la vista; la app anuncia el
elemento, cuenta, evalúa el sostén y muestra una tarjeta por repetición. Si no puede juzgar (no te
ve los pies, vista equivocada, pocos cuadros) lo dice en lugar de inventar una corrección.

**Sonidos del dojo:** el sostén termina con un **gong** grave (y una vibración), con la voz
encendida o apagada, para oírlo a 2–3 m. Con la voz apagada, cada número de la cuenta 3-2-1 suena
como un golpe de **hyoshigi** (tablillas de madera). Se apagan en Ajustes → **Sonidos (gong)**
(la vibración sigue). Ambos sonidos se sintetizan en código (`lib/data/sound/sound_synth.dart`,
PCM de 16 bits a 44,1 kHz) y se reproducen con `AudioTrack` de Android por el canal
`co.appkarate.app_karate/sound`: sin archivos de audio ni paquetes. Suenan con el volumen
multimedia del teléfono.

**Modo grabación** (Ajustes → Modo grabación): graba secuencias etiquetadas de puntos del
cuerpo (nunca imágenes) para calibrar criterios con datos reales. Etiquetas: `correcta` o
`error: <idDelCriterio>`. Los archivos quedan en el almacenamiento externo de la app
(`files/recordings`); ver *Validación con tu teléfono*.

La interfaz usa el idioma elegido en Ajustes; sin elegir, el del teléfono si es español o inglés,
y con cualquier otro idioma usa español (idioma por defecto). Textos en `lib/l10n/app_es.arb` y
`app_en.arb`.

## Notas de convenciones

- **Excepción de nombres (Dart):** los archivos van en `snake_case` y las constantes en
  `lowerCamelCase`, según la convención oficial de Dart y su linter, en lugar de `kebab-case` y
  `SCREAMING_SNAKE_CASE` de los lineamientos generales.
- **Proyecto personal:** sin Docker (es una app móvil) y con commits directos en `main`.
