# Gramática del español (BNF)

> **Versión 0.3 (24/11/2026).** Agrega los pronombres pegados antes del verbo
> ("no los vimos a ustedes"), los adverbios de tiempo (antes, después, ya),
> ningún y ninguna, y los sustantivos de varias palabras ("territorio
> reclamado", "ser vivo").
> **Versión 0.2 (19/11/2026).** Agrega la preposición antes del interrogativo.
> **Versión 0.1 (12/11/2026).** Cubre lo de la semana 1: afirmaciones cortas,
> preguntas de sí o no y preguntas con qué, quién, cuándo, dónde y cuántos,
> en presente, pasado y futuro (incluido "ir a"), con negación, plurales,
> cantidades y posesivos.

El parser (`cli/lib/sintactico/analizador_sintactico.dart`) es descendente
recursivo: **cada regla de abajo es una función con el mismo nombre**
(`_entrada`, `_clausula`, `_interrogativo`, `_nucleo`, `_complemento`,
`_grupoVerbal`, `_sn`). `<determinante>` no tiene función propia: se lee
dentro de `_sn`.

## Gramática

```bnf
<entrada>        ::= [ "¿" ] <clausula> [ "?" ] [ "." ] FIN

<clausula>       ::= [ PREPOSICION ] <interrogativo> <nucleo>
                   | <nucleo>

<interrogativo>  ::= INTERROGATIVO_CANTIDAD [ SUSTANTIVO ]
                   | INTERROGATIVO

<nucleo>         ::= [ ADVERBIO ] [ <sn> ] [ ADVERBIO ] [ NEGACION ] [ CLITICO ]
                     <grupo-verbal> [ <complemento> [ <complemento> ] ] [ ADVERBIO ]

<complemento>    ::= [ PREPOSICION ] <sn>

<grupo-verbal>   ::= AUXILIAR_FUTURO ENLACE_FUTURO INFINITIVO
                   | VERBO_CONJUGADO

<sn>             ::= PRONOMBRE
                   | [ <determinante> ] [ NUMERO ] SUSTANTIVO

<determinante>   ::= ARTICULO | POSESIVO | NEGATIVO
```

`[ x ]` significa que `x` es opcional.

## Terminales

Los tokens del léxico solo dicen si algo es una palabra, un
número o un signo. **La categoría de cada palabra la decide el parser
consultando el vocabulario** (`datos/espanol/`), nunca el código.

| Terminal | Qué es | Ejemplos | De dónde sale |
|---|---|---|---|
| `"¿"` `"?"` `"."` | signos | | token `abreInterrogacion`, `cierraInterrogacion`, `punto` |
| `FIN` | fin de la entrada | | token `fin` |
| `NUMERO` | cantidad en cifras o en letras | `15`, `dos mil` | token `numero` |
| `INTERROGATIVO` | palabra interrogativa | qué, quién, cuándo, dónde | `palabras.json` → `interrogativos` |
| `INTERROGATIVO_CANTIDAD` | interrogativo con rol `cantidad` | cuántos, cuántas | `palabras.json` → `interrogativos` |
| `NEGACION` | negación | no | `palabras.json` → `negaciones` |
| `PRONOMBRE` | pronombre personal | yo, usted, ustedes | `palabras.json` → `pronombres` |
| `CLITICO` | pronombre pegado antes del verbo | me, te, lo, nos, los | `palabras.json` → `cliticos` |
| `ADVERBIO` | adverbio de tiempo | antes, después, ya | `palabras.json` → `adverbios` |
| `ARTICULO` | artículo | el, las, una | `palabras.json` → `articulos` |
| `POSESIVO` | posesivo | su, nuestro | `palabras.json` → `posesivos` |
| `NEGATIVO` | determinante negativo | ningún, ninguna | `palabras.json` → `negativos` |
| `SUSTANTIVO` | sustantivo del manual, de una o varias palabras | nave, planetas, ser vivo, territorios reclamados | `palabras.json` → `sustantivos` |
| `PREPOSICION` | preposición | a | `palabras.json` → `preposiciones` |
| `VERBO_CONJUGADO` | forma verbal con persona y tiempo | llegan, vieron | morfología (`verbos.json` + `morfologia.json`) |
| `INFINITIVO` | infinitivo | llegar | morfología |
| `AUXILIAR_FUTURO` | "ir" en presente | van, vamos | morfología, `perifrasisFuturo` |
| `ENLACE_FUTURO` | la "a" de "ir a" | a | `morfologia.json` → `perifrasisFuturo.enlace` |

Un `SUSTANTIVO` puede ocupar varios tokens. El parser prueba primero la
forma más larga: en "territorios reclamados" lee un solo sustantivo
(`TERRITORIO_RECLAMADO`), no "territorios" y luego una palabra suelta.

Las comas no forman parte de la gramática: el parser las ignora.

## Reglas para palabras con dos categorías

Sin tildes, algunas palabras pertenecen a dos categorías. La gramática se
mantiene LL(1) mirando un token más:

- **"el" / "él"** y **"tu" / "tú"** son `ARTICULO`/`POSESIVO` y también
  `PRONOMBRE`. En `<sn>`, si el siguiente token es `SUSTANTIVO` o `NUMERO`, se
  leen como determinante ("tu planeta"); si no, como pronombre ("tú vienes").
- **"los", "las" y "la"** son `CLITICO` solo si los sigue un verbo conjugado
  ("no los vimos"). Si no, son artículos ("los mensajes llegaron"). El parser
  pide lo mismo a cualquier palabra de `cliticos`.
- **"a"** después de `AUXILIAR_FUTURO` y antes de `INFINITIVO` es
  `ENLACE_FUTURO` ("van a llegar"); en cualquier otro lugar es `PREPOSICION`
  ("vieron a las criaturas").
- Al principio de `<clausula>`, la `PREPOSICION` solo se lee si el token
  siguiente es un interrogativo ("¿a quién escuchan?"). Si no, la cláusula
  empieza por `<nucleo>`.

## Después de la gramática: funciones de cada grupo

La gramática dice **qué grupos hay**; el paso siguiente decide **cuál es el
sujeto y cuál el objeto**, porque el español permite varios órdenes
("¿Ustedes quieren paz?", "¿Quieren paz ustedes?"). Las reglas, en el orden
en que el parser las aplica:

1. Un grupo con "a" delante siempre es objeto, sea un sustantivo ("vieron a
   las criaturas") o un pronombre ("no los vimos a ustedes").
2. Un pronombre es sujeto; si ya hay sujeto, es objeto.
3. Un sustantivo antes del verbo es sujeto ("las naves llegaron").
4. Un sustantivo después del verbo es objeto si el verbo es transitivo
   ("queremos paz") y sujeto si no lo es ("¿llegaron las naves?").
   Si ya hay sujeto y objeto, el grupo que sobra se rechaza con una
   explicación.
5. "ningún" o "ninguna" deja la oración negada, aunque no haya "no"
   ("Ninguna nave llegó") (bitácora S-16).
6. La palabra interrogativa ocupa el hueco que su rol indica: `quién` el
   sujeto, `qué` el objeto (o el sujeto si el verbo no es transitivo),
   `cuántos` el sujeto con verbos intransitivos y el objeto con transitivos.
   `cuándo` y `dónde` no ocupan ninguno. Si lleva "a" delante, nunca es el
   sujeto: "¿a quién escuchan ustedes?" pregunta por el objeto (bitácora S-13).
7. El clítico es el objeto ("¿nos escuchan?"). Si la oración repite el objeto
   con "a", manda ese ("no los vimos a ustedes": el objeto es ustedes). Si ya
   hay otro objeto, la oración se rechaza con una explicación
   (bitácora S-14).
8. El verbo se elige entre sus análisis posibles por concordancia con el
   sujeto. Si hay un adverbio de tiempo, van primero los análisis de ese
   tiempo: en "antes enviamos", "enviamos" puede ser presente o pasado, y
   "antes" elige el pasado. Si sigue el empate, decide `prioridadTiempos`
   (bitácora S-03). "ya" no tiene palabra en el manual: solo sirve para
   elegir el tiempo y se avisa (bitácora S-15).
9. Si no queda sujeto, se deduce de la persona del verbo con la tabla
   `sujetoOmitido` de `morfologia.json` (bitácora S-01).

## Ejemplos

| Entrada (ya normalizada) | Derivación resumida |
|---|---|
| `queremos paz` | `<nucleo>` = `<grupo-verbal>`(queremos) `<complemento>`(paz) |
| `¿cuando llegaran ustedes?` | `"¿"` `<interrogativo>`(cuando) `<nucleo>`(llegaran, ustedes) `"?"` |
| `¿ustedes no vieron nuestro planeta?` | `"¿"` `<nucleo>`(`<sn>` ustedes, no, vieron, `<sn>` nuestro planeta) `"?"` |
| `¿a quien escuchan ustedes?` | `"¿"` a `<interrogativo>`(quien) `<nucleo>`(escuchan, ustedes) `"?"` |
| `¿cuantas naves llegaron?` | `"¿"` `<interrogativo>`(cuantas naves) `<nucleo>`(llegaron) `"?"` |
| `van a llegar 15 naves` | `<grupo-verbal>`(van a llegar) `<complemento>`(15 naves) |
| `nosotros no los vimos a ustedes.` | `<nucleo>`(`<sn>` nosotros, no, `CLITICO` los, vimos, `<complemento>` a ustedes) `"."` |
| `antes enviamos un mensaje.` | `<nucleo>`(`ADVERBIO` antes, enviamos, `<complemento>` un mensaje) `"."` |
| `no vimos ninguna nave.` | `<nucleo>`(no, vimos, `<complemento>`(`NEGATIVO` ninguna, nave)) `"."` |
| `ellos no quieren territorios reclamados.` | `<nucleo>`(`<sn>` ellos, no, quieren, `<complemento>` territorios reclamados) `"."` |

En `ellos no quieren territorios reclamados`, "territorios reclamados" es un
solo `SUSTANTIVO`.

## Lo que todavía no cubre

- Dos verbos seguidos ("¿quieren visitar la tierra?").
- "de dónde" y "en dónde" (bitácora S-07).
- Un clítico cuando ya hay otro objeto ("¿qué nos envían?": "qué" ya es el
  objeto y no queda lugar para "nos").
