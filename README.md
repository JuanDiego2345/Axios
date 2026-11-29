# Axios CLI — Sistema de Comunicación Interespecie

Proyecto final de **Procesadores de Lenguaje** (UAM) — *Expediente Axios*.
Docente: John Harold Morales Velez.

Traductor de **español a Kethari y Ozh**. Recibe preguntas tal como llegan (sin tildes, sin signos, con errores de escritura), las analiza y las escribe siempre en las dos lenguas. Antes de aprobar cada traducción, la vuelve a leer con un validador propio de cada lengua.

Incluye: normalizador, analizador léxico (AFD escrito a mano), corrector con distancia de Levenshtein, morfología verbal, analizador sintáctico descendente recursivo, árbol intermedio, dos generadores, validador y persistencia en SQLite. Todo funciona **sin conexión** y sin librerías de traducción, de NLP ni generadores de analizadores.

## Integrantes

- Juan Hernández
- Jacobo Cañas
- Juan Diego López
- Samuel Sánchez
- Heily Ríos

---

## 1. Requisitos

- **Dart SDK** `^3.13.5` o superior.
- Dependencias del proyecto (solo `path` y `sqlite3`).

```bash
cd cli
dart pub get
```

> `sqlite3` usa enlaces nativos (FFI). La primera vez que se ejecuta, `dart pub get` descarga la biblioteca nativa, por lo que necesita internet **solo en ese momento**.

---

## 2. Crear la base de datos (obligatorio la primera vez)

La base de datos `datos/axios.db` **no viene en el repositorio** (`*.db` está en `.gitignore`). Se crea y se llena con un script. Sin este paso no hay palabras que traducir, porque el léxico de Kethari y Ozh vive en la base de datos y no en el código.

Desde la carpeta `cli/`:

```bash
dart pub get
dart run bin/crear_bd.dart
```

El script crea las tablas y carga los archivos **en este orden**:

| Orden | Archivo | Qué contiene |
|---|---|---|
| 1 | `datos/lexico_inicial.csv` | Léxico del manual (versión 0.7), 49 filas |
| 2 | `datos/senales_semana1.txt` | Las 15 señales de la semana 1 |

El orden importa: primero el léxico, porque las correcciones del manual (semana 2) se aplican sobre palabras que ya existen. Si falta el léxico, la carga de la semana 2 falla.

Para borrar la base y crearla de nuevo (se pierde el historial):

```bash
dart run bin/crear_bd.dart --rehacer
```

<details>
<summary>Lo mismo a mano, con la orden <code>cargar</code></summary>

```bash
dart run bin/cli.dart cargar datos/lexico_inicial.csv
dart run bin/cli.dart cargar datos/senales_semana1.txt
```

</details>

### Semana 2 (no va en la base inicial)

Axios publica un archivo nuevo al empezar la semana 2. Se incorpora **sin tocar el código** y después de la base inicial:

```bash
dart run bin/cli.dart cargar datos/senales_semana2.txt
```

Agrega 6 señales y aplica la corrección del manual `teka` (de "tierra" a "territorio reclamado"): la versión anterior se conserva con su fecha. Cargar el mismo archivo otra vez no duplica nada.

### Comprobar que quedó bien

```bash
dart run bin/cli.dart palabra agua
dart run bin/cli.dart traducir "¿Cuándo vendrán ustedes?"
```

Debe mostrar `dahl` / `naʔ` para "agua", y la traducción `kom ulesh vinime ka` / `ʔasur mar shavi wem`.

---

## 3. Compilar y ejecutar

### Modo desarrollo (sin compilar)

```bash
dart run bin/cli.dart [orden] [opciones]
```

Desde la raíz del repositorio también funciona:

```bash
dart run cli/bin/cli.dart [orden] [opciones]
```

Sin argumentos se abre la **consola interactiva** (ver sección 5).

### Compilar a ejecutable nativo

```bash
dart build cli -o build
```

El ejecutable queda en:

| Sistema | Ruta |
|---|---|
| Windows | `build/bundle/bin/cli.exe` |
| Linux / macOS | `build/bundle/bin/cli` |

```bash
# Windows
.\build\bundle\bin\cli.exe --help

# Linux / macOS
./build/bundle/bin/cli --help
```

---

## 4. Órdenes

### `traducir "<pregunta>"`

Traduce a **las dos lenguas** y registra todo en la base de datos: la pregunta original, lo que el sistema corrigió, las traducciones y el resultado de la validación. Ninguna pregunta se pierde: si no hay traducción, el sistema responde con la explicación.

```bash
dart run bin/cli.dart traducir "Queremos paz"
dart run bin/cli.dart traducir "cuando vendran ustedes"      # sin tildes ni signos
dart run bin/cli.dart traducir "¿Van a llegar quince naves?"
dart run bin/cli.dart traducir "Nosotros esperaremos seis ciclos"
```

Opciones:

| Opción | Qué muestra |
|---|---|
| `-t`, `--traza` | **Modo traza**: la salida de cada fase (léxica, sintáctica, generadores y validador) |
| `-a`, `--arbol` | El árbol intermedio en ASCII |
| `--tokens` | Los tokens con su posición (columna) |

```bash
dart run bin/cli.dart traducir "¿Cuándo vendrán ustedes?" -t -a --tokens
```

### `cargar <archivo>`

Incorpora un archivo al sistema **sin recompilar**. Acepta:

