/// Validador de Kethari (fase 8, bitácora V-01): analizador léxico y
/// sintáctico propio que vuelve a leer una traducción antes de aprobarla.
///
/// No usa el generador. Comprueba la frase contra el manual (sección 3.3):
///
/// ```
/// <oracion>  ::= [ INTERROGATIVO ] <frases> VERBO [ "ka" ]
/// <frases>   ::= <sn> [ <sn> ]          (sujeto y objeto; con interrogativo
///                                        el sujeto puede ser la incógnita)
/// <sn>       ::= PRONOMBRE | [ PRONOMBRE ] [ NUMERO ] SUSTANTIVO
/// VERBO      ::= [ "nu" ] raíz [ "ok" | "ime" ]
/// SUSTANTIVO ::= raíz [ "esh" ]         (con número > 1, "esh" obligatorio)
/// NUMERO     ::= cifra { "-" cifra }    (base 6, cifras vo..pai)
/// ```
///
/// - Con palabra interrogativa, la frase termina en `ka`.
/// - El sujeto aparece siempre, salvo que la incógnita sea el sujeto.
/// Los afijos y las palabras salen de los datos, no del código.
library;

import 'lectura.dart';
import 'resultado_validacion.dart';
import 'vocabulario.dart';

class ValidadorKethari {
  final FuenteVocabulario fuente;

  final String _pasado, _futuro, _negacion, _plural, _ka, _separador;
  final int _base;

  ValidadorKethari._(this.fuente, this._pasado, this._futuro, this._negacion,
      this._plural, this._ka, this._separador, this._base);

  factory ValidadorKethari(FuenteVocabulario fuente,
      {String carpeta = 'datos/kethari'}) {
    final g = leerGramatica(carpeta);
    return ValidadorKethari._(
      fuente,
      texto(g, 'verbo', 'pasado'),
      texto(g, 'verbo', 'futuro'),
      texto(g, 'verbo', 'negacion'),
      texto(g, 'sustantivo', 'plural'),
      texto(g, 'pregunta', 'particula'),
      texto(g, 'numero', 'separador'),
      entero(g, 'numero', 'base'),
    );
  }

  ResultadoValidacion validar(String frase) =>
      _Validacion(this, fuente.vocabulario(), frase).ejecutar();
}

class _Validacion {
  final ValidadorKethari r;
  final Vocabulario v;
  final String frase;
  final traza = <String>[];

  /// Motivo más preciso encontrado al buscar frases nominales.
  String? _motivoSn;

  _Validacion(this.r, this.v, this.frase);

  ResultadoValidacion _rechazo(String motivo) {
    traza.add('RECHAZADA: $motivo');
    return ResultadoValidacion('Kethari', frase,
        valida: false, motivo: motivo, traza: List.unmodifiable(traza));
  }

  /// Analizador léxico: todas las lecturas posibles de una palabra.
  List<Lectura> _leer(String p) {
    final l = <Lectura>[];
    if (p == r._ka) l.add(Lectura(Clase.particula, p, detalle: 'pregunta'));
    if (v.interrogativos.contains(p)) l.add(Lectura(Clase.interrogativo, p));
    if (v.pronombres.contains(p)) l.add(Lectura(Clase.pronombre, p));
    if (v.sustantivos.contains(p)) l.add(Lectura(Clase.sustantivo, p));
    if (p.length > r._plural.length && p.endsWith(r._plural)) {
      final raiz = p.substring(0, p.length - r._plural.length);
      if (v.sustantivos.contains(raiz)) {
        l.add(Lectura(Clase.sustantivo, p,
            plural: true, detalle: '$raiz + -${r._plural}'));
      }
    }
    final n = leerCantidad(p, v.cifras, r._separador, r._base);
    if (n != null) {
      l.add(Lectura(Clase.numero, p, valor: n, detalle: '$n en base ${r._base}'));
    }
    for (final negado in [false, true]) {
      if (negado && !p.startsWith(r._negacion)) continue;
      final sinNeg = negado ? p.substring(r._negacion.length) : p;
      for (final (tiempo, sufijo) in [
        ('pasado', r._pasado),
        ('futuro', r._futuro),
        ('presente', ''),
      ]) {
        if (!sinNeg.endsWith(sufijo)) continue;
        final raiz = sinNeg.substring(0, sinNeg.length - sufijo.length);
        if (v.verbos.contains(raiz)) {
          l.add(Lectura(Clase.verbo, p,
              detalle: '$raiz, $tiempo${negado ? ', negado' : ''}'));
        }
      }
    }
    return l;
  }

  bool _tiene(List<Lectura> l, Clase c) => l.any((x) => x.clase == c);
  bool _solo(List<Lectura> l, Clase c) => l.every((x) => x.clase == c);

