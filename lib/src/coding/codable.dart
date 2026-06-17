import 'coding_key.dart';

/// Recriação fiel de `Encodable` da stdlib do Swift.
///
/// ```swift
/// protocol Encodable { func encode(to encoder: Encoder) throws }
/// ```
/// Um tipo que sabe se codificar para uma representação externa. Implemente
/// [encode], pegando um container do [encoder] e escrevendo seus campos. (No
/// Swift o método é `throws`; em Dart usamos exceções nativas — lance
/// [EncodingError] quando necessário.)
abstract interface class Encodable {
  /// Equivalente a `func encode(to encoder: Encoder)`.
  void encode(Encoder encoder);
}

/// Recriação fiel de `Decodable` da stdlib do Swift.
///
/// ```swift
/// protocol Decodable { init(from decoder: Decoder) throws }
/// ```
/// Como o Dart não permite exigir construtores em interfaces, o `init(from:)` é
/// REIFICADO: um `Decodable<T>` é a fábrica que constrói um `T` a partir de um
/// [Decoder]. Por convenção, exponha-a como `static const decoder` no tipo.
abstract interface class Decodable<T> {
  /// Equivalente a `init(from decoder: Decoder)`.
  T decode(Decoder decoder);
}

/// Recriação de `Codable` da stdlib do Swift.
///
/// ```swift
/// typealias Codable = Encodable & Decodable
/// ```
/// Em Dart, [Encodable] é um protocolo de instância e [Decodable] é uma fábrica,
/// então um tipo "Codable" implementa [Encodable] e fornece uma fábrica
/// `Decodable<Self>` (convencionalmente `static const decoder`).
abstract interface class Codable implements Encodable {}

/// Recriação fiel de `Encoder` da stdlib do Swift.
///
/// ```swift
/// protocol Encoder {
///   var codingPath: [CodingKey] { get }
///   var userInfo: [CodingUserInfoKey: Any] { get }
///   func container<Key>(keyedBy: Key.Type) -> KeyedEncodingContainer<Key>
///   func unkeyedContainer() -> UnkeyedEncodingContainer
///   func singleValueContainer() -> SingleValueEncodingContainer
/// }
/// ```
abstract interface class Encoder {
  /// Caminho de chaves até este ponto da codificação.
  List<CodingKey> get codingPath;

  /// Contexto definido pelo usuário (`var userInfo`).
  Map<CodingUserInfoKey, Object?> get userInfo;

  /// `func container<Key>(keyedBy:)` — o tipo da chave vem do parâmetro `K`.
  KeyedEncodingContainer<K> container<K extends CodingKey>();

  /// `func unkeyedContainer()`.
  UnkeyedEncodingContainer unkeyedContainer();

  /// `func singleValueContainer()`.
  SingleValueEncodingContainer singleValueContainer();
}

/// Recriação fiel de `Decoder` da stdlib do Swift.
abstract interface class Decoder {
  /// Caminho de chaves até este ponto da decodificação.
  List<CodingKey> get codingPath;

  /// Contexto definido pelo usuário (`var userInfo`).
  Map<CodingUserInfoKey, Object?> get userInfo;

  /// `func container<Key>(keyedBy:)`.
  KeyedDecodingContainer<K> container<K extends CodingKey>();

  /// `func unkeyedContainer()`.
  UnkeyedDecodingContainer unkeyedContainer();

  /// `func singleValueContainer()`.
  SingleValueDecodingContainer singleValueContainer();
}

// === Encoding containers ===================================================

/// Recriação fiel de `KeyedEncodingContainerProtocol` da stdlib do Swift.
///
/// Como o Dart não tem overload por tipo, o `encode(_:forKey:)` para cada
/// primitivo do Swift vira um único [encode] que aceita primitivos JSON (`int`,
/// `double`, `String`, `bool`, `null`) ou um [Encodable].
abstract interface class KeyedEncodingContainerProtocol<K extends CodingKey> {
  /// Caminho de chaves deste container.
  List<CodingKey> get codingPath;

  /// `encodeNil(forKey:)`.
  void encodeNil({required K forKey});

  /// `encode(_:forKey:)` para primitivos JSON ou [Encodable].
  void encode(Object? value, {required K forKey});

  /// `encodeIfPresent(_:forKey:)` — não escreve nada se [value] for `null`.
  void encodeIfPresent(Object? value, {required K forKey});

