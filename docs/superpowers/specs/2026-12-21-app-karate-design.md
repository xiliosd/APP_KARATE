# APP_KARATE — Diseño (v1: entrenamiento personal Shotokan JKA)

Fecha: 2026-12-21 · Estado: aprobado por Oscar (2026-12-21)

## 1. Intención y porqué

Oscar practica karate Shotokan JKA y quiere una app móvil que lo ayude a mejorar en cada nivel
de su entrenamiento, con corrección por cámara en tiempo real de sus movimientos: desde las
posiciones básicas (dachi) hasta el entrenamiento aleatorio de técnicas para niveles avanzados.

A futuro, la app debe poder monetizarse con un módulo de **administración de dojo** dirigido a
senseis: listado de alumnos, grados y, sobre todo, la posibilidad de que **cada sensei defina la
estructura de sus exámenes**: qué se estudia en cada grado, qué katas, cómo son los kihon y con
qué criterios se evalúa.

Hoy Oscar no administra un dojo. El módulo de dojo es una fase posterior, pero la v1 no puede
cerrarle el camino.

## 2. Hoja de ruta por fases

| Fase | Alcance | Este documento |
|------|---------|----------------|
| 1 | Programa JKA como datos, progresión por grado y **verificación de dachi** con cámara | Sí, en detalle |
| 2 | **Kihon**: técnicas en movimiento (tsuki, uke, geri) y combinaciones con desplazamiento, evaluadas por gesto | Solo restricciones |
| 3 | **Kata completa**: orden de movimientos, embusen (trayectoria), dachi y técnica de cada movimiento | Solo restricciones |
| 4 | Entrenamiento aleatorio: secuencias anunciadas por voz para niveles avanzados | Solo restricciones |
| 5 | Servidor, cuentas, roles (practicante/sensei), editor de programas, módulo de dojo y monetización | Solo restricciones |

Cada fase pasa por su propio diseño antes de construirse. **La meta del producto es evaluar
kihon y kata**; las dachi son el punto de partida porque toda técnica y todo movimiento de kata
se apoya en una dachi, de modo que el motor de dachi se reutiliza en las fases 2 y 3.

## 3. Objetivos, no-objetivos y anti-objetivos

**Objetivos v1**
- App **Android** (Flutter, de modo que iOS se pueda añadir después sin rehacer nada).
- **Uso personal de Oscar:** se instala directamente en su teléfono, sin publicar en tiendas.
- Contenido del programa JKA estándar (grados kyu/dan y sus requisitos) cargado como **datos**,
  no como código.
- Sesiones de práctica de dachi: la app anuncia por voz la postura, Oscar la sostiene, y al
  **terminar** ve un resumen con la foto congelada, el esqueleto dibujado encima, las
  correcciones concretas y una puntuación.
- Historial de progreso por postura y por grado, guardado en el teléfono.
- Funciona sin internet.
- **Multilenguaje desde el inicio**, pensando en la venta internacional (ver 7.8).

**No-objetivos v1**
- Cuentas de usuario, servidor o sincronización.
- Kata completa, kumite y técnicas en movimiento.
- Editor de programas para senseis.
- Pagos o suscripciones.
- iOS (no hay Mac disponible; se añade más adelante, por ejemplo con compilación en la nube).
- Publicación en Google Play (ficha, política de privacidad, revisión).

**Anti-objetivos** (resultados que serían un fracaso aunque la app "funcione")
- Correcciones falsas o inestables: si la app marca errores que no existen, Oscar deja de
  confiar en ella. Ante la duda (detección poco confiable, cuerpo fuera de cuadro, mal ángulo),
  la app **lo dice** y no inventa una corrección.
- Que el video o las imágenes salgan del teléfono.
- Que el contenido JKA quede escrito dentro del código y haya que reprogramar para cambiar un
  examen.

## 4. Restricciones

- **Plataforma:** celular Android, con Flutter (Dart). El desarrollo se hace en Windows.
- **Detección de postura en el dispositivo:** Google ML Kit Pose Detection (33 puntos del
  cuerpo), sin enviar imágenes a ningún servidor. Paquete Flutter a verificar en pub.dev con
  versión fijada antes de agregarlo (lineamiento 13–14).
