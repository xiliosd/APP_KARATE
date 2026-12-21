# Changelog

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y
[SemVer](https://semver.org/lang/es/).

## [0.1.0] - sin publicar

### Added
- Proyecto Flutter base (solo Android, `minSdk` 24).
- Localización en español e inglés (gen-l10n) y navegación inferior con cuatro destinos.
- Gate de cobertura (`tool/check_coverage.dart`) y hook de pre-commit.
- Cámara trasera con detección de pose de ML Kit (un cuadro a la vez) y esqueleto en vivo.
- Modo grabación (Ajustes → Modo grabación): guarda solo puntos del cuerpo como JSON etiquetado,
  con cuenta regresiva de 5 s; nunca imágenes.
