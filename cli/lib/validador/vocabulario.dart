/// Palabras de Kethari u Ozh que el validador reconoce (bitácora V-02).
///
/// El validador no usa los generadores: tiene su propio vocabulario, leído
/// de los mismos datos. En el programa sale de la base de datos (versión
/// vigente), así que una palabra corregida con `cargar` también cambia lo
/// que el validador acepta.
library;

import 'dart:convert';
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

/// Lengua que se valida (nombre de su columna en la BD y su carpeta).
enum LenguaValidada { kethari, ozh }

/// Clases de palabra del léxico.
class Vocabulario {
  final Set<String> pronombres;
  final Set<String> sustantivos;
  final Set<String> verbos;
  final Set<String> interrogativos;

  /// Palabra -> valor de la cifra (`ra` -> 2).
  final Map<String, int> cifras;

  const Vocabulario({
    required this.pronombres,
    required this.sustantivos,
    required this.verbos,
    required this.interrogativos,
    required this.cifras,
  });
}

/// De dónde sale el vocabulario. Se pide en cada validación.
abstract interface class FuenteVocabulario {
  Vocabulario vocabulario();
}

/// Vocabulario vigente en la base de datos.
class VocabularioBd implements FuenteVocabulario {
  final Database db;
  final LenguaValidada lengua;

  /// Fecha de consulta (`AAAA-MM-DD`). null = hoy.
  final String? fecha;

  VocabularioBd(this.db, this.lengua, {this.fecha});

  @override
  Vocabulario vocabulario() {
    final f = fecha ?? DateTime.now().toIso8601String().substring(0, 10);
    final filas = db.select(
      'SELECT l.categoria, l.lema_es, v.${lengua.name} AS palabra '
      'FROM lexico l JOIN lexico_version v ON v.lexico_id = l.id '
      'WHERE v.vigente_desde <= ? '
      'AND (v.vigente_hasta IS NULL OR v.vigente_hasta > ?)',
      [f, f],
    );
    final pron = <String>{}, sust = <String>{}, verb = <String>{};
    final inter = <String>{};
    final cifras = <String, int>{};
    for (final r in filas) {
      final celda = (r['palabra'] as String?)?.trim() ?? '';
      if (celda.isEmpty) continue;
      // "anul|anir": las dos son palabras válidas de Kethari.
      for (final p in celda.split('|').map((x) => x.trim().toLowerCase())) {
        if (p.isEmpty) continue;
        switch (r['categoria'] as String) {
          case 'pronombre':
            pron.add(p);
          case 'sustantivo':
            sust.add(p);
          case 'verbo':
            verb.add(p);
          case 'interrogativo':
            inter.add(p);
          case 'numero':
            final valor = int.tryParse((r['lema_es'] as String).trim());
            if (valor != null) cifras[p] = valor;
        }
      }
    }
    return Vocabulario(
        pronombres: pron,
        sustantivos: sust,
        verbos: verb,
        interrogativos: inter,
        cifras: cifras);
  }
}

/// Vocabulario de `datos/<lengua>/lexico.json` (para pruebas sin BD).
class VocabularioJson implements FuenteVocabulario {
  final Vocabulario _v;

  VocabularioJson._(this._v);

  factory VocabularioJson(String carpeta) {
    final f = File('$carpeta/lexico.json');
    if (!f.existsSync()) {
      throw FileSystemException('no se encontró el léxico', f.path);
    }
    final json = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    Set<String> valores(String llave) => {
          for (final e in (json[llave] as Map<String, dynamic>? ?? const {})
              .entries)
            if (!e.key.startsWith('_'))
              for (final p in (e.value as String).split('|'))
                if (p.trim().isNotEmpty) p.trim().toLowerCase()
        };
    final cifras = <String, int>{
      for (final e in (json['cifras'] as Map<String, dynamic>? ?? const {})
          .entries)
        if (int.tryParse(e.key) != null && (e.value as String).isNotEmpty)
          (e.value as String).toLowerCase(): int.parse(e.key)
    };
    return VocabularioJson._(Vocabulario(
      pronombres: valores('pronombres'),
      sustantivos: valores('sustantivos'),
      verbos: valores('verbos'),
      interrogativos: valores('interrogativos'),
      cifras: cifras,
    ));
  }

  @override
  Vocabulario vocabulario() => _v;
}
