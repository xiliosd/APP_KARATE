# Criterios medibles de las posiciones (dachi)

Qué comprueba la app en cada dachi del catálogo (`assets/programs/liga-bogota.json`), con qué
valores y de dónde salen. Es la base de la tarea 6 del plan de la fase 1; los valores marcados
**estimado** se calibran con grabaciones reales en la tarea 11.

## Fuentes

Se usan los resúmenes con página de `fuentes-guias-dachi.md` y `fuentes-libros-grandes.md`
(los libros están en `docs/`, no se versionan):

| Clave | Documento |
|---|---|
| **GKata** | Guía de Karate-Do, módulo Kata (Coldeportes / Federación Colombiana de Karate-Do, 2008) |
| **Karate** | *Karate Shotokán – Técnica* (autor no indicado; fotos y diagramas de huellas) |
| **Camino** | *El camino invisible. Apuntes sobre Karate Do* (M. Arosemena R.) |
| **Brief** | Puntos de partida orientativos del plan (tarea 6), habituales en la enseñanza JKA / *Best Karate* (M. Nakayama). *Best Karate* no está entre los documentos aportados, así que esos valores no se pudieron cotejar con el libro y cuentan como **estimados**. |

Ninguno de los documentos aportados da **ángulos de rodilla** ni **longitudes en números** salvo
una: kokutsu, "casi dos veces el ancho de los hombros" (GKata p. 18). También dan repartos de
peso en % (GKata p. 15, 18, 21), que en 2D no se pueden medir. Todo ángulo y toda tolerancia es,
por tanto, **estimado, por validar con grabaciones**; la fuente citada respalda el criterio
cualitativo (p. ej. "pierna trasera extendida"), no el número.

## Convenciones de medida

- **Ángulo de articulación** (`jointAngle`): 0–180°, 180° es la pierna recta.
- **Inclinación** (`segmentTilt`): grados respecto a la vertical; positivo hacia donde mira el
  practicante. El tronco es `mid.hip → mid.shoulder`.
- **Desplazamiento normalizado** (`normalizedOffset`): diferencia de coordenadas dividida por una
  distancia de referencia del propio cuerpo, para que no importe la estatura ni la distancia a la
  cámara.
- **Vista lateral (perfil):** el ancho de hombros no se ve. Las longitudes se normalizan por el
  **largo del tronco** (`mid.shoulder → mid.hip`). Cuando una fuente da la medida en anchos de
  hombros se convierte con **ancho de hombros ≈ 0,78 × largo del tronco** (proporción adulta
  usada también por el constructor de poses sintéticas de las pruebas):
  2 anchos de hombros ≈ 1,56 troncos; 1,9 ≈ 1,48; 1,8 ≈ 1,40; 0,8 ≈ 0,62.
- **Vista frontal:** no se usan los lados `front`/`back` (no existen de frente). El practicante
  **mira a la cámara**: el motor fija esa orientación en la vista frontal (su lado izquierdo
  queda a la derecha de la imagen), en lugar de adivinarla por la nariz, que de frente está
  centrada. Por eso los signos son siempre los mismos y la **separación de los pies** se mide
  directamente: `(tobillo izquierdo − tobillo derecho) / ancho de hombros`, en anchos de hombros,
  sin depender del largo de las piernas. **No se admite estar de espaldas a la cámara**: la
  separación saldría negativa y la app pediría separar los pies.
- **Sin criterios derivados.** De perfil, con los dos tobillos en el suelo, la posición de la
  cadera queda totalmente determinada por los dos ángulos de rodilla y el largo. Un criterio sobre
  la cadera no aporta información y, como depende del largo de las piernas, daba correcciones
  falsas a poses correctas (p. ej. kokutsu más baja de lo previsto). Por eso el reparto del peso
  (kokutsu, fudo, neko) solo figura en "no se comprueba".
- **Proporciones distintas (Review Focus 3):** cada pose correcta se prueba con bodyScale 0,7 y
  1,3, legToTorsoRatio 0,85 y 1,15, hacia ambos lados, con cualquiera de las dos piernas delante
  y en las tres exigencias (flexible, normal y estricta). Además, cada entrada de la pose (ángulos
  de rodilla, largo o ancho, inclinación del tronco) se desplaza ±0,8 × la tolerancia de su
  criterio y la pose debe seguir sin correcciones. Todos los criterios actuales se miden
  directamente de esas entradas, así que no dependen de las proporciones.

