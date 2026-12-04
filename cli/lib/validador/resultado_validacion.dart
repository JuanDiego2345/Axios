/// Resultado del validador: si la frase se reconoce y, si no, por qué.
library;

class ResultadoValidacion {
  /// Lengua validada: `Kethari` u `Ozh`.
  final String lengua;

  final String frase;

  final bool valida;

  /// Por qué se rechazó. null si es válida.
  final String? motivo;

  /// Cómo leyó cada palabra y qué reglas comprobó (modo traza).
  final List<String> traza;

  const ResultadoValidacion(this.lengua, this.frase,
      {required this.valida, this.motivo, this.traza = const []});

  @override
  String toString() =>
      valida ? '$lengua: válida' : '$lengua: rechazada ($motivo)';
}
