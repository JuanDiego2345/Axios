# Bitácora de decisiones: módulo sintáctico

Formato: problema, opciones, decisión y prueba que la demuestra
(`cli/test/sintactico/`).

---

### S-01 · 12/11/2026 · Sujeto omitido ("¿Cuándo llegan?")
- **Problema:** el español omite el sujeto, pero Kethari y Ozh lo exigen siempre. "llegan" puede ser *ellos* o *ustedes*, y "llega" *él* o *usted*.
- **Opciones:** (a) tomar siempre la 3ª persona (ellos); (b) en preguntas, tomar la 2ª persona (ustedes/usted), y en afirmaciones la 3ª; (c) no traducir y pedir el sujeto.
- **Decisión:** (b). Las preguntas de los gobiernos van dirigidas a los alienígenas, así que "¿Cuándo llegan?" significa "¿cuándo llegan ustedes?" (como la señal del día 5). La regla está en `morfologia.json` → `sujetoOmitido` y se puede cambiar sin recompilar. El parser avisa en `advertencias` que dedujo el sujeto.
- **Prueba:** `analizador_sintactico_test.dart` → "sujeto omitido en pregunta: ¿Cuándo llegan? -> ustedes", "Queremos paz: sujeto omitido y objeto".

### S-02 · 12/11/2026 · Sin "vosotros"
- **Problema:** el español de España tiene una forma más (vosotros llegáis).
- **Opciones:** (a) incluirla; (b) dejar solo cinco personas.
- **Decisión:** (b). En Colombia se usa "ustedes" con el verbo en 3ª plural. Se puede agregar en `morfologia.json` → `personas` sin tocar el código.
- **Prueba:** `morfologia_test.dart` → "verbo en -ar en las cinco personas".

### S-03 · 12/11/2026 · Formas verbales ambiguas
- **Problema:** sin tildes y por el propio español, una forma puede tener varios análisis: "llegamos" (presente o pasado), "envio" (yo envío o él envió), "fue" (ser o ir).
- **Opciones:** (a) rechazar la pregunta; (b) elegir por concordancia con el sujeto y, si sigue el empate, por una prioridad fija de tiempos.
- **Decisión:** (b). Primero se elige el análisis que concuerda con el sujeto ("¿quién envió?" pide 3ª singular → pasado). Si todavía hay empate, gana el primero de `prioridadTiempos` (presente, pasado, futuro) y se avisa en `advertencias`.
- **Prueba:** `morfologia_test.dart` → grupo "ambigüedades"; `analizador_sintactico_test.dart` → "¿Quién envió el mensaje?: envio en pasado".

### S-04 · 12/11/2026 · ¿Sujeto u objeto después del verbo?
- **Problema:** en "¿Llegaron las naves?" el sustantivo es el sujeto, y en "¿Quieren paz?" es el objeto. El orden no basta.
- **Opciones:** (a) siempre objeto; (b) usar la transitividad del verbo; (c) usar la concordancia.
- **Decisión:** (b). Cada verbo tiene `transitivo` en `verbos.json`. Después de un verbo transitivo el sustantivo es objeto, y después de uno intransitivo, sujeto. La concordancia no sirve sola: "enviaron mensajes" concuerda en plural y aun así "mensajes" es el objeto.
- **Prueba:** `analizador_sintactico_test.dart` → "verbo intransitivo: el sustantivo de después es el sujeto", "Queremos paz".

### S-05 · 12/11/2026 · "su" / "sus"
- **Problema:** "su planeta" puede ser de él, de ella, de usted, de ustedes o de ellos.
- **Opciones:** (a) 3ª persona; (b) 2ª plural (de ustedes).
- **Decisión:** (b), por la misma razón que S-01: las preguntas se dirigen a los alienígenas. Está en `palabras.json` → `posesivos`.
- **Prueba:** `analizador_sintactico_test.dart` → "¿Dónde está su hogar?: posesivo su -> de ustedes".

### S-06 · 12/11/2026 · Formas conjugadas para el corrector (pregunta del módulo léxico)
- **Problema:** el corrector necesita conocer "vendran", "llegaron"... o los cambiaría por otra palabra.
- **Opciones:** (a) guardar todas las conjugaciones en la BD; (b) que la morfología las genere a partir de reglas.
- **Decisión:** (b). La morfología aplica `morfologia.json` a los verbos de `verbos.json` al arrancar y entrega las formas por `AnalizadorSintactico.vocabulario`. Con (a) habría que llenar cientos de filas a mano, y el criterio de la rúbrica pide morfología "con reglas propias".
- **Prueba:** `morfologia_test.dart` → "da al corrector las formas conjugadas".

