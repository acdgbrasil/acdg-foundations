import 'optional.dart';

/// Recriação fiel do **Optional Binding** do Swift — as estruturas de controle
/// que vinculam condicionalmente o valor desempacotado de um [Optional] a uma
/// nova variável: `if let`, `guard let` e `switch`.
///
/// Resumo do mapeamento:
///
/// | Swift | Aqui |
/// |---|---|
/// | `if let v = opt { ... } else { ... }` | `opt.ifLet((v) => ..., orElse: () => ...)` |
/// | `if let v = opt, where(v) { ... }` | `opt.ifLet((v) => ..., where: (v) => ...)` |
/// | `guard let v = opt else { <sai> }` | `final v = opt.guardLet(orElse: () => <Never>)` |
/// | `guard let a = .., let b = .. else { return f }` | `binding((let) { final a = let(oa); final b = let(ob); ... }, orElse: () => f)` |
/// | `switch opt { case .some(let v): ...; case .none: ... }` | `switch (opt) { case Some(:final v): ...; case None(): ... }` (nativo) |

/// `if let` — vincula condicionalmente o valor desempacotado dentro do corpo.
extension OptionalIfLet<Wrapped> on Optional<Wrapped> {
  /// Equivalente a `if let value = self { then(value) } else { orElse() }`.
  ///
  /// O parâmetro opcional [where] reproduz a cláusula extra do Swift
  /// (`if let value = self, where(value)`): se o predicado falhar, é como se
  /// nada tivesse sido vinculado — o ramo [orElse] é executado.
  ///
  /// Retorna o resultado de [then] quando vinculado; senão o de [orElse], ou
  /// `null` se [orElse] for omitido (espelhando o `if let` como statement, que
  /// não produz valor no ramo ausente).
  R? ifLet<R>(
    R Function(Wrapped value) then, {
    R Function()? orElse,
    bool Function(Wrapped value)? where,
  }) {
    return switch (this) {
      Some(:final value) when where == null || where(value) => then(value),
      _ => orElse?.call(),
    };
  }
}

/// `guard let` — desempacota ou sai do escopo.
extension OptionalGuardLet<Wrapped> on Optional<Wrapped> {
  /// Equivalente a `guard let value = self else { orElse() }`.
  ///
  /// Fidelidade máxima: [orElse] retorna `Never`, então o **compilador exige**
  /// que esse ramo não retorne — ele precisa `throw`, chamar `exit`, entrar em
  /// loop infinito, etc. —, exatamente como o `else` de um `guard` no Swift é
  /// obrigado a deixar o escopo (`return`/`throw`/`break`/`continue`).
  ///
  /// Em caso de sucesso, devolve o valor desempacotado (não-opcional), que no
  /// Swift permanece vinculado pelo resto do escopo:
  ///
  /// ```dart
  /// final name = maybeName.guardLet(orElse: () => throw ArgumentError('nil'));
  /// // `name` é String (não Optional) daqui pra baixo.
  /// ```
  Wrapped guardLet({required Never Function() orElse}) {
    return switch (this) {
      Some(:final value) => value,
      None() => orElse(),
    };
  }
}

/// Sinal interno de curto-circuito disparado por [Let.call] e capturado por
/// [binding]. Privado: só o nosso próprio desempacotador o lança.
final class _BindingFailure implements Exception {
  const _BindingFailure();
}

/// Desempacotador passado para o corpo de [binding]. É invocável: `let(opt)`
/// devolve o valor desempacotado ou aborta o [binding] que o contém.
///
/// O nome `let` no corpo do [binding] faz `let(opt)` ler quase como o
/// `let value = opt` do Swift.
final class Let {
  const Let._();

  /// `guard let value = opt else { <aborta o escopo> }`.
  Wrapped call<Wrapped>(Optional<Wrapped> opt) {
    return switch (opt) {
      Some(:final value) => value,
      None() => throw const _BindingFailure(),
    };
  }
}

/// Escopo que encadeia vários `guard let`/`if let` com retorno de fallback —
/// o equivalente às vinculações separadas por vírgula do Swift.
///
/// Dentro de [body], use o desempacotador `let(opt)`: se QUALQUER `opt` for
/// [None], o escopo inteiro é abortado e [binding] devolve o resultado de
/// [orElse]. Caso contrário, devolve o resultado de [body].
///
/// ```dart
/// // guard let a = optA, let b = optB else { return 0 }
/// final soma = binding<int>(
///   (let) {
///     final a = let(optA);
///     final b = let(optB); // se optA OU optB forem None, cai no orElse
///     return a + b;
///   },
///   orElse: () => 0,
/// );
/// ```
R binding<R>(
  R Function(Let let) body, {
  required R Function() orElse,
}) {
  try {
    return body(const Let._());
  } on _BindingFailure {
    return orElse();
  }
}