  /// `nestedContainer(keyedBy:forKey:)`.
  KeyedEncodingContainer<NK> nestedContainer<NK extends CodingKey>({
    required K forKey,
  });

  /// `nestedUnkeyedContainer(forKey:)`.
  UnkeyedEncodingContainer nestedUnkeyedContainer({required K forKey});
}

/// Recriação fiel de `KeyedEncodingContainer` — o "box" type-erased que o Swift
/// devolve de `container(keyedBy:)`, encapsulando um
/// [KeyedEncodingContainerProtocol].
final class KeyedEncodingContainer<K extends CodingKey>
    implements KeyedEncodingContainerProtocol<K> {
  const KeyedEncodingContainer(this._base);

  final KeyedEncodingContainerProtocol<K> _base;

  @override
  List<CodingKey> get codingPath => _base.codingPath;

  @override
  void encodeNil({required K forKey}) => _base.encodeNil(forKey: forKey);

  @override
  void encode(Object? value, {required K forKey}) =>
      _base.encode(value, forKey: forKey);

  @override
  void encodeIfPresent(Object? value, {required K forKey}) =>
      _base.encodeIfPresent(value, forKey: forKey);

  @override
  KeyedEncodingContainer<NK> nestedContainer<NK extends CodingKey>({
    required K forKey,
  }) =>
      _base.nestedContainer<NK>(forKey: forKey);

  @override
  UnkeyedEncodingContainer nestedUnkeyedContainer({required K forKey}) =>
      _base.nestedUnkeyedContainer(forKey: forKey);
}

/// Recriação fiel de `UnkeyedEncodingContainer` da stdlib do Swift — sequência
/// ordenada de valores (um array JSON).
abstract interface class UnkeyedEncodingContainer {
  /// Caminho de chaves deste container.
  List<CodingKey> get codingPath;

  /// Número de elementos já codificados.
  int get count;

  /// `encodeNil()`.
  void encodeNil();

  /// `encode(_:)` para primitivos JSON ou [Encodable].
  void encode(Object? value);

  /// `nestedContainer(keyedBy:)`.
  KeyedEncodingContainer<NK> nestedContainer<NK extends CodingKey>();

  /// `nestedUnkeyedContainer()`.
  UnkeyedEncodingContainer nestedUnkeyedContainer();
}

/// Recriação fiel de `SingleValueEncodingContainer` da stdlib do Swift — um
/// único valor sem chave (ex.: um wrapper que codifica como seu `rawValue`).
abstract interface class SingleValueEncodingContainer {
  /// Caminho de chaves deste container.
  List<CodingKey> get codingPath;

  /// `encodeNil()`.
  void encodeNil();

  /// `encode(_:)` para primitivos JSON ou [Encodable].
  void encode(Object? value);
}

// === Decoding containers ===================================================

/// Recriação fiel de `KeyedDecodingContainerProtocol` da stdlib do Swift.
///
/// Primitivos viram métodos tipados (`decodeInt`/`decodeString`/...); tipos
/// [Decodable] customizados usam o genérico [decode], recebendo a fábrica
/// `Decodable<T>` no lugar do `T.self` do Swift.
abstract interface class KeyedDecodingContainerProtocol<K extends CodingKey> {
  /// Caminho de chaves deste container.
  List<CodingKey> get codingPath;

  /// Todas as chaves presentes. Diferente do Swift (`[Key]`), devolvemos
  /// [CodingKey] genéricas, pois o Dart não pode reconstruir o `K` concreto sem
  /// uma fábrica de chaves.
  List<CodingKey> get allKeys;

  /// `contains(_:)`.
  bool contains(K key);

  /// `decodeNil(forKey:)` — `true` se o valor da chave for nulo.
  bool decodeNil({required K forKey});

  /// `decode(Bool.self, forKey:)`.
  bool decodeBool({required K forKey});

  /// `decode(Int.self, forKey:)`.
  int decodeInt({required K forKey});

  /// `decode(Double.self, forKey:)`.
  double decodeDouble({required K forKey});

  /// `decode(String.self, forKey:)`.
  String decodeString({required K forKey});

  /// `decode(T.self, forKey:)` — `type` faz o papel do `T.self`.
  T decode<T>(Decodable<T> type, {required K forKey});

  /// `decodeIfPresent(T.self, forKey:)`.
  T? decodeIfPresent<T>(Decodable<T> type, {required K forKey});

  /// `decodeIfPresent(String.self, forKey:)`.
  String? decodeStringIfPresent({required K forKey});

  /// `decodeIfPresent(Int.self, forKey:)`.
  int? decodeIntIfPresent({required K forKey});

  /// `nestedContainer(keyedBy:forKey:)`.
  KeyedDecodingContainer<NK> nestedContainer<NK extends CodingKey>({
    required K forKey,
  });

  /// `nestedUnkeyedContainer(forKey:)`.
  UnkeyedDecodingContainer nestedUnkeyedContainer({required K forKey});
}

/// Recriação fiel de `KeyedDecodingContainer` — o "box" type-erased que o Swift
/// devolve de `container(keyedBy:)`.
final class KeyedDecodingContainer<K extends CodingKey>
    implements KeyedDecodingContainerProtocol<K> {
  const KeyedDecodingContainer(this._base);

  final KeyedDecodingContainerProtocol<K> _base;

  @override
  List<CodingKey> get codingPath => _base.codingPath;

  @override
  List<CodingKey> get allKeys => _base.allKeys;

  @override
  bool contains(K key) => _base.contains(key);

  @override
  bool decodeNil({required K forKey}) => _base.decodeNil(forKey: forKey);

  @override
  bool decodeBool({required K forKey}) => _base.decodeBool(forKey: forKey);

  @override
  int decodeInt({required K forKey}) => _base.decodeInt(forKey: forKey);

  @override
  double decodeDouble({required K forKey}) => _base.decodeDouble(forKey: forKey);

  @override
  String decodeString({required K forKey}) => _base.decodeString(forKey: forKey);

  @override
  T decode<T>(Decodable<T> type, {required K forKey}) =>
      _base.decode<T>(type, forKey: forKey);

  @override
  T? decodeIfPresent<T>(Decodable<T> type, {required K forKey}) =>
      _base.decodeIfPresent<T>(type, forKey: forKey);

  @override
  String? decodeStringIfPresent({required K forKey}) =>
      _base.decodeStringIfPresent(forKey: forKey);

  @override
  int? decodeIntIfPresent({required K forKey}) =>
      _base.decodeIntIfPresent(forKey: forKey);

  @override
  KeyedDecodingContainer<NK> nestedContainer<NK extends CodingKey>({
    required K forKey,
  }) =>
      _base.nestedContainer<NK>(forKey: forKey);

  @override
  UnkeyedDecodingContainer nestedUnkeyedContainer({required K forKey}) =>
      _base.nestedUnkeyedContainer(forKey: forKey);
}

/// Recriação fiel de `UnkeyedDecodingContainer` da stdlib do Swift.
abstract interface class UnkeyedDecodingContainer {
  /// Caminho de chaves deste container.
  List<CodingKey> get codingPath;

  /// Quantidade de elementos, se conhecida (`var count: Int?`).
  int? get count;

  /// `var isAtEnd: Bool`.
  bool get isAtEnd;

  /// `var currentIndex: Int`.
  int get currentIndex;

  /// `decodeNil()` — consome e retorna `true` se o próximo valor for nulo.
  bool decodeNil();

  /// `decode(Bool.self)`.
  bool decodeBool();

  /// `decode(Int.self)`.
  int decodeInt();

  /// `decode(Double.self)`.
  double decodeDouble();

  /// `decode(String.self)`.
  String decodeString();

  /// `decode(T.self)`.
  T decode<T>(Decodable<T> type);

  /// `nestedContainer(keyedBy:)`.
  KeyedDecodingContainer<NK> nestedContainer<NK extends CodingKey>();

  /// `nestedUnkeyedContainer()`.
  UnkeyedDecodingContainer nestedUnkeyedContainer();
}

/// Recriação fiel de `SingleValueDecodingContainer` da stdlib do Swift.
abstract interface class SingleValueDecodingContainer {
  /// Caminho de chaves deste container.
  List<CodingKey> get codingPath;

  /// `decodeNil()` — `true` se o valor for nulo.
  bool decodeNil();

  /// `decode(Bool.self)`.
  bool decodeBool();

  /// `decode(Int.self)`.
  int decodeInt();

  /// `decode(Double.self)`.
  double decodeDouble();

  /// `decode(String.self)`.
  String decodeString();

  /// `decode(T.self)`.
  T decode<T>(Decodable<T> type);
}