  ResultadoValidacion ejecutar() {
    final ps = palabras(frase);
    if (ps.isEmpty) return _rechazo('la frase está vacía');

    final t = <List<Lectura>>[];
    for (final p in ps) {
      final l = _leer(p);
      if (l.isEmpty) return _rechazo('«$p» no es una palabra Kethari conocida');
      traza.add(l.join(' | '));
      t.add(l);
    }

    // "Las preguntas terminan con la partícula ka."
    var fin = t.length;
    final pregunta = _tiene(t.last, Clase.particula);
    if (pregunta) fin--;
    for (var i = 0; i < fin; i++) {
      if (_solo(t[i], Clase.particula)) {
        return _rechazo('«${ps[i]}» solo puede ir al final de la pregunta');
      }
    }

    // "Si llevan una palabra interrogativa, esa palabra va al principio."
    var inicio = 0;
    final conInterrogativo = fin > 0 && _tiene(t.first, Clase.interrogativo);
    if (conInterrogativo) inicio = 1;
    for (var i = inicio; i < fin; i++) {
      if (_solo(t[i], Clase.interrogativo)) {
        return _rechazo('la palabra interrogativa «${ps[i]}» debe ir al '
            'principio');
      }
    }
    if (conInterrogativo && !pregunta) {
      return _rechazo('una pregunta con «${ps.first}» debe terminar en '
          '«${r._ka}»');
    }

    // Orden sujeto, objeto, verbo: el verbo va al final.
    if (fin - 1 < inicio || !_tiene(t[fin - 1], Clase.verbo)) {
      return _rechazo('falta el verbo al final (orden sujeto, objeto, verbo)');
    }
    for (var i = inicio; i < fin - 1; i++) {
      if (_solo(t[i], Clase.verbo)) {
        return _rechazo('«${ps[i]}» es un verbo: solo puede haber uno, y va '
            'al final');
      }
    }

    // Sujeto y objeto.
    final medio = t.sublist(inicio, fin - 1);
    final minimo = conInterrogativo ? 0 : 1;
    if (!_cubrir(medio, 0, 0, minimo)) {
      if (medio.isEmpty && minimo == 1) {
        return _rechazo('falta el sujeto: en Kethari aparece siempre');
      }
      return _rechazo(_motivoSn ??
          'las palabras antes del verbo no forman un sujeto y un objeto '
              'válidos (orden sujeto, objeto, verbo)');
    }

    traza.add('VÁLIDA: ${pregunta ? 'pregunta' : 'afirmación'}'
        '${conInterrogativo ? ' con interrogativo al principio' : ''}, '
        'verbo al final');
    return ResultadoValidacion('Kethari', frase,
        valida: true, traza: List.unmodifiable(traza));
  }

  /// ¿Se pueden leer [t] desde [i] como frases nominales (entre [minimo] y
  /// 2)? Prueba todas las lecturas (recursivo, con vuelta atrás).
  bool _cubrir(List<List<Lectura>> t, int i, int cuenta, int minimo) {
    if (i == t.length) return cuenta >= minimo && cuenta <= 2;
    if (cuenta == 2) return false;
    for (final fin in _finalesSn(t, i)) {
      if (_cubrir(t, fin, cuenta + 1, minimo)) return true;
    }
    return false;
  }

  /// Dónde puede terminar una frase nominal que empieza en [i].
  Iterable<int> _finalesSn(List<List<Lectura>> t, int i) sync* {
    if (_tiene(t[i], Clase.pronombre)) yield i + 1;
    // [PRONOMBRE poseedor] [NUMERO] SUSTANTIVO
    for (final poseedor in [false, true]) {
      if (poseedor && !_tiene(t[i], Clase.pronombre)) continue;
      final k = i + (poseedor ? 1 : 0);
      if (k >= t.length) continue;
      for (final conNumero in [false, true]) {
        final List<Lectura?> numeros = conNumero
            ? t[k].where((x) => x.clase == Clase.numero).toList()
            : [null];
        for (final numero in numeros) {
          final m = k + (conNumero ? 1 : 0);
          if (m >= t.length) continue;
          for (final s in t[m].where((x) => x.clase == Clase.sustantivo)) {
            if (numero != null) {
              // "Los sustantivos en plural llevan -esh, también con número."
              final debePlural = numero.valor != 1;
              if (s.plural != debePlural) {
                _motivoSn = debePlural
                    ? '«${s.palabra}» debe ir en plural (-${r._plural}) con '
                        'la cantidad «${numero.palabra}»'
                    : '«${s.palabra}» no lleva -${r._plural} con la cantidad '
                        '«${numero.palabra}» (uno)';
                continue;
              }
            }
            yield m + 1;
          }
        }
      }
    }
  }
}