- **Visión 2D con una sola cámara:** solo se mide lo que se ve desde el ángulo indicado. Cada
  postura define desde dónde debe grabarse (de lado o de frente) y la app guía la colocación del
  teléfono. El reparto de peso (por ejemplo 60/40) **no se mide**: se estima por la posición de
  la cadera respecto de los pies y se presenta como estimación.
- **Uso real:** el teléfono queda apoyado a unos 2–3 m para ver el cuerpo entero. La
  interacción durante la práctica es por voz (texto a voz) y por cuenta regresiva, no táctil.
- **Lineamientos UNIMINUTO** (proyecto personal: sin Docker y con commits directos a `main`):
  `dart format` + `flutter analyze`, pruebas con cobertura (80 % en módulos críticos y 60 % en
  el resto; el motor de evaluación cuenta como crítico), README de once secciones,
  accesibilidad WCAG 2.1 AA (`Semantics`, contraste, tamaños de texto), Conventional Commits y
  SemVer con changelog.
- **Excepción de nombres por lenguaje:** en Dart los archivos van en `snake_case` y las
  constantes en `lowerCamelCase`. Se sigue la convención de Dart y se deja documentado en el
  README.
- **Datos personales (Ley 1581):** en v1 todo queda en el teléfono del propio usuario. Al llegar
  la fase 5 (datos de alumnos, posiblemente menores) se diseña el tratamiento de datos antes de
  construir.

## 5. Enfoques considerados

| Enfoque | Qué ofrece | Qué cuesta | Decisión |
|---------|------------|------------|----------|
| **A. Local primero, servidor después** | Corrección por cámara funcionando pronto, sin costos ni datos en la nube; el formato del programa ya pensado para sincronizar | Añadir la sincronización en la fase 5 | **Elegido por Oscar** |
| B. Servidor desde el día 1 (p. ej. Supabase) | Base de cuentas y monetización lista | Mucho trabajo antes de validar la cámara; Ley 1581 aplica de inmediato | Descartado |
| Apps nativas (Kotlin + Swift) | Máximo rendimiento de cámara | Doble trabajo | Descartado |
| React Native | Viable | Menor soporte maduro de ML Kit/cámara que Flutter; fuera de lo que contemplan los lineamientos | Descartado |

## 6. Decisiones tomadas con Oscar

1. App para celular (Android en v1; iOS a futuro).
2. Orden: entrenamiento (fases 1–4) primero; administración de dojo (fase 5) después, pensada
   para monetizar.
3. Las correcciones se muestran **al terminar** cada postura, no durante.
4. Se arranca con las **medidas estándar JKA**; las tolerancias deben poder afinarse.
5. A futuro, los senseis definen la estructura de exámenes, qué se estudia, katas y kihon, así
   que el contenido es **datos versionados**.
6. Enfoque A.
7. Multilenguaje, para vender la app internacionalmente (inicio: español e inglés).
8. v1 **solo Android** y **solo para uso personal** de Oscar.
9. Programa base: el de la **Liga de Karate de Bogotá**, que Oscar aporta.
10. Validación de lo "correcto": por ahora, el criterio de Oscar; a futuro, con apoyo de un
    sensei.

## 7. Diseño

### 7.1 Modelo de contenido: el "programa"

Un **programa** es un documento de datos (JSON) versionado, con un identificador y un autor
(`liga-bogota` en v1, construido a partir del programa de exámenes de la Liga de Karate de
Bogotá que aporta Oscar; en el futuro, el de cada sensei). Su estructura es:

```
Programa (id, nombre, versión, autor, idioma)
└── Grado (p. ej. 9.º kyu … 1.er dan; orden, color de cinturón)
    └── Requisito (tipo: dachi | kihon | kata | kumite; referencia a un elemento del catálogo)
Catálogo de elementos
└── Elemento (p. ej. zenkutsu-dachi): nombre japonés, nombre en español, descripción,
    ángulo de cámara requerido, y lista de Criterios
    └── Criterio: qué se mide, valor objetivo, tolerancia, mensaje de corrección
```

