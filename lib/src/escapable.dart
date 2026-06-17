/// Recriação de `Escapable` (e da supressão `~Escapable`) da stdlib do Swift.
///
/// Quase todo tipo no Swift é `Escapable`: seus valores podem "escapar" do
/// escopo onde foram criados (ser retornados, armazenados, capturados por uma
/// closure `@escaping`, sobreviver à fonte). A supressão `~Escapable` marca
/// tipos com LIFETIME ATRELADO — como `Span`/`MutableSpan` —, que NÃO podem
/// escapar do escopo da fonte que os emprestou; o compilador garante que não
/// sobrevivam ao que tomam emprestado.
///
/// O Dart não tem closures não-escapantes nem dependências de lifetime. Então
/// reproduzimos a CONSEQUÊNCIA prática: um [NonEscapable] só é válido dentro do
/// escopo do [borrowing] que o criou; se "escapar" e for usado depois, qualquer
/// acesso protegido por [ensureInScope] lança [EscapeError].
library;

/// Marcador (intenção): tipos cujos valores podem escapar livremente do escopo
/// — o comportamento padrão de praticamente tudo, como no Swift.
mixin Escapable {}

/// Erro de uso de um valor não-escapável fora do escopo em que era válido.
class EscapeError extends StateError {
  EscapeError(super.message);
}

/// Emulação de um tipo `~Escapable` (lifetime atrelado a um escopo).
///
/// Proteja todo acesso ao recurso com [ensureInScope]. Crie e use instâncias
/// através de [borrowing].
abstract base class NonEscapable {
  bool _inScope = true;

  /// Guard que deve abrir todo acesso ao recurso. Lança [EscapeError] se o valor
  /// escapou do seu escopo.
  void ensureInScope() {
    if (!_inScope) {
      throw EscapeError(
        'non-escapable value of $runtimeType used outside of its scope',
      );
    }
  }

  void _endScope() => _inScope = false;
}

/// Cria um empréstimo com lifetime: executa [body] com [value] e, ao final,
/// encerra o escopo de [value] — emulando o `borrowing` do Swift.
///
/// Retornar/guardar o próprio [value] para fora de [body] compila, mas qualquer
/// uso posterior falha com [EscapeError] — exatamente a CONSEQUÊNCIA prática de
/// `~Escapable`.
///
/// ```dart
/// final class Span extends NonEscapable {
///   Span(this._data);
///   final List<int> _data;
///   int sum() { ensureInScope(); return _data.fold(0, (a, b) => a + b); }
/// }
///
/// late Span fugitiva;
/// borrowing(Span([1, 2, 3]), (s) => fugitiva = s);
/// fugitiva.sum(); // lança EscapeError
/// ```
R borrowing<T extends NonEscapable, R>(T value, R Function(T value) body) {
  try {
    return body(value);
  } finally {
    value._endScope();
  }
}