Peso: cuánto cuenta el criterio en la puntuación. La tolerancia se aplica a `Strictness.normal`
(×1,5 en flexible, ×0,7 en estricta).

## Kihon del examen (prioridad): zenkutsu, kiba, kokutsu

### Zenkutsu-dachi (posición adelantada): vista lateral

Pose correcta de referencia: rodilla delantera 95°, trasera 175°, largo 2 anchos de hombros.

| Criterio (id) | Métrica | Objetivo | Tol. | Peso | Fuente / estado |
|---|---|---|---|---|---|
| `front-knee` | ángulo cadera–rodilla–tobillo delanteros | 95° | 10° | 3 | Rodilla flexionada sin pasar la punta del pie (GKata p. 16); número del Brief (90–100°): **estimado** |
| `back-knee` | ángulo de la pierna de atrás | 175° | 8° | 3 | Pierna trasera extendida (GKata p. 16; Karate p. 15); número **estimado** |
| `length` | tobillo delantero − trasero, horizontal / tronco | 1,56 | 0,25 | 2 | "≈ 2 anchos de hombros" del Brief, convertido; ninguna fuente local da el largo: **estimado** |
| `trunk` | inclinación del tronco | 0° | 10° | 2 | Tronco sin inclinarse (GKata p. 22; foto Karate p. 4, 15); tolerancia **estimada** |

No se comprueba: reparto de peso 70/30 (GKata p. 15); separación lateral al ancho de la cadera (no
se ve de perfil); pie trasero a ~60° y talón apoyado (GKata p. 16; Karate p. 15); que la rodilla
no pase la punta del pie, de forma directa; giro de la cadera (shomen / hanmi).

Por qué no se mide "la rodilla no pasa la punta del pie": con la misma rodilla a 95° y el mismo
largo, la rodilla queda 0,12 troncos detrás de la punta con piernas cortas y 0,22 por delante con
piernas largas (constructor sintético). Medirla daría correcciones falsas a personas de piernas
largas; queda cubierta indirectamente por `front-knee` y se revisará con grabaciones.

Error típico probado: rodilla trasera a 140° → primero `back-knee`, "Estira por completo la
pierna de atrás".

### Kiba-dachi (posición del jinete): vista frontal

Pose correcta de referencia: pies a 2 anchos de hombros, rodillas a 130° (vistas de frente).

| Criterio (id) | Métrica | Objetivo | Tol. | Peso | Fuente / estado |
|---|---|---|---|---|---|
| `knee-bend` | ángulo de cada rodilla (`each`, cuenta el peor lado) | 130° | 15° | 3 | Rodillas flexionadas y empujadas afuera (GKata p. 21; Karate p. 3, "muslos muy flexionados"); número **estimado** |
| `feet-width` | (tobillo izq. − tobillo der.) / ancho de hombros | 2,0 | 0,3 | 2 | Separación amplia, ~2 anchos de hombros a ojo (Karate p. 3; Brief); **estimado** |
| `centered` | cadera − punto medio de los tobillos, horizontal / ancho de hombros | 0 | 0,15 | 1 | Peso 50/50 (GKata p. 21; Karate p. 3): la cadera centrada es lo único visible; tolerancia **estimada** |
| `trunk` | inclinación lateral del tronco | 0° | 10° | 2 | Tronco recto (GKata p. 21; foto Karate p. 3) |

No se comprueba: pies paralelos con puntas al frente; hacia dónde empujan las rodillas (solo
cuánto se flexionan); cadera conectada y abdomen contraído; altura de la cadera respecto a la
pierna. La flexión que se ve de frente es la proyección: si las rodillas van hacia adelante en
lugar de hacia afuera, el ángulo aparente se abre y la app pide flexionar y abrir más, que es la
corrección correcta.

Error típico probado: rodillas a 165° → primero `knee-bend` (alto), "Flexiona más las rodillas,
empujándolas hacia afuera, y baja la cadera".

### Kokutsu-dachi (posición atrasada): vista lateral

Pose correcta de referencia: rodilla de atrás 110°, delantera 155°, largo 1,8 anchos de hombros.