### S-07 · 12/11/2026 · "de dónde", "en dónde"
- **Problema:** el manual no tiene preposiciones como "de" o "en".
- **Opciones:** (a) ignorarlas y traducir "¿de dónde vienen?" como "¿dónde vienen?"; (b) no traducir y explicarlo.
- **Decisión:** (b). Ignorarla cambia el sentido de la pregunta, y la regla de Axios es "no traduzcan nada que no entiendan". Solo "a" está en el vocabulario ("ir a" y la "a" personal).
- **Prueba:** `analizador_sintactico_test.dart` → "palabra fuera del vocabulario" (mismo mecanismo).

### S-08 · 12/11/2026 → resuelta el 24/11/2026 · "ser vivo"
- **Problema:** el manual traduce "criatura, ser vivo" como `yorr`/`fen`, pero "ser" también es verbo.
- **Decisión provisional (12/11):** solo "criatura" está en el vocabulario. Se revisa en la semana 2.
- **Decisión final (24/11):** "ser vivo" entra como sustantivo de dos palabras con el concepto `CRIATURA` (ver S-17). Como el parser prueba primero la forma más larga, en "¿Es él un ser vivo?" lee "es" como verbo y "ser vivo" como sustantivo.
- **Prueba:** `analizador_sintactico_test.dart` → "¿Es él un ser vivo?: ser vivo es CRIATURA".

### S-09 · 12/11/2026 · "tu/tú" y "el/él" sin tilde
- **Problema:** el normalizador quita las tildes, así que "tu planeta" y "tú vienes" llegan igual.
- **Opciones:** (a) pedir tildes; (b) decidir mirando el siguiente token.
- **Decisión:** (b). Si sigue un sustantivo o un número, es determinante; si no, pronombre. La gramática sigue siendo LL(1) (docs/bnf.md).
- **Prueba:** `analizador_sintactico_test.dart` → grupo "palabras con dos categorías sin tilde".

### S-10 · 12/11/2026 · Datos en JSON mientras se hace la BD
- **Problema:** el parser necesita el vocabulario desde ya, y la base de datos todavía no existe.
- **Opciones:** (a) esperar a la BD; (b) escribir el vocabulario en el código; (c) archivos de datos detrás de una interfaz.
- **Decisión:** (c). `FuenteLexicoEspanol` define qué se necesita y `FuenteLexicoJson` lo lee de `datos/espanol/`. La BD solo tendrá que implementar la misma interfaz. (b) está prohibido por el enunciado.
- **Prueba:** todas las pruebas cargan los datos reales con `FuenteLexicoJson()`.

### S-11 · 12/11/2026 · Dos verbos seguidos (limitación conocida)
- **Problema:** "¿Quieren visitar la tierra?" tiene un verbo conjugado y un infinitivo.
- **Decisión:** por ahora el parser lo rechaza con una explicación ("todavía no se entienden dos verbos"). Se resuelve en la semana 2, de acuerdo con el generador, porque el manual no dice cómo se dice en Kethari ni en Ozh.
- **Prueba:** `analizador_sintactico_test.dart` → "dos verbos seguidos todavía no se entienden".

### S-12 · 19/11/2026 · Pregunta de sí o no sin ningún signo
- **Problema:** "ustedes vienen" puede ser una pregunta escrita sin "¿?" o una afirmación. Las dos se escriben igual.
- **Opciones:** (a) tratar como pregunta toda oración que empiece por el sujeto; (b) tomarla como afirmación y solo marcar pregunta si hay algún signo o una palabra interrogativa.
- **Decisión:** (b). Sin signos no hay ninguna pista en el texto que distinga las dos lecturas, y (a) convertiría en pregunta cualquier afirmación. Basta con un signo, al principio o al final, para que sea pregunta ("ustedes vienen?"). Las preguntas con qué, quién, cuándo, dónde o cuántos sí se reconocen sin signos.
- **Prueba:** `analizador_sintactico_test.dart` → "sin ningún signo se lee como afirmación", "sin signos de interrogación solo ? al final", "sin tildes ni signos: cuando llegaran".