- **Formato oficial de Axios** (`.txt`): una señal o corrección por línea.

  ```text
  # comentario
  SENAL|dia|voz|transcripcion|salida del decodificador
  CORRECCION|lengua|palabra|significado anterior|significado nuevo
  ```

  Las líneas `CORRECCION|` crean una **nueva versión** de la palabra; la anterior se conserva con su fecha de vigencia.
- **CSV de léxico** (`lema_es,categoria,kethari,ozh`).
- **CSV de señales** (`dia,voz,transcripcion,salida`).

```bash
dart run bin/cli.dart cargar datos/senales_semana2.txt
```

Cargar dos veces el mismo archivo no duplica las señales.

### `historial [desde <fecha>]`

Lista lo que se tradujo y con qué resultado (`válida`, `rechazada` o `sin traducción`).

```bash
dart run bin/cli.dart historial
dart run bin/cli.dart historial desde 2026-11-20      # fecha ISO AAAA-MM-DD
```

### `palabra <término>`

Muestra lo que el sistema sabe de una palabra en las tres lenguas.

```bash
dart run bin/cli.dart palabra agua
dart run bin/cli.dart palabra teka
```

### Ayuda

```bash
dart run bin/cli.dart --help
```

---

## 5. Consola interactiva

Al ejecutar sin argumentos:

```text
axios> palabra agua
axios> traducir "¿Cuándo vendrán ustedes?"
axios> :arbol
axios> Queremos paz
axios> historial
axios> salir
```

| Comando | Efecto |
|---|---|
| `:traza` | Activa o desactiva el modo traza |
| `:arbol` | Activa o desactiva el dibujo del árbol |
| `:tokens` | Activa o desactiva la lista de tokens |
| `ayuda` | Muestra el manual de órdenes |
| `salir`, `:q` | Termina la sesión |

Si se escribe una frase sin orden, se traduce directamente.

---

## 6. Interfaz gráfica (bonus)

```bash
dart run bin/gui.dart [--puerto 8080] [--no-abrir]
```

Abre el navegador en `http://127.0.0.1:8080` con las mismas órdenes del CLI. Debe ejecutarse desde la carpeta `cli/` (usa `web/index.html`).

---

## 7. Pruebas

```bash
dart test                       # suite completa
dart test test/cli_test.dart    # órdenes del CLI y los 30 pares de traducción
dart test test/bd               # base de datos
dart test test/validador        # validador
```

La batería de **30 pares** de pregunta y traducción esperada está en `test/cli_test.dart`. Hay pruebas por fase en `test/lexico`, `test/sintactico`, `test/generadores`, `test/bd`, `test/validador` y `test/gui`.

---

## 8. Estructura del proyecto

```text
Axios/
├── README.md
├── docs/                    # Bitácora de decisiones, memoria, BNF
└── cli/
    ├── bin/
    │   ├── cli.dart         # CLI y consola interactiva
    │   ├── crear_bd.dart    # crea y llena la base de datos inicial
    │   └── gui.dart         # interfaz gráfica
    ├── lib/
    │   ├── lexico/          # normalizador, AFD, corrector, números en letras
    │   ├── sintactico/      # morfología verbal, parser descendente recursivo, árbol
    │   ├── generadores/     # generadores de Kethari y Ozh, números
    │   ├── validador/       # analizadores propios de Kethari y Ozh
    │   ├── bd/              # esquema, repositorio del léxico, carga de archivos
    │   ├── gui/             # servidor local de la interfaz gráfica
    │   └── cli.dart         # orquestador de todo el pipeline
    ├── datos/               # léxico, gramáticas, señales y archivos de carga
    ├── test/                # pruebas automáticas
    └── web/index.html       # página de la interfaz gráfica
```

### Pipeline de traducción

```text
español → normalizador → analizador léxico (AFD) → corrector (Levenshtein)
        → morfología del verbo → parser descendente recursivo → árbol intermedio
        → generador Kethari / generador Ozh → validador → base de datos
```

### Base de datos (SQLite)

| Tabla | Contenido |
|---|---|
| `lexico` | Lema en español y su categoría |
| `lexico_version` | Palabra en Kethari y Ozh con `vigente_desde` / `vigente_hasta` y origen: permite saber qué significaba una palabra en una fecha |
| `senal` | Señales recibidas, con su día y su voz |
| `carga` | Cada archivo cargado, con su fecha |
| `pregunta` | Cada pregunta: fecha, texto original, texto corregido, traducciones y resultado de la validación |

---

## 9. Documentación

- **Bitácora de decisiones:** `docs/` (decisiones fechadas con el problema, las alternativas, la decisión y la prueba).
- **Memoria:** `docs/` (BNF, autómata, modelo de datos con diagrama y análisis de errores).
- **Uso de IA:** se declara en la memoria, como exige el enunciado.

---

## 10. Convención de ramas y commits

Ramas con la forma `tipo/componente-descripcion`. Tipos: `feature/`, `fix/`, `refactor/`.

```text
feature/analizador-lexico
feature/generador-kethari
feature/bd-historial-versiones
fix/normalizador-caracteres-especiales
```

Trabajo en ramas `feature/*` → Pull Request a `develop` → release de `develop` a `main`.

Mensajes de commit: `tipo(componente): descripción`, por ejemplo `feat(validador): analizadores propios de Kethari y Ozh` o `fix(generadores): partícula desde los datos`.