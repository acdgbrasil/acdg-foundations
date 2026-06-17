/// Recriação fiel de `CodingKey` da stdlib do Swift.
///
/// ```swift
/// protocol CodingKey: CustomStringConvertible, CustomDebugStringConvertible {
///   var stringValue: String { get }
///   init?(stringValue: String)
///   var intValue: Int? { get }
///   init?(intValue: Int)
/// }
/// ```
/// Uma chave usada para encode/decode em containers keyed. O caso mais comum é
/// um `enum CodingKeys` — em Dart, um `enum` que implementa [CodingKey] (com um
/// campo para mapear nomes customizados, como `full_name`) ou que aplica
/// [CodingKeyEnum] (usando o próprio `name`).
abstract interface class CodingKey {
  /// Equivalente a `var stringValue: String`.
  String get stringValue;

  /// Equivalente a `var intValue: Int?` — `null` para chaves textuais.
  int? get intValue;
}

/// Uma [CodingKey] textual simples — o caso default.
final class StringCodingKey implements CodingKey {
  const StringCodingKey(this.stringValue);

  @override
  final String stringValue;

  @override
  int? get intValue => null;

  @override
  bool operator ==(Object other) =>
      other is StringCodingKey && other.stringValue == stringValue;

  @override
  int get hashCode => stringValue.hashCode;

  @override
  String toString() => 'CodingKeys(stringValue: "$stringValue")';
}

/// Uma [CodingKey] indexada — usada por containers unkeyed (posições de array).
final class IntCodingKey implements CodingKey {
  const IntCodingKey(this._value);

  final int _value;

  @override
  String get stringValue => 'Index $_value';

  @override
  int? get intValue => _value;

  @override
  bool operator ==(Object other) =>
      other is IntCodingKey && other._value == _value;

  @override
  int get hashCode => _value.hashCode;

  @override
  String toString() => 'CodingKeys(intValue: $_value)';
}

/// Conveniência para usar um `enum` como `CodingKeys` baseado no `name`:
///
/// ```dart
/// enum UserKeys with CodingKeyEnum { id, name }
/// // stringValue == name; intValue == null
/// ```
/// Para mapear nomes customizados (ex.: `full_name`), implemente [CodingKey]
/// diretamente com um campo, em vez de usar este mixin.
mixin CodingKeyEnum on Enum implements CodingKey {
  @override
  String get stringValue => name;

  @override
  int? get intValue => null;
}

/// Recriação de `CodingKeyRepresentable` da stdlib do Swift.
///
/// ```swift
/// protocol CodingKeyRepresentable {
///   var codingKey: CodingKey { get }
///   init?<T: CodingKey>(codingKey: T)
/// }
/// ```
/// Tipos que podem servir de chave em dicionários codificados como objetos JSON
/// (em vez de pares). Expõe sua [codingKey]; a reconstrução (`init?(codingKey:)`)
/// fica a cargo de uma fábrica do tipo, já que o Dart não exige construtores em
/// interfaces.
abstract interface class CodingKeyRepresentable {
  /// Equivalente a `var codingKey: CodingKey`.
  CodingKey get codingKey;
}

/// Recriação fiel de `CodingUserInfoKey` da stdlib do Swift — uma chave para o
/// dicionário `userInfo` que contextualiza encode/decode.
final class CodingUserInfoKey {
  const CodingUserInfoKey(this.rawValue);

  /// Equivalente a `var rawValue: String`.
  final String rawValue;

  @override
  bool operator ==(Object other) =>
      other is CodingUserInfoKey && other.rawValue == rawValue;

  @override
  int get hashCode => rawValue.hashCode;

  @override
  String toString() => 'CodingUserInfoKey(rawValue: "$rawValue")';
}