- En v1 solo se **evalúan** los requisitos de tipo `dachi`. Los demás se muestran como
  contenido de estudio (lista por grado, sin cámara), de modo que la progresión por grado sea
  útil desde el principio.
- Los criterios se expresan **en proporciones del propio cuerpo** (por ejemplo, el largo de la
  postura en anchos de hombros o en longitud de pierna) y en **ángulos** (flexión de rodilla,
  alineación rodilla-pie, inclinación del tronco, altura de cadera). Así valen para cualquier
  estatura.
- El programa `liga-bogota` se empaqueta como archivo dentro de la app. En la fase 5, el mismo
  formato se descarga del servidor; un sensei crea su programa con el editor y lo asigna a sus
  alumnos.
- Los **mensajes de corrección** viven en el programa y no en el código, para que un sensei
  pueda redactarlos a su manera.

### 7.2 Dachi de la v1

Zenkutsu dachi, kokutsu dachi, kiba dachi, fudo dachi, neko ashi dachi, sanchin dachi,
hachiji dachi, heisoku dachi, musubi dachi y kosa dachi. Las medidas de referencia se toman de
fuentes JKA publicadas (entre ellas *Best Karate* de M. Nakayama) y quedan documentadas con su
fuente en el propio archivo del programa.

*Decisión del diseñador:* cada dachi se evalúa **solo con los criterios que una cámara 2D puede
medir con fiabilidad**, y la tarjeta de resultado dice qué **no** se comprobó (por ejemplo, la
rotación interna de rodillas en sanchin o el peso atrás en neko ashi). Kosa dachi, donde las
piernas se tapan entre sí, queda **solo como contenido de estudio** en v1. Ninguna dachi se
publica si en las pruebas reales da correcciones falsas; en ese caso pasa a ser solo de estudio.

*Decisión del diseñador:* si el programa de la Liga lista kihon, kata y kumite por grado pero
no dachi, en `liga-bogota` cada dachi se asigna al **primer grado cuyo kihon o kata la exige**, y
la regla queda documentada en el archivo.

### 7.3 Motor de evaluación

Es una función pura, separada de la cámara y de la interfaz:

`evaluar(puntos_del_cuerpo[], elemento) → resultado`

1. **Control de calidad:** si los puntos clave no se detectan con confianza suficiente, el
   cuerpo está fuera de cuadro o el ángulo no corresponde, devuelve "no evaluable" con el
   motivo (por ejemplo "ponte de lado a la cámara" o "no se ven tus pies").
2. **Estabilización:** mientras la postura se sostiene, se toman varios cuadros y se usa la
   mediana de cada medida, para no fallar por un cuadro ruidoso.
3. **Medición:** para cada criterio calcula el valor medido, lo compara con el objetivo y su
   tolerancia, y obtiene el estado (correcto o corregir) y una puntuación parcial.
4. **Resultado:** puntuación de 0 a 100, lista de correcciones ordenadas por importancia y el
   cuadro representativo para el resumen.

Al ser una función pura se prueba con datos grabados de puntos del cuerpo, sin necesidad de
cámara.

### 7.4 Flujo de una sesión

1. Oscar elige qué practicar: un grado (todas sus dachi), una dachi concreta o "todas".
2. **Colocación:** la app indica la orientación (de lado o de frente) y confirma, con la
   cámara, que el cuerpo entero está en cuadro. Le dice por voz "listo" cuando lo está.
3. **Repetición:** anuncia por voz la postura ("zenkutsu dachi"), cuenta regresiva, y Oscar
   la sostiene unos segundos (3 por defecto, configurable) mientras la app captura los cuadros.
   Un sonido marca el final.
4. Se encadenan las repeticiones sin tocar el teléfono.
5. **Resumen al terminar:** una tarjeta por repetición con la foto congelada, el esqueleto
   encima, los segmentos con error resaltados, las correcciones en texto y la puntuación.
   Desde ahí puede elegir "repetir esta" o "siguiente".