| Criterio (id) | Métrica | Objetivo | Tol. | Peso | Fuente / estado |
|---|---|---|---|---|---|
| `back-knee` | ángulo de la pierna de atrás | 110° | 12° | 3 | Rodilla trasera muy flexionada (foto Karate p. 4); número **estimado** |
| `front-knee` | ángulo de la pierna delantera | 155° | 12° | 2 | "Ligeramente flexionada" (GKata p. 18); número **estimado** |
| `length` | tobillo delantero − trasero, horizontal / tronco | 1,40 | 0,25 | 2 | "Casi dos veces el ancho de los hombros" (GKata p. 18) → 1,8 anchos × 0,78: **de fuente**, convertido |
| `trunk` | inclinación del tronco | 0° | 10° | 2 | Tronco erguido (foto Karate p. 4) |

No se comprueba: el peso sobre la pierna de atrás (30/70, GKata p. 18; punto de gravedad cerca del
pie de atrás, Karate p. 4): solo se deduce de las rodillas; talones en la misma línea; pie de
atrás perpendicular y rodilla de atrás abierta al costado (GKata p. 18); cadera a 45° (GKata
p. 32); pie delantero apoyado en talón y punta. Aviso: la rodilla de atrás se abre hacia el
costado, así que de perfil su ángulo se ve algo acortado; el objetivo de 110° es el valor
**aparente** y es el primero a calibrar con grabaciones.

Error típico probado: rodilla de atrás a 140° → primero `back-knee` (alto), "Flexiona más la
rodilla de atrás y baja la cadera sobre ella".

## Resto del catálogo

### Fudo-dachi (posición inamovible, también sochin): vista lateral

Pose correcta de referencia: rodilla delantera 115°, trasera 120°, largo 1,9 anchos de hombros.
Ninguna fuente da números: es "intermedia entre zenkutsu y kiba" (Brief), un "jinete en diagonal"
con el peso en el centro (Camino p. 11; Karate p. 4).

| Criterio (id) | Métrica | Objetivo | Tol. | Peso | Fuente / estado |
|---|---|---|---|---|---|
| `front-knee` | ángulo de la pierna delantera | 115° | 12° | 2 | Rodillas flexionadas (foto Karate p. 4); **estimado** |
| `back-knee` | ángulo de la pierna de atrás | 120° | 12° | 3 | Ídem; **estimado** |
| `length` | largo / tronco | 1,48 | 0,25 | 2 | **Estimado** (algo más corta que zenkutsu) |
| `trunk` | inclinación del tronco | 0° | 10° | 1 | Tronco erguido (foto Karate p. 4) |

No se comprueba: el reparto del peso (50/50, Karate p. 4); la colocación en diagonal (si la cadera
gira mucho, la cámara ya no ve un perfil y la app dice "no evaluable: vista equivocada"); hacia
dónde empujan las rodillas; el giro del pie delantero.

Error típico probado: pierna de atrás recta (175°, como en zenkutsu) → primero `back-knee`.

### Neko-ashi-dachi (posición del gato): vista lateral

Pose correcta de referencia: rodilla de atrás 105°, delantera 120°, largo 0,8 anchos de hombros.

| Criterio (id) | Métrica | Objetivo | Tol. | Peso | Fuente / estado |
|---|---|---|---|---|---|
| `back-knee` | ángulo de la pierna de atrás | 105° | 12° | 3 | Rodilla trasera muy flexionada (foto Karate p. 3); **estimado** |
| `length` | largo / tronco | 0,62 | 0,20 | 2 | Posición corta (Camino p. 6; Karate p. 3); 0,8 anchos **estimado** |
| `trunk` | inclinación del tronco | 0° | 10° | 1 | **Estimado** |

No se comprueba: el peso casi todo atrás (Karate p. 3), que solo se deduce de la rodilla de atrás
y del largo corto; que el pie delantero apoye solo la parte de adelante; la rodilla delantera; el
ángulo del pie de atrás.

Error típico probado: rodilla de atrás a 140° → primero `back-knee`.

### Sanchin-dachi (reloj de arena): vista frontal

Pose correcta de referencia: pies a 0,825 anchos de hombros, rodillas a 160°. También se prueban
como correctas 0,65 (ancho de la cadera, fuentes) y 1,0 (ancho de hombros, Brief).

| Criterio (id) | Métrica | Objetivo | Tol. | Peso | Fuente / estado |
|---|---|---|---|---|---|
| `knee-bend` | ángulo de cada rodilla | 160° | 10° | 3 | Rodillas algo flexionadas; **estimado** |
| `feet-width` | (tobillo izq. − tobillo der.) / ancho de hombros | 0,825 | 0,26 | 2 | Ancho de la cadera, más o menos (Karate p. 2; cadera ≈ 0,65 anchos de hombros); el Brief dice ancho de hombros: se aceptan los dos, también en estricta (0,26 × 0,7 ≥ 0,175) |
| `trunk` | inclinación lateral del tronco | 0° | 10° | 1 | **Estimado** |

