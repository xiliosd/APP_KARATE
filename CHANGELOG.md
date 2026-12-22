# Changelog

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y
[SemVer](https://semver.org/lang/es/).

## [0.2.0] - sin publicar

### Added
- Sonidos del dojo en la práctica: **gong** grave al terminar el sostén (con o sin voz, junto a
  la vibración) y **hyoshigi** (tablillas de madera) en cada número de la cuenta cuando la voz
  está apagada. Sintetizados en código (sin archivos de audio ni paquetes nuevos) y reproducidos
  con `AudioTrack` por un canal nativo.
- Ajuste **Sonidos (gong)**, activado por defecto y guardado con los demás ajustes.
- Eslogan *La precisión del tigre* / *The tiger's precision* (`appTagline`) en Inicio, bajo el
  nombre de la app como encabezado.

### Changed
- El fin del sostén ya no usa el clic del sistema (casi inaudible a 2–3 m); queda la vibración
  más el gong.

## [0.1.0] - sin publicar

Fase 1 (posiciones o dachi), solo Android y de uso personal del autor.

### Added
- Proyecto Flutter base (solo Android, `minSdk` 24).
- Localización en español e inglés (gen-l10n) y navegación inferior con cuatro destinos.
- Gate de cobertura (`tool/check_coverage.dart`) y hook de pre-commit.
- Cámara trasera con detección de pose de ML Kit (un cuadro a la vez) y esqueleto en vivo.
- Modo grabación (Ajustes → Modo grabación): guarda solo puntos del cuerpo como JSON etiquetado,
  con cuenta regresiva de 5 s; nunca imágenes.
- Dominio y evaluación: puntos del cuerpo, métricas (ángulo de articulación, inclinación,
  desplazamiento normalizado), evaluador de posturas con tres niveles de exigencia; devuelve
  "no evaluable" con el motivo (vista equivocada, cuerpo no visible, pocos cuadros) en vez de
  inventar correcciones.
- Programa de la Liga de Karate de Bogotá (10 exámenes) y catálogo de elementos en es/en, con
  criterios medibles para 9 dachi; el resto de elementos son solo de estudio.
- Repositorios: programa (asset validado al arrancar), progreso (SQLite, con tendencia y error
  frecuente), ajustes (SharedPreferences) y voz (flutter_tts).
- Práctica manos libres: anuncio por voz, cuenta regresiva, sostén, evaluación y tarjeta de
  resultado por repetición; libera la cámara al salir o pasar a segundo plano.
- Pantallas de Inicio, Programa (con detalle de grado y de elemento), Progreso y Ajustes
  (idioma en vivo, exigencia, segundos de sostén, voz, modo grabación).
- Accesibilidad: etiquetas para lector de pantalla, contraste y áreas táctiles verificados en
  pruebas, y sin desbordes con texto al 200 %.
- Prueba de grabaciones reales (`test/content/recorded_fixtures_test.dart`), omitida mientras
  `test/fixtures/recordings/` no tenga grabaciones.

### Pendiente (conocido)
- **Validación en el teléfono:** grabar los dachi evaluables, ajustar con datos reales y probar
  la voz en español e inglés (pasos en el README, "Validación con tu teléfono"). Capturas de
  pantalla pendientes por la misma razón.
- **Validación por un sensei:** las 6 asignaciones de dachi a examen que se asumieron al
  transcribir el programa.
- **Valores estimados:** ángulos y tolerancias de los criterios de dachi, que ninguna fuente
  aportada da en números, hasta calibrarlos con grabaciones.
