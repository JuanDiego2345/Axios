/// Validador de Ozh (fase 8, bitácora V-01): analizador léxico y sintáctico
/// propio que vuelve a leer una traducción antes de aprobarla.
///
/// No usa el generador. Comprueba la frase contra el manual (sección 3.4):
///
/// ```
/// <oracion> ::= [ "ʔoka" | "venu" ] [ "ne" ] VERBO PARTICULA <frases>
///               [ INTERROGATIVO ]
/// <frases>  ::= <sn> [ <sn> ]           (sujeto y objeto; con interrogativo
///                                        el sujeto puede ser la incógnita)
/// <sn>      ::= PRONOMBRE | [ NUMERO ] SUSTANTIVO [ PRONOMBRE ]
/// VERBO     ::= [ "ʔa" ] raíz
/// PARTICULA ::= "zi" | "mar" | "tho"
/// NUMERO    ::= cifra { "-" cifra }     (base 10)
/// ```
///
/// - La partícula va justo después del verbo y es obligatoria.
/// - Con palabra interrogativa, el verbo lleva `ʔa-` y la palabra va al
///   final. El sujeto aparece siempre, salvo que la incógnita sea el sujeto.
/// Las piezas y las palabras salen de los datos, no del código.
library;

import 'lectura.dart';
import 'resultado_validacion.dart';
import 'vocabulario.dart';

class ValidadorOzh {
  final FuenteVocabulario fuente;

  final String _pasado, _futuro, _negacion, _prefijo, _separador;
  final Set<String> _particulas;
  final int _base;

  ValidadorOzh._(this.fuente, this._pasado, this._futuro, this._negacion,
      this._prefijo, this._particulas, this._separador, this._base);

  factory ValidadorOzh(FuenteVocabulario fuente,
      {String carpeta = 'datos/ozh'}) {
    final g = leerGramatica(carpeta);
    final prefijo = texto(g, 'pregunta', 'prefijoVerbo');
    final particulas = <String>{
      for (final regla in ((g['particulas'] as Map<String, dynamic>? ??
              const {})['reglas'] as List? ??
          const []))
        if ((regla as Map<String, dynamic>)['particula'] is String)
          (regla['particula'] as String).toLowerCase()
    };
    if (particulas.isEmpty) {
      throw const FormatException('faltan "particulas.reglas" en gramatica.json');
    }
    return ValidadorOzh._(
      fuente,
      texto(g, 'tiempo', 'pasado'),
      texto(g, 'tiempo', 'futuro'),
      texto(g, '', 'negacion'),
      prefijo.endsWith('-') ? prefijo.substring(0, prefijo.length - 1) : prefijo,
      particulas,
      texto(g, 'numero', 'separador'),
      entero(g, 'numero', 'base'),
    );
  }

  ResultadoValidacion validar(String frase) =>
      _Validacion(this, fuente.vocabulario(), frase).ejecutar();
}

class _Validacion {
  final ValidadorOzh r;
  final Vocabulario v;
  final String frase;
  final traza = <String>[];

  _Validacion(this.r, this.v, this.frase);

  ResultadoValidacion _rechazo(String motivo) {
    traza.add('RECHAZADA: $motivo');
    return ResultadoValidacion('Ozh', frase,
        valida: false, motivo: motivo, traza: List.unmodifiable(traza));
  }

  /// Analizador léxico: todas las lecturas posibles de una palabra.
  List<Lectura> _leer(String p) {
    final l = <Lectura>[];
    if (p == r._pasado) l.add(Lectura(Clase.tiempo, p, detalle: 'pasado'));
    if (p == r._futuro) l.add(Lectura(Clase.tiempo, p, detalle: 'futuro'));
    if (p == r._negacion) l.add(Lectura(Clase.negacion, p));
    if (r._particulas.contains(p)) l.add(Lectura(Clase.particula, p));
    if (v.interrogativos.contains(p)) l.add(Lectura(Clase.interrogativo, p));
    if (v.pronombres.contains(p)) l.add(Lectura(Clase.pronombre, p));
    if (v.sustantivos.contains(p)) l.add(Lectura(Clase.sustantivo, p));
    final n = leerCantidad(p, v.cifras, r._separador, r._base);
    if (n != null) l.add(Lectura(Clase.numero, p, valor: n, detalle: '$n'));
    if (v.verbos.contains(p)) l.add(Lectura(Clase.verbo, p));
    if (p.length > r._prefijo.length && p.startsWith(r._prefijo)) {
      final raiz = p.substring(r._prefijo.length);
      if (v.verbos.contains(raiz)) {
        l.add(Lectura(Clase.verbo, p,
            pregunta: true, detalle: '${r._prefijo}- + $raiz, pregunta'));
      }
    }
    return l;
  }