No se comprueba: la rotación interna de rodillas y puntas (de frente solo se ve el ángulo, no la
rotación); cuánto se adelanta un pie (la profundidad no se ve de frente); tensión y respiración.

Error típico probado: rodillas bloqueadas a 180° → primero `knee-bend` (alto).

### Hachiji-dachi (posición natural abierta): vista frontal

Pose correcta de referencia: pies a 0,825 anchos de hombros, piernas rectas; también 0,65 y 1,0.

| Criterio (id) | Métrica | Objetivo | Tol. | Peso | Fuente / estado |
|---|---|---|---|---|---|
| `straight-knees` | ángulo de cada rodilla | 175° | 8° | 3 | Piernas extendidas (fotos Karate p. 1–2); **estimado** |
| `feet-width` | (tobillo izq. − tobillo der.) / ancho de hombros | 0,825 | 0,26 | 2 | Entre el ancho de la cadera (Camino p. 6; GKata p. 15 para heiko) y el de los hombros (foto Karate p. 1–2) |
| `trunk` | inclinación lateral del tronco | 0° | 10° | 1 | Tronco recto (GKata p. 15, posición inicial) |

No se comprueba: el ángulo de las puntas hacia afuera; relajación y atención (yoi).

Error típico probado: rodillas a 150° → primero `straight-knees` (bajo).

### Heisoku-dachi (pies juntos) y Musubi-dachi (talones juntos): vista frontal

Pose correcta de referencia: tobillos a 0,25 anchos de hombros (los tobillos no llegan a tocarse
aunque los pies estén juntos), piernas rectas. Los dos usan los mismos criterios: de frente solo
se diferencian por el ángulo de los pies, que no se mide.

| Criterio (id) | Métrica | Objetivo | Tol. | Peso | Fuente / estado |
|---|---|---|---|---|---|
| `straight-knees` | ángulo de cada rodilla | 175° | 8° | 3 | Piernas extendidas (Karate p. 1); **estimado** |
| `feet-width` | (tobillo izq. − tobillo der.) / ancho de hombros | 0,25 | 0,15 | 3 | Pies juntos (Camino p. 11; Karate p. 1); **estimado**. Por debajo (piernas cruzadas) pide "sin cruzarlos" |
| `trunk` | inclinación lateral del tronco | 0° | 10° | 1 | **Estimado** |

No se comprueba: que los pies estén paralelos (heisoku) o abiertos en "V" (musubi); el reparto
del peso.

Error típico probado: pies a un ancho de hombros → primero `feet-width` (alto).

### Kosa-dachi (posición cruzada): solo estudio

`evaluation: none`. Las piernas cruzadas se tapan entre sí ante la cámara y ninguna fuente da
medidas (Camino p. 6, 11; Karate p. 2). Se muestra su descripción, sin evaluación.

## Pendiente (tarea 11)

- Calibrar todos los valores **estimados** con grabaciones reales de Oscar (correctas y con
  errores) y anotar aquí el valor nuevo y la grabación que lo justifica.
- Revisar si "la rodilla no pasa la punta del pie" (zenkutsu) se puede medir sin dar
  correcciones falsas a personas de piernas largas.
- Confirmar que el ángulo aparente de la rodilla de atrás en kokutsu, de perfil, ronda los 110°.
- Confirmar con grabaciones que el ancho de hombros que da ML Kit de frente es estable (es la
  referencia de todas las medidas frontales).

## Registro de ajustes con grabaciones reales

Aquí se anota **cada** cambio de objetivo o tolerancia hecho con grabaciones del teléfono
(procedimiento en el README, "Validación con tu teléfono"). Sin grabaciones reales todavía: los
valores siguen siendo los estimados de arriba.

| Fecha | Dachi / criterio | Antes | Después | Grabaciones que lo justifican | Fuente que lo sostiene |
|---|---|---|---|---|---|
| — | — | — | — | — | — |

### Dachi pasados a solo estudio por dar correcciones falsas

| Fecha | Dachi | Motivo (qué corrección falsa daba y con qué grabaciones) |
|---|---|---|
| — | — | — |

### Voz con nombres japoneses (pendiente de probar en el teléfono)

Anotar aquí qué nombres suenan mal en español e inglés (decisión de audio propio para después).