```
┌──────────────────────────┐
│  Zenkutsu dachi   72/100 │
│   [foto + esqueleto]     │
│   ⚠ Rodilla delantera    │
│     pasa el pie          │
│   ⚠ Talón trasero        │
│     levantado            │
│   ✓ Largo de postura     │
│  [Repetir]  [Siguiente]  │
└──────────────────────────┘
```

### 7.5 Progreso

- Se guarda cada repetición evaluada (fecha, elemento, puntuación, correcciones y miniatura) en
  una base de datos local del teléfono.
- Pantalla por grado: requisitos con su mejor puntuación reciente y tendencia.
- Pantalla por elemento: historial y las correcciones más frecuentes ("tu error recurrente en
  kiba dachi: cadera alta").
- Grado actual del usuario configurable (sin cuenta, en v1).

### 7.6 Pantallas v1

Inicio (grado actual, resumen de progreso, botón Practicar) · Programa (grados y requisitos,
con la descripción de cada elemento) · Práctica (colocación → repeticiones → resumen) ·
Progreso · Ajustes (grado, duración de sostén, voz, idioma, exigencia).

*Decisión del diseñador:* "exigencia" es un **único nivel global** (flexible / normal /
estricto) que escala todas las tolerancias. Editar criterio por criterio es, en la práctica, el
editor del sensei, y se deja para la fase 5.

### 7.7 Estructura del código

Por capas, según los lineamientos 02 y 12:
- `presentation/`: pantallas y componentes de UI reutilizables.
- `application/`: casos de uso (iniciar sesión de práctica, registrar resultado).
- `domain/`: modelos (Programa, Grado, Elemento, Criterio, Resultado) y motor de evaluación,
  sin dependencias de Flutter.
- `data/`: repositorios (patrón Repository) del programa (archivo empaquetado; servidor en la
  fase 5) y del progreso (base local); adaptador de detección de postura que envuelve ML Kit.

El adaptador de detección de postura y el repositorio del programa son interfaces, para poder
cambiar el proveedor (ML Kit, MediaPipe) o la fuente (archivo o servidor) sin tocar el dominio.

### 7.8 Multilenguaje

- **Interfaz:** todos los textos de la app salen de archivos de traducción (sistema estándar de
  Flutter: `flutter_localizations` + archivos ARB); ningún texto visible queda escrito en el
  código. Idiomas iniciales: **español e inglés** (propuesta; se añaden más sin tocar código).
  El idioma se toma del teléfono y se puede cambiar en Ajustes.
- **Contenido del programa:** nombres, descripciones y mensajes de corrección de cada elemento
  se guardan en el programa **por idioma** (`{ "es": "...", "en": "..." }`). Si falta una
  traducción se usa el idioma por defecto del programa. Esto permite que un sensei de otro país
  escriba su programa en su idioma (fase 5).
- **Terminología japonesa:** los nombres de las técnicas (zenkutsu dachi, gedan barai...) se
  mantienen en japonés romanizado en todos los idiomas, como es costumbre en el karate, con la
  traducción como texto secundario.
- **Voz:** el texto a voz usa el idioma elegido para las instrucciones. Para los nombres
  japoneses se valida en la fase 1 cómo suenan con la voz de cada idioma; si suenan mal, se
  graba audio propio de cada término (decisión del constructor tras probar).
- Formatos de fecha y número según el idioma; textos que se adaptan a palabras más largas
  (alemán, por ejemplo) sin romper el diseño.

## 8. Lo que el diseño deja preparado para las fases 2–5

Como kihon y kata son la meta, la v1 toma desde ya estas decisiones para no tener que rehacer:

- **Todo se registra como secuencia en el tiempo.** El modo grabación y el motor trabajan con
  secuencias de cuadros (puntos del cuerpo + marca de tiempo), aunque una dachi sostenida solo
  use un tramo estable. Es el mismo formato que necesitan un kihon o una kata.
- **Dos formas de definir "correcto" en el programa:** (a) **criterios** medibles (ángulos y
  proporciones), que es lo que usan las dachi, y (b) **ejecución de referencia**: una grabación
  de puntos del cuerpo de alguien que lo hace bien (Oscar o, a futuro, un sensei) contra la cual
  se compara la del usuario, alineando ambas en el tiempo. La v1 implementa (a) y deja el modelo
  de datos listo para (b).
- **Un elemento puede componerse de otros:** un kihon es una dachi + una técnica + un
  desplazamiento; una kata es una lista ordenada de movimientos, cada uno con su dachi, su
  técnica, su dirección en el embusen y su kiai. El modelo del programa admite esa composición
  desde la v1, aunque solo se evalúen dachi.

Lo que cada fase añade:

- **Fase 2 (kihon):** detectar el inicio y el fin de cada gesto en la secuencia; evaluar la
  dachi en el punto final (motor de la v1), la técnica (por ejemplo, la extensión y altura del
  brazo en el tsuki, la cadera en el gyaku zuki) y el desplazamiento.
- **Fase 3 (kata):** segmentar la kata en sus movimientos, comprobar el **orden** y la
  **dirección** de cada uno (embusen) y evaluar la dachi y la técnica de cada movimiento contra
  la ejecución de referencia. Restricción práctica: en una kata el practicante se desplaza y
  gira, así que hará falta una ubicación del teléfono más lejana o abierta, y aceptar que en
  ciertos giros algunas partes no se vean (se marcan como "no evaluable", nunca como error).
  El ritmo y la potencia (kime) solo se estiman.
  **Creación de referencias:** la herramienta acepta la cámara en vivo o **cualquier archivo de
  video del teléfono** y guarda solo los puntos del cuerpo. Antes de aceptarlo comprueba que el
  video sirva (cámara fija, cuerpo entero visible, una sola toma) y avisa si no. Los ángulos y
  proporciones no dependen de la estatura del karateka de la referencia. **Origen del video:**
  para uso personal, cualquier fuente que Oscar elija; en la versión comercial, solo material
  con permiso (grabaciones de senseis o karatekas que lo autoricen, o con licencia de la
  federación o la Liga). No se incluyen referencias extraídas de videos de YouTube de terceros
  sin autorización (condiciones de YouTube y derechos sobre la ejecución).
- **Fase 4 (aleatorio):** un generador toma los elementos del grado y arma secuencias anunciadas
  por voz; reutiliza el flujo de sesión de la sección 7.4 y la evaluación de kihon.
- **Fase 5 (dojo):** el formato de programa con autor e id permite programas por sensei; los
  repositorios con interfaz permiten pasar a una fuente remota; habrá roles practicante y
  sensei. Requiere diseño propio de cuentas, tratamiento de datos (Ley 1581, menores) y modelo
  de cobro.

## 9. Pruebas

- **Motor de evaluación** (crítico, 80 %): pruebas unitarias con conjuntos de puntos del cuerpo
  grabados o sintéticos para posturas correctas e incorrectas de cada dachi, incluidos casos
  límite: cuerpo parcialmente fuera de cuadro, baja confianza, ángulo equivocado y personas de
  distintas proporciones.
- **Programa:** validación del archivo JSON (esquema, referencias entre grado, requisito y
  elemento).
- **Repositorios y casos de uso:** pruebas unitarias y de integración.
- **Pantallas:** pruebas de widgets, incluida la accesibilidad (`Semantics`, contraste).
- **Datos reales etiquetados:** al principio de la fase 1 se construye un **modo grabación**
  que guarda **solo los puntos del cuerpo** (nunca imágenes) con una etiqueta ("correcta" o
  "error: cadera alta"...). Oscar graba cada dachi bien hecha y con errores intencionales desde
  el ángulo indicado. Esas grabaciones son los datos de prueba del motor y la base para ajustar
  las tolerancias. Las etiquetas las valida Oscar; cuando haya un sensei, él las revisa.
- **Validación real:** Oscar prueba cada dachi en su teléfono Android.

## 10. Lo que queda a criterio del constructor

- Paquetes concretos (ML Kit, base local, texto a voz, gestión de estado), verificados en pub.dev
  con versión fijada.
- Fórmula exacta de la puntuación y pesos por criterio.
- Valores numéricos iniciales de cada criterio, con su fuente documentada.
- Diseño visual detallado dentro de WCAG 2.1 AA.
- Número de cuadros y umbrales de confianza de la estabilización.
