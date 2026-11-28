import 'package:cli/bd.dart';
import 'package:cli/validador.dart';
import 'package:test/test.dart';

// Validador de Kethari y Ozh (bitácora V-01 a V-03). Usa el vocabulario de
// la BD con el manual y la semana 2 cargados, como el programa.
void main() {
  late ValidadorKethari kethari;
  late ValidadorOzh ozh;

  setUp(() {
    final db = abrirBd(':memory:');
    final repo = LexicoRepo(db);
    repo.cargarLexico('datos/lexico_inicial.csv', fecha: '2026-11-17');
    repo.cargarAxios('datos/senales_semana2.txt', fecha: '2026-11-23');
    kethari = ValidadorKethari(VocabularioBd(db, LenguaValidada.kethari));
    ozh = ValidadorOzh(VocabularioBd(db, LenguaValidada.ozh));
  });

  void valida(ResultadoValidacion r) =>
      expect(r.valida, isTrue, reason: '${r.frase}: ${r.motivo}');

  void rechaza(ResultadoValidacion r, String motivo) {
    expect(r.valida, isFalse, reason: '"${r.frase}" debía rechazarse');
    expect(r.motivo, contains(motivo));
  }

  group('Kethari: las 10 señales del registro son válidas', () {
    for (final s in [
      'anir ombraesh salok',
      'anul parn thal',
      'ra-sel kumesh vinok',
      'anir ulesh nukorok',
      'kom ulesh vinime ka',
      'sem ombra salok ka',
      'anul ti-vo lunesh tepime',
      'iresh tekaesh nuthal',
      'ir yorr mi ka',
      'anir mok-ra sorinesh korok',
    ]) {
      test(s, () => valida(kethari.validar(s)));
    }
  });

  group('Kethari: rechaza frases que no cumplen el manual', () {
    test('palabra desconocida', () {
      rechaza(kethari.validar('anir xyz thal'), '«xyz»');
    });
    test('cifra que Kethari no tiene (seis)', () {
      rechaza(kethari.validar('sab kumesh vinok'), '«sab»');
    });
    test('verbo que no va al final', () {
      rechaza(kethari.validar('vinime ulesh'), 'verbo');
    });
    test('dos verbos', () {
      rechaza(kethari.validar('anir dahl thal thal'), 'verbo');
    });
    test('interrogativo que no va al principio', () {
      rechaza(kethari.validar('ulesh kom vinime ka'), 'principio');
    });
    test('pregunta con interrogativo sin ka', () {
      rechaza(kethari.validar('kom ulesh vinime'), 'ka');
    });
    test('ka en medio de la frase', () {
      rechaza(kethari.validar('ulesh ka vinime'), 'final');
    });
    test('sin sujeto', () {
      rechaza(kethari.validar('vinok'), 'sujeto');
    });
    test('número mayor que uno sin plural', () {
      rechaza(kethari.validar('ra-sel kum vinok'), 'plural');
    });
    test('número uno con plural', () {
      rechaza(kethari.validar('ti kumesh vinok'), 'no lleva');
    });
    test('cero a la izquierda en una cantidad', () {
      rechaza(kethari.validar('vo-ra kumesh vinok'), '«vo-ra»');
    });
  });

  group('Ozh: las 10 señales del registro son válidas', () {
    for (final s in [
      'ʔoka dra zi ʔenka vesh',
      'lom tho oruvi ilu',
      'venu sur tho ois-ulo gor',
      'ne ʔim zi ʔenka gor',
      'ʔasur mar shavi wem',
      'ne tal mar shavi',
      'bo mar ʔen sab drüm',
      'ʔoka kesh zi oruvi thüm ʔenka',
      'ʔanem tho shavi wis',
      'ne lom tho oruvi ilu',
    ]) {
      test(s, () => valida(ozh.validar(s)));
    }
  });

  group('Ozh: rechaza frases que no cumplen el manual', () {
    test('sin partícula después del verbo', () {
      rechaza(ozh.validar('lom oruvi ilu'), 'partícula');
    });
    test('partícula que no va justo después del verbo', () {
      rechaza(ozh.validar('lom oruvi tho ilu'), 'partícula');
    });
    test('negación antes del tiempo', () {
      rechaza(ozh.validar('ne ʔoka lom tho oruvi'), 'principio');
    });
    test('interrogativo sin ʔa- en el verbo', () {
      rechaza(ozh.validar('sur mar shavi wem'), 'ʔa-');
    });
    test('interrogativo que no va al final', () {
      rechaza(ozh.validar('ʔasur mar wem shavi'), 'final');
    });
    test('sin sujeto', () {
      rechaza(ozh.validar('lom tho'), 'sujeto');
    });
    test('verbo que no va primero', () {
      rechaza(ozh.validar('oruvi lom tho ilu'), 'verbo');
    });
    test('palabra Kethari en una frase Ozh', () {
      rechaza(ozh.validar('lom tho oruvi parn'), '«parn»');
    });
  });

  group('usa el vocabulario vigente de la BD', () {
    test('teka sigue siendo Kethari tras la corrección (sustantivo)', () {
      valida(kethari.validar('iresh teka thal'));
    });

    test('la traza dice cómo leyó cada palabra', () {
      final r = kethari.validar('ra-sel kumesh vinok');
      expect(r.traza.first, contains('15 en base 6'));
      expect(r.traza.last, startsWith('VÁLIDA'));
    });
  });
}
