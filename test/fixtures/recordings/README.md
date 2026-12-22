# Grabaciones reales de calibración

Aquí van las grabaciones hechas con el **modo grabación** de la app (Ajustes → Modo grabación)
y copiadas del teléfono con `adb pull`. Solo contienen puntos del cuerpo, nunca imágenes.

`test/content/recorded_fixtures_test.dart` evalúa cada archivo `*.json` de esta carpeta y de sus subcarpetas (por si `adb pull` crea `recordings/recordings/`) con el
programa de `assets/programs/liga-bogota.json` y exigencia normal.

## Nombre del archivo

`<elemento>__<etiqueta>__<yyyyMMdd-HHmmss>.json`, como lo escribe la app.

## Etiqueta (campo `label` del JSON)

| Etiqueta | Qué exige la prueba |
|---|---|
| `correcta` | Puntuación ≥ 80 y ningún criterio con desviación. |
| `error: <idDelCriterio>` | El **primer** criterio con desviación del resultado es `<idDelCriterio>`. |

`<idDelCriterio>` es el `id` de un criterio del elemento en el programa (p. ej.
`error: front-knee`). Una etiqueta con otro formato hace fallar la prueba (así no se ignora una
grabación mal etiquetada). Recomendado: 3 grabaciones `correcta` por dachi evaluable y al menos
una por cada error típico de `docs/referencias/criterios-dachi.md`.

Si hay que ajustar objetivos o tolerancias para que pasen, se anota cada cambio en
`docs/referencias/criterios-dachi.md` y no se baja la exigencia por debajo de lo que sostienen
las fuentes. Un dachi que sigue dando correcciones falsas pasa a `evaluation: none` con el
motivo anotado.
