/// Recriação fiel de `CaseIterable` da stdlib do Swift.
///
/// ```swift
/// protocol CaseIterable {
///   static var allCases: AllCases { get }  // AllCases.Element == Self
/// }
/// ```
/// Tipos que expõem a coleção de TODOS os seus casos via `allCases` —
/// tipicamente `enum`s sem valores associados.
///
/// Fidelidade em Dart: todo `enum` já ganha um `values` estático, que É o
/// `allCases` do Swift. Este mixin permite (a) declarar a conformidade e (b)
/// expor `allCases` por instância — o Dart não exige membros estáticos em
/// interfaces, então a forma de instância é a enforçável. Para enums, o `values`
/// nativo continua sendo o atalho.
///
/// ```dart
/// enum Direction with CaseIterable<Direction> {
///   north, south, east, west;
///   @override
///   Iterable<Direction> get allCases => values;
/// }
/// ```
mixin CaseIterable<Self> {
  /// Equivalente a `static var allCases` — todos os casos do tipo.
  Iterable<Self> get allCases;
}

/// Recriação fiel de `RawRepresentable` da stdlib do Swift.
///
/// ```swift
/// protocol RawRepresentable {
///   associatedtype RawValue
///   init?(rawValue: RawValue)
///   var rawValue: RawValue { get }
/// }
/// ```
/// Um tipo lastreado por um valor bruto — como `enum Suit: String`. [rawValue] dá
/// o valor de apoio; o `init?(rawValue:)` falível (reificado como
/// [RawRepresentableFactory]) reconstrói o tipo a partir dele.
///
/// Lei do round-trip: `T(rawValue: x.rawValue) == x`. No Swift, quando `RawValue`
/// é `Equatable`/`Hashable`, o tipo herda `Equatable`/`Hashable` de graça; aqui
/// você obtém o mesmo conformando também a `Equatable`/`Hashable` deste package
/// com base no [rawValue].
///
/// ```dart
/// enum Suit with RawRepresentable<String> {
///   hearts('♥'), diamonds('♦'), clubs('♣'), spades('♠');
///   const Suit(this.rawValue);
///   @override
///   final String rawValue;
/// }
/// ```
mixin RawRepresentable<RawValue> {
  /// Equivalente a `var rawValue: RawValue`.
  RawValue get rawValue;
}

/// O `init?(rawValue:)` de um [RawRepresentable], reificado como um
/// objeto-fábrica invocável: `factory(raw)` devolve o valor ou `null`.
abstract interface class RawRepresentableFactory<T extends RawRepresentable<R>, R> {
  /// Equivalente a `T(rawValue:)` — devolve `null` se [rawValue] não
  /// corresponder a nenhum caso.
  T? call(R rawValue);
}