  bool _tiene(List<Lectura> l, Clase c) => l.any((x) => x.clase == c);

  ResultadoValidacion ejecutar() {
    final ps = palabras(frase);
    if (ps.isEmpty) return _rechazo('la frase está vacía');

    final t = <List<Lectura>>[];
    for (final p in ps) {
      final l = _leer(p);
      if (l.isEmpty) return _rechazo('«$p» no es una palabra Ozh conocida');
      traza.add(l.join(' | '));
      t.add(l);
    }

    var i = 0;
    // "Para el pasado se pone ʔoka al principio de la oración; venu, el futuro."
    if (_tiene(t[i], Clase.tiempo)) i++;
    // "La negación es la palabra ne delante del verbo."
    if (i < t.length && _tiene(t[i], Clase.negacion)) i++;

    for (var j = 0; j < t.length; j++) {
      if (j != 0 && _tiene(t[j], Clase.tiempo)) {
        return _rechazo('«${ps[j]}» va al principio de la oración');
      }
      if (j >= i && _tiene(t[j], Clase.negacion)) {
        return _rechazo('«${ps[j]}» va justo delante del verbo');
      }
    }

    // Orden verbo, sujeto, objeto.
    if (i >= t.length || !_tiene(t[i], Clase.verbo)) {
      return _rechazo('falta el verbo en su lugar (orden verbo, sujeto, '
          'objeto)');
    }
    final pregunta = t[i].any((x) => x.clase == Clase.verbo && x.pregunta);

    // "Justo después del verbo va siempre una de estas tres partículas."
    if (i + 1 >= t.length || !_tiene(t[i + 1], Clase.particula)) {
      return _rechazo('Ozh exige una partícula (${r._particulas.join(', ')}) '
          'justo después del verbo');
    }

    // "Si tienen palabra interrogativa, esa palabra va al final."
    var fin = t.length;
    final conInterrogativo =
        fin > i + 2 && _tiene(t.last, Clase.interrogativo);
    if (conInterrogativo) fin--;
    for (var j = i + 2; j < fin; j++) {
      final p = ps[j];
      if (t[j].every((x) => x.clase == Clase.interrogativo)) {
        return _rechazo('la palabra interrogativa «$p» debe ir al final');
      }
      if (t[j].every((x) => x.clase == Clase.verbo)) {
        return _rechazo('«$p» es un verbo: solo puede haber uno');
      }
      if (t[j].every((x) => x.clase == Clase.particula)) {
        return _rechazo('«$p»: solo hay una partícula, justo después del '
            'verbo');
      }
    }
    if (conInterrogativo && !pregunta) {
      return _rechazo('una pregunta con «${ps.last}» lleva '
          '${r._prefijo}- en el verbo');
    }

    // Sujeto y objeto.
    final medio = t.sublist(i + 2, fin);
    final minimo = conInterrogativo ? 0 : 1;
    if (!_cubrir(medio, 0, 0, minimo)) {
      if (medio.isEmpty && minimo == 1) {
        return _rechazo('falta el sujeto: en Ozh aparece siempre');
      }
      return _rechazo('las palabras después de la partícula no forman un '
          'sujeto y un objeto válidos (orden verbo, sujeto, objeto)');
    }

    traza.add('VÁLIDA: ${pregunta ? 'pregunta' : 'afirmación'}, verbo y '
        'partícula en su lugar'
        '${conInterrogativo ? ', interrogativo al final' : ''}');
    return ResultadoValidacion('Ozh', frase,
        valida: true, traza: List.unmodifiable(traza));
  }

  bool _cubrir(List<List<Lectura>> t, int i, int cuenta, int minimo) {
    if (i == t.length) return cuenta >= minimo && cuenta <= 2;
    if (cuenta == 2) return false;
    for (final fin in _finalesSn(t, i)) {
      if (_cubrir(t, fin, cuenta + 1, minimo)) return true;
    }
    return false;
  }

  /// PRONOMBRE | [NUMERO] SUSTANTIVO [PRONOMBRE poseedor]
  Iterable<int> _finalesSn(List<List<Lectura>> t, int i) sync* {
    if (_tiene(t[i], Clase.pronombre)) yield i + 1;
    for (final conNumero in [false, true]) {
      if (conNumero && !_tiene(t[i], Clase.numero)) continue;
      final m = i + (conNumero ? 1 : 0);
      if (m >= t.length || !_tiene(t[m], Clase.sustantivo)) continue;
      yield m + 1;
      if (m + 1 < t.length && _tiene(t[m + 1], Clase.pronombre)) yield m + 2;
    }
  }
}
