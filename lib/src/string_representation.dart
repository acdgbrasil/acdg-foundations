/// Recriação fiel de `CustomStringConvertible` da stdlib do Swift.
///
/// ```swift
/// protocol CustomStringConvertible { var description: String { get } }
/// ```
/// Fornece a representação textual "para humanos" usada por `print`, por
/// `String(describing:)` e pela interpolação de strings. Em Dart esse papel é do
/// `toString()`; então implemente [description] e o `toString()` passa a
/// delegá-lo — exatamente o mesmo efeito prático.
///
/// ```dart
/// final class Point with CustomStringConvertible {
///   const Point(this.x, this.y);
///   final int x;
///   final int y;
///   @override
///   String get description => '$x,$y';
/// }
/// ```
mixin CustomStringConvertible {
  /// Equivalente a `var description: String`.
  String get description;

  @override
  String toString() => description;
}

/// Recriação fiel de `CustomDebugStringConvertible` da stdlib do Swift.
///
/// ```swift
/// protocol CustomDebugStringConvertible { var debugDescription: String { get } }
/// ```
/// Representação textual "para depuração" usada por `String(reflecting:)`,
/// `debugPrint` e pelo depurador. O Dart não tem um `toString` de debug separado;
/// use [reflecting] para obtê-la com o mesmo critério de escolha do Swift.
mixin CustomDebugStringConvertible {
  /// Equivalente a `var debugDescription: String`.
  String get debugDescription;
}

/// Recriação fiel de `LosslessStringConvertible` da stdlib do Swift.
///
/// ```swift
/// protocol LosslessStringConvertible: CustomStringConvertible {
///   init?(_ description: String)
/// }
/// ```
/// Refina `CustomStringConvertible` com a garantia de que a `description`
/// preserva TODO o valor — logo, ele pode ser reconstruído a partir dela. Lei do
/// round-trip: `T(x.description) == x`.
///
/// O `init?(_:)` falível é reificado como [LosslessStringFactory], já que o Dart
/// não permite exigir construtores numa interface.
mixin LosslessStringConvertible on CustomStringConvertible {}

/// O `init?(_ description:)` de um [LosslessStringConvertible], reificado como um
/// objeto-fábrica invocável: `factory(texto)` devolve o valor ou `null`.
abstract interface class LosslessStringFactory<T extends LosslessStringConvertible> {
  /// Equivalente a `T(description)` — devolve `null` se [description] for inválida.
  T? call(String description);
}

/// Equivalente a `String(describing:)` do Swift.
///
/// Prioriza [CustomStringConvertible.description]; na ausência dela, usa
/// [CustomDebugStringConvertible.debugDescription]; e por fim o `toString()`.
String describing(Object? value) => switch (value) {
      CustomStringConvertible(:final description) => description,
      CustomDebugStringConvertible(:final debugDescription) => debugDescription,
      _ => '$value',
    };

/// Equivalente a `String(reflecting:)` do Swift.
///
/// Prioriza [CustomDebugStringConvertible.debugDescription]; na ausência dela,
/// usa [CustomStringConvertible.description]; e por fim o `toString()`.
String reflecting(Object? value) => switch (value) {
      CustomDebugStringConvertible(:final debugDescription) => debugDescription,
      CustomStringConvertible(:final description) => description,
      _ => '$value',
    };