### S-13 · 19/11/2026 · Preposición antes del interrogativo
- **Problema:** "¿A quién escuchan ustedes?" (señal Ozh del día 9) fallaba porque la cláusula no podía empezar por "a". Además, `quién` se tomaba siempre como sujeto.
- **Opciones:** (a) ignorar la "a"; (b) leerla en `<clausula>` y usarla para saber que el interrogativo es el objeto.
- **Decisión:** (b). `<clausula> ::= [ PREPOSICION ] <interrogativo> <nucleo> | <nucleo>`. La "a" solo se lee si la sigue un interrogativo, así que la gramática sigue siendo LL(1). Con "a", el interrogativo nunca es el sujeto, igual que en "vieron a las criaturas". Con (a), "¿a quién escuchan?" y "¿quién escucha?" darían el mismo árbol. "de/en dónde" siguen sin traducirse (S-07).
- **Prueba:** `analizador_sintactico_test.dart` → grupo "preposición antes del interrogativo".

### S-14 · 24/11/2026 · Pronombres pegados antes del verbo
- **Problema:** la señal Kethari del día 4 dice "Nosotros no los vimos a ustedes". El "los" va pegado al verbo y el parser no lo esperaba ahí. Además, "los" también es artículo ("los mensajes llegaron").
- **Opciones:** (a) ignorar el pronombre; (b) leerlo como `CLITICO` y usarlo como objeto.
- **Decisión:** (b). `<nucleo>` acepta un `CLITICO` justo antes del verbo, y solo se lee así si lo sigue un verbo conjugado; si no, "los", "las" y "la" son artículos. El clítico es el objeto ("¿Nos escuchan?"). Si la oración repite el objeto con "a", manda ese: en "no los vimos a ustedes" el objeto es ustedes, que es más preciso que "los". Si ya hay otro objeto ("¿Qué nos envían?"), se rechaza con una explicación, porque el manual no muestra cómo decir dos objetos. Con (a), "¿Nos escuchan?" perdería el objeto.
- **Prueba:** `analizador_sintactico_test.dart` → grupo "pronombres pegados al verbo".

### S-15 · 24/11/2026 · Adverbios de tiempo
- **Problema:** la señal Ozh del día 1 se traduce "Antes enviamos un mensaje", y "enviamos" puede ser presente o pasado. Por S-03 se elegía el presente.
- **Opciones:** (a) ignorar el adverbio; (b) traducirlo como una palabra más; (c) usarlo para elegir el tiempo del verbo.
- **Decisión:** (c). Cada adverbio de `palabras.json` dice qué tiempo prefiere: "antes" el pasado, "después" el futuro. Si el verbo tiene varios análisis, van primero los de ese tiempo. "antes" y "después" equivalen a los marcadores de Ozh ʔoka y venu, así que el tiempo del árbol ya los produce y no hace falta traducirlos aparte. "ya" no tiene palabra en el manual: solo sirve para elegir el tiempo, y se avisa. El adverbio puede ir al principio, después del sujeto o al final.
- **Prueba:** `analizador_sintactico_test.dart` → grupo "adverbios de tiempo".

### S-16 · 24/11/2026 · ningún / ninguna
- **Problema:** la señal Ozh del día 4 se traduce "No vimos ninguna nave". "ninguna" no era artículo, posesivo ni número.
- **Opciones:** (a) tratarlo como la cantidad 0; (b) tratarlo como determinante negativo que deja la oración negada.
- **Decisión:** (b). La señal Ozh dice "ne ʔim zi ʔenka gor": usa la negación `ne` y la nave va sin número. `<determinante>` ahora acepta `NEGATIVO`, y la oración queda negada aunque no haya "no" ("Ninguna nave llegó"). Con (a) se habría escrito un cero que la señal no tiene.
- **Prueba:** `analizador_sintactico_test.dart` → grupo "ningún / ninguna".

### S-17 · 24/11/2026 · Sustantivos de varias palabras
- **Problema:** la corrección del manual v0.8 cambia `teka` a "territorio reclamado", y la señal Kethari del día 8 habla de "territorios reclamados". También queda pendiente "ser vivo" (S-08).
- **Opciones:** (a) tratar cada caso aparte en el código; (b) guardar en `palabras.json` sustantivos de varias palabras y que el parser busque primero la forma más larga.
- **Decisión:** (b). Los sustantivos compuestos están en los datos como cualquier otro, con su singular y su plural, así que se pueden agregar sin tocar el código. Si una secuencia de palabras forma un sustantivo, gana la más larga: "territorios reclamados" es un solo `SUSTANTIVO`. (a) iría contra la regla de no escribir el léxico en el código.
- **Prueba:** `analizador_sintactico_test.dart` → grupo "sustantivos de varias palabras".
