import 'hasher.dart';

/// Erro lançado ao forçar o desempacotamento de um [Optional] vazio — o
/// equivalente em Dart ao trap de `nil!` no Swift.
class OptionalUnwrapError extends Error {
  @override
  String toString() =>
      'Fatal error: Unexpectedly found nil while unwrapping an Optional value';
}

/// Recriação fiel de `Optional<Wrapped>` da stdlib do Swift.
///
/// ```swift
/// @frozen enum Optional<Wrapped> {
///   case none
///   case some(Wrapped)
/// }
/// ```
/// O Dart já tem `T?`/`null`, mas o `Optional` do Swift é um TIPO explícito com
/// API rica (`map`, `flatMap`, `??`, force-unwrap com trap, pattern matching).
/// Reproduzimos a INTENÇÃO (modelar a ausência como um caso de primeira classe)
/// e a CONSEQUÊNCIA (a mesma API e os mesmos efeitos práticos).
///
/// É uma `sealed class` com exatamente dois casos — [Some] e [None] — então um
/// `switch` exaustivo funciona como o pattern matching do Swift.
///
/// ```dart
/// final Optional<int> x = Optional.some(21);
/// print(x.map((v) => v * 2).or(0)); // 42
/// print(Optional<int>.none().or(-1)); // -1
/// ```
sealed class Optional<Wrapped> {
  const Optional();

  /// `Optional.some(value)`.
  const factory Optional.some(Wrapped value) = Some<Wrapped>;

  /// `Optional.none` / `nil`.
  const factory Optional.none() = None<Wrapped>;

  /// Ponte com o mundo nullable do Dart: `null` → [None], senão [Some].
  factory Optional.from(Wrapped? value) =>
      value == null ? None<Wrapped>() : Some<Wrapped>(value);

  /// `true` no caso `.some`.
  bool get isSome => this is Some<Wrapped>;

  /// `true` no caso `.none`.
  bool get isNone => this is None<Wrapped>;

  /// Force-unwrap — equivalente ao `!` do Swift. Lança [OptionalUnwrapError] se
  /// for [None].
  Wrapped get unwrapped => switch (this) {
        Some(:final value) => value,
        None() => throw OptionalUnwrapError(),
      };

  /// Equivalente a `unsafelyUnwrapped` do Swift. Em Swift pula a checagem de
  /// nil (comportamento indefinido se vazio); como o Dart não permite UB, aqui
  /// é um alias seguro de [unwrapped].
  Wrapped get unsafelyUnwrapped => unwrapped;

  /// Ponte de volta para `Wrapped?` do Dart.
  Wrapped? get toNullable => switch (this) {
        Some(:final value) => value,
        None() => null,
      };

  /// `map` do Swift: transforma o valor contido preservando o caso.
  Optional<U> map<U>(U Function(Wrapped value) transform) => switch (this) {
        Some(:final value) => Some<U>(transform(value)),
        None() => None<U>(),
      };

  /// `flatMap` do Swift: encadeia operações que já devolvem um [Optional].
  Optional<U> flatMap<U>(Optional<U> Function(Wrapped value) transform) =>
      switch (this) {
        Some(:final value) => transform(value),
        None() => None<U>(),
      };

  /// Equivalente a `optional ?? defaultValue` (coalescência eager).
  Wrapped or(Wrapped defaultValue) => switch (this) {
        Some(:final value) => value,
        None() => defaultValue,
      };

  /// Versão lazy de [or]: o default só é computado se necessário.
  Wrapped orElse(Wrapped Function() defaultValue) => switch (this) {
        Some(:final value) => value,
        None() => defaultValue(),
      };

  /// Pattern matching explícito sobre os dois casos — o `switch` do Swift.
  R match<R>({
    required R Function(Wrapped value) some,
    required R Function() none,
  }) =>
      switch (this) {
        Some(:final value) => some(value),
        None() => none(),
      };

  /// Equivalente a `optional?.metodo()` para efeitos colaterais: executa [action]
  /// apenas no caso [Some].
  void ifSome(void Function(Wrapped value) action) {
    if (this case Some(:final value)) action(value);
  }
}

/// Caso `.some(Wrapped)`.
final class Some<Wrapped> extends Optional<Wrapped> {
  const Some(this.value);

  /// O valor contido.
  final Wrapped value;

  @override
  bool operator ==(Object other) =>
      other is Some<Wrapped> && other.value == value;

  @override
  int get hashCode => (Hasher()
        ..combine('some')
        ..combine(value))
      .finalize();

  @override
  String toString() => 'Optional.some($value)';
}

/// Caso `.none`.
final class None<Wrapped> extends Optional<Wrapped> {
  const None();

  @override
  bool operator ==(Object other) => other is None<Wrapped>;

  @override
  int get hashCode => (Hasher()..combine('none')).finalize();

  @override
  String toString() => 'Optional.none';
}
