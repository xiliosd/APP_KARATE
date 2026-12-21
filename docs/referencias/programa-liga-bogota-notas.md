# Programa de la Liga de Karate de Bogotá: transcripción y asignaciones

Fuente: Liga Distrital de Karate Do de Bogotá — Guía de exámenes para cambio de grado, estilo
Shotokan (2012–2014), `docs/Guia de examenes LKB.pdf` (10 páginas escaneadas). Solo se cita la
organización. Los textos de «significado del color» no se copiaron. Las descripciones del JSON
(`assets/programs/liga-bogota.json`) son redacción propia, en español y en inglés.

Convenciones del documento: **ZE** = zenkutsu dachi, **KI** = kiba dachi, **KO** = kokutsu dachi;
**J/C/G** = jodan/chudan/gedan; **X** = paso cruzado; «Sale Gedan Barai» = la serie arranca con
gedan barai. El documento escribe «Uchiu uke», «Enpiuchi», «Kecomi» y «Rengeri»; en el JSON los
ids usan `uchi-uke`, `empi-uchi`, `yoko-geri-kekomi` y `rengeri`, y la grafía original se dice en
la descripción. Cada examen cierra con la nota: los ejercicios son los propios de cada grado según
la guía nacional e internacional y el evaluador puede pedir técnicas similares acordes al grado,
nivel y edad.

## Diferencias con el resumen del encargo

- La página 1 es la carátula (sin examen). Los exámenes están en las páginas 2 a 10 (9 páginas):
  la página 2 trae **dos** exámenes (blanco 9.º kyu y blanco franja amarilla/amarillo). No es «un
  examen por página».
- Resto de datos (kata, kihon con ZE/KI/KO, kumite, ZE y KI en el primer examen y KO en el
  segundo): coinciden con el resumen.

## Exámenes (id → kata, kihon, kumite)

Las líneas de kihon son `kihon-examen-NN-L` (L = orden en el documento). Número de líneas:
5, 7, 8, 8, 8, 9, 12, 12, 12 y 15 (96 en total).

| Id | Grado (cinturón de llegada) | Kata | Kihon | Kumite |
|---|---|---|---|---|
| examen-01 | Cinturón blanco, 9.º kyu (blanco) | Taikyoku shodan, nidan y sandan (mínimo dos) | 5 líneas: ZE (4) y KI (1) | No aplica |
| examen-02 | Blanco franja amarilla 9.º y amarillo 8.º kyu | Una Taikyoku a elección del evaluador; Heian shodan obligatoria | 7 líneas; la 4 en KO | Gohon, contando y sin contar |
| examen-03 | Amarillo franja naranja 8.º y naranja 7.º kyu | Heian shodan y nidan obligatorias; puede pedirse una Taikyoku | 8 líneas | Gohon, contando o sin contar |
| examen-04 | Naranja franja azul 7.º y azul 6.º kyu | Heian nidan y sandan; puede pedirse una anterior | 8 líneas | Gohon sin contar, sanbon contando y sin contar |
| examen-05 | Azul franja verde 6.º y verde 5.º kyu | Heian sandan y yondan | 8 líneas | Sanbon contando y sin contar, kihon ippon contando |
| examen-06 | Verde franja violeta 5.º y violeta 4.º kyu | Heian yondan y godan | 9 líneas | Kihon ippon |
| examen-07 | Violeta avanzado franja marrón 4.º y marrón iniciación 3.er kyu | Heian godan y Tekki shodan | 12 líneas (incluye shi hon zuki) | Kihon ippon |
| examen-08 | Marrón intermedio 2.º kyu (una barra negra) | Una a elegir: Bassai Dai, Jion, Empi, Kanku Dai, Jutte, Hangetsu, Gankaku | 12 líneas | Kihon ippon |
| examen-09 | Marrón avanzado 1.er kyu (dos barras negras) | Igual que el 08 | 12 líneas | Kihon ippon |
| examen-10 | Negro 1.er dan | Una a elegir de las siete + su bunkai; el evaluador pide otra superior y una de Heian o Tekki | 15 líneas (la 15 es la prueba de control: gyaku zuki al blanco) | Jiyu ippon |

Lecturas dudosas del escaneo, ya resueltas con una segunda revisión: examen 7, línea 10, el
escaneo sí dice «al lado Yoko Geri Keage» (los exámenes 8 y 10 dicen «Kecomi»); examen 6,
kumite: tsuki jodan, tsuki chudan, mae geri keage chudan y yoko geri kekomi chudan.

## Elementos del catálogo

16 katas (3 Taikyoku, 5 Heian, Tekki shodan y 7 superiores), 96 líneas de kihon, 23 técnicas,
4 kumite (gohon, sanbon, kihon ippon, jiyu ippon) y los 10 dachi de la tarea 6. Todo lo que no es
dachi evaluable es `evaluation: none`. Las katas superiores no tienen movimientos descritos en las
guías locales (`fuentes-guias-kata.md`), por eso solo llevan descripción general.

## Asignación de dachi a exámenes (regla y excepciones)

Regla: cada dachi evaluable se agrega como requisito al **primer examen** que la usa, primero por
el kihon y después por la kata, según `fuentes-guias-kata.md`. La nota del requisito dice la
regla.

| Dachi | Examen | Motivo |
|---|---|---|
| zenkutsu-dachi | examen-01 | Línea 1 de kihon (y Taikyoku shodan) |
| kiba-dachi | examen-01 | Línea 5 de kihon (KI) |
| kokutsu-dachi | examen-02 | Línea 4 de kihon (shuto uke en KO) |
| musubi-dachi | examen-01 | **Suposición**: Taikyoku shodan empieza con saludo; ninguna guía dice qué dachi |
| hachiji-dachi | examen-01 | **Suposición**: Taikyoku shodan empieza con yoi; ninguna guía dice qué dachi |
| heisoku-dachi | examen-08 | **Sin fuente**: no aparece en ninguna kata descrita; primer examen con kata superior a elegir |
| fudo-dachi | examen-08 | **Sin fuente**: igual |
| neko-ashi-dachi | examen-08 | **Sin fuente**: igual |
| sanchin-dachi | examen-08 | **Sin fuente**: igual |
| kosa-dachi (solo estudio) | examen-07 | Tekki shodan, movimiento 1 (KB p. 7) |

Pendiente de validar con un sensei: las cinco asignaciones marcadas como suposición o sin fuente.
