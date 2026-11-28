/// Piezas comunes de los dos validadores: cómo se lee una palabra y cómo
/// se leen las cantidades. Escrito a mano, sin expresiones regulares.
library;

import 'dart:convert';
import 'dart:io';

/// Clase de una palabra ya analizada.
enum Clase {
  pronombre,
  sustantivo,
  verbo,
  interrogativo,
  numero,
  particula,
  tiempo,
  negacion,
}

/// Una lectura posible de una palabra. Una palabra puede tener varias.
class Lectura {
  final Clase clase;
  final String palabra;

  /// Sustantivo Kethari con `-esh`.
  final bool plural;

  /// Valor de una cantidad.
  final int? valor;

  /// Verbo con marca de pregunta (Ozh `ʔa-`).
  final bool pregunta;

  /// Descripción para la traza.
  final String detalle;

  const Lectura(this.clase, this.palabra,
      {this.plural = false, this.valor, this.pregunta = false, this.detalle = ''});

  @override
  String toString() =>
      '$palabra → ${clase.name}${detalle.isEmpty ? '' : ' ($detalle)'}';
}

/// Parte una frase en palabras (separadas por espacios).
List<String> palabras(String frase) => frase
    .toLowerCase()
    .split(' ')
    .map((p) => p.trim())
    .where((p) => p.isNotEmpty)
    .toList();

/// Lee una cantidad: cifras de [cifras] unidas por [separador], en [base].
/// null si no es una cantidad válida. No admite ceros a la izquierda
/// ("vo-ra" no es 2).
int? leerCantidad(
    String palabra, Map<String, int> cifras, String separador, int base) {
  final partes = palabra.split(separador);
  var valor = 0;
  for (var i = 0; i < partes.length; i++) {
    final c = cifras[partes[i]];
    if (c == null || c >= base) return null;
    if (i == 0 && c == 0 && partes.length > 1) return null;
    valor = valor * base + c;
  }
  return valor;
}

/// Lee `datos/<lengua>/gramatica.json`.
Map<String, dynamic> leerGramatica(String carpeta) {
  var f = File('$carpeta/gramatica.json');
  if (!f.existsSync()) f = File('cli/$carpeta/gramatica.json');
  if (!f.existsSync()) {
    throw FileSystemException('no se encontró la gramática', f.path);
  }
  return jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
}

/// Un texto obligatorio de la gramática.
String texto(Map<String, dynamic> json, String seccion, String llave,
    {bool vacioPermitido = false}) {
  final sec = seccion.isEmpty
      ? json
      : (json[seccion] as Map<String, dynamic>? ?? const {});
  final v = sec[llave];
  if (v is! String || (!vacioPermitido && v.isEmpty)) {
    throw FormatException(
        'falta "${seccion.isEmpty ? '' : '$seccion.'}$llave" en gramatica.json');
  }
  return v;
}

/// Un entero obligatorio de la gramática.
int entero(Map<String, dynamic> json, String seccion, String llave) {
  final v = (json[seccion] as Map<String, dynamic>? ?? const {})[llave];
  if (v is! int) {
    throw FormatException('falta "$seccion.$llave" en gramatica.json');
  }
  return v;
}
