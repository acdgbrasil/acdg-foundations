/// Recriação de `Hasher` da stdlib do Swift.
///
/// No Swift, `Hasher` é o acumulador usado por `func hash(into:)`: você alimenta
/// os componentes relevantes com `combine(_:)` e a coleção chama `finalize()`
/// para obter o hash final.
///
/// Diferença consciente: o `Hasher` do Swift usa uma semente aleatória por
/// execução (SipHash), então os valores variam entre processos. Aqui usamos uma
/// combinação DETERMINÍSTICA (algoritmo de Jenkins — o mesmo de `Object.hash` do
/// Dart): melhor para testes e para o ecossistema Dart, sem abrir mão de boa
/// distribuição nem da sensibilidade à ordem dos componentes.
final class Hasher {
  int _state = 0;

  /// Equivalente a `hasher.combine(value)` do Swift. A ORDEM importa.
  void combine(Object? value) {
    _state = _mix(_state, value?.hashCode ?? 0);
  }

  /// Conveniência: alimenta vários componentes, na ordem dada.
  void combineAll(Iterable<Object?> values) {
    for (final value in values) {
      combine(value);
    }
  }

  /// Equivalente a `hasher.finalize()` do Swift.
  int finalize() => _finish(_state);

  static int _mix(int hash, int value) {
    hash = 0x1fffffff & (hash + value);
    hash = 0x1fffffff & (hash + ((0x0007ffff & hash) << 10));
    return hash ^ (hash >> 6);
  }

  static int _finish(int hash) {
    hash = 0x1fffffff & (hash + ((0x03ffffff & hash) << 3));
    hash = hash ^ (hash >> 11);
    return 0x1fffffff & (hash + ((0x00003fff & hash) << 15));
  }
}
