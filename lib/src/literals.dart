/// Recriação do grupo "Initialization with Literals" da stdlib do Swift.
///
/// ATENÇÃO À LIMITAÇÃO FUNDAMENTAL: no Swift, estes protocolos fazem o
/// COMPILADOR converter um literal diretamente num tipo custom:
///
/// ```swift
/// struct Celsius: ExpressibleByFloatLiteral {
///   init(floatLiteral value: Double) { ... }
/// }
/// let c: Celsius = 37.5   // o literal 37.5 VIRA um Celsius
/// ```
///
/// O Dart NÃO tem conversão de literal definível pelo usuário — um `37.5` é
/// sempre `double`. Então, seguindo o mesmo padrão que usamos para `init?(...)`
/// e `init(from:)`, REIFICAMOS cada `init(...Literal:)` como uma fábrica: a
/// "consequência" preservada é poder construir o tipo a partir do literal
/// correspondente de forma uniforme.
library;

// === Default Types for Literals ============================================
// Os tipos default que o Swift usa para cada literal.

/// `typealias IntegerLiteralType = Int`.
typedef IntegerLiteralType = int;

/// `typealias FloatLiteralType = Double`.
typedef FloatLiteralType = double;

/// `typealias BooleanLiteralType = Bool`.
typedef BooleanLiteralType = bool;

/// `typealias StringLiteralType = String`.
typedef StringLiteralType = String;

/// `typealias ExtendedGraphemeClusterType` — em Swift, `Character`; aqui `String`.
typedef ExtendedGraphemeClusterType = String;

/// `typealias UnicodeScalarType` — em Swift, `Unicode.Scalar`; aqui `String`.
typedef UnicodeScalarType = String;

// === Value Literals ========================================================

/// `init(integerLiteral:)` reificado — `ExpressibleByIntegerLiteral`.
abstract interface class ExpressibleByIntegerLiteral<T> {
  /// Constrói um [T] a partir de um literal inteiro.
  T integerLiteral(IntegerLiteralType value);
}

/// `init(floatLiteral:)` reificado — `ExpressibleByFloatLiteral`.
abstract interface class ExpressibleByFloatLiteral<T> {
  /// Constrói um [T] a partir de um literal de ponto flutuante.
  T floatLiteral(FloatLiteralType value);
}

/// `init(booleanLiteral:)` reificado — `ExpressibleByBooleanLiteral`.
abstract interface class ExpressibleByBooleanLiteral<T> {
  /// Constrói um [T] a partir de um literal booleano.
  T booleanLiteral(BooleanLiteralType value);
}

/// `init(nilLiteral:)` reificado — `ExpressibleByNilLiteral`.
///
/// No Swift, é o que permite escrever `nil` para um tipo custom (o `Optional`
/// conforma a ele). Veja [Optional], que modela `nil` como o caso `None`.
abstract interface class ExpressibleByNilLiteral<T> {
  /// Constrói um [T] a partir do literal `nil`.
  T nilLiteral();
}

// === Collection Literals ===================================================

/// `init(arrayLiteral:)` reificado — `ExpressibleByArrayLiteral`.
abstract interface class ExpressibleByArrayLiteral<T, Element> {
  /// Constrói um [T] a partir de um literal de array (na ordem dada).
  T arrayLiteral(List<Element> elements);
}

/// `init(dictionaryLiteral:)` reificado — `ExpressibleByDictionaryLiteral`.
///
/// Recebe os pares ORDENADOS (como `(Key, Value)...` no Swift). Usamos
/// `List<MapEntry>` em vez de `Map` para preservar ordem e duplicatas, fiel ao
/// literal de dicionário do Swift.
abstract interface class ExpressibleByDictionaryLiteral<T, Key, Value> {
  /// Constrói um [T] a partir dos pares chave/valor de um literal de dicionário.
  T dictionaryLiteral(List<MapEntry<Key, Value>> pairs);
}

// === String Literals (hierarquia de refinamento) ===========================

/// `ExpressibleByUnicodeScalarLiteral` — a base da hierarquia de strings.
abstract interface class ExpressibleByUnicodeScalarLiteral<T> {
  /// Constrói um [T] a partir de um único scalar Unicode.
  T unicodeScalarLiteral(UnicodeScalarType value);
}

/// `ExpressibleByExtendedGraphemeClusterLiteral` — refina o scalar Unicode.
abstract interface class ExpressibleByExtendedGraphemeClusterLiteral<T>
    implements ExpressibleByUnicodeScalarLiteral<T> {
  /// Constrói um [T] a partir de um grapheme cluster (um `Character`).
  T extendedGraphemeClusterLiteral(ExtendedGraphemeClusterType value);
}

/// `ExpressibleByStringLiteral` — refina o grapheme cluster.
abstract interface class ExpressibleByStringLiteral<T>
    implements ExpressibleByExtendedGraphemeClusterLiteral<T> {
  /// Constrói um [T] a partir de um literal de string.
  T stringLiteral(StringLiteralType value);
}

/// Conveniência: implementa as conformidades inferiores da hierarquia de strings
/// encaminhando para [stringLiteral] (o que o Swift faz com implementações
/// default). Aplique com `with` e implemente apenas `stringLiteral`.
mixin StringLiteralForwarding<T> implements ExpressibleByStringLiteral<T> {
  @override
  T extendedGraphemeClusterLiteral(ExtendedGraphemeClusterType value) =>
      stringLiteral(value);

  @override
  T unicodeScalarLiteral(UnicodeScalarType value) => stringLiteral(value);
}

// === String Interpolation ==================================================

/// Recriação fiel de `StringInterpolationProtocol` da stdlib do Swift — o motor
/// por trás de `"texto \(valor)"`. O interpolador acumula literais e
/// interpolações conforme o compilador as alimenta.
abstract interface class StringInterpolationProtocol {
  /// `mutating func appendLiteral(_:)` — anexa um trecho literal.
  void appendLiteral(String literal);

  /// `mutating func appendInterpolation(_:)` — anexa o resultado de uma
  /// interpolação `\(...)`.
  void appendInterpolation(Object? value);
}

/// Recriação fiel de `DefaultStringInterpolation` — o interpolador padrão, que
/// acumula tudo numa `String`. É exatamente o que o compilador Swift usa, e que
/// você pode dirigir na mão para reproduzir `"Olá \(nome)!"`.
final class DefaultStringInterpolation implements StringInterpolationProtocol {
  /// `init(literalCapacity:interpolationCount:)` — as capacidades são apenas
  /// dicas de pré-alocação (ignoradas aqui, mantidas por fidelidade).
  DefaultStringInterpolation({
    int literalCapacity = 0,
    int interpolationCount = 0,
  }) : _buffer = StringBuffer();

  final StringBuffer _buffer;

  @override
  void appendLiteral(String literal) => _buffer.write(literal);

  @override
  void appendInterpolation(Object? value) => _buffer.write('$value');

  /// O resultado acumulado (`var description: String`).
  String get description => _buffer.toString();

  @override
  String toString() => description;
}

/// `ExpressibleByStringInterpolation` — refina `ExpressibleByStringLiteral` com a
/// capacidade de ser construído a partir de uma interpolação.
abstract interface class ExpressibleByStringInterpolation<T>
    implements ExpressibleByStringLiteral<T> {
  /// `init(stringInterpolation:)` reificado.
  T stringInterpolation(DefaultStringInterpolation interpolation);
}

// === StaticBigInt ==========================================================

/// Recriação fiel de `StaticBigInt` da stdlib do Swift.
///
/// É o tipo que captura literais inteiros de PRECISÃO ARBITRÁRIA — maiores do que
/// cabe em `Int` —, permitindo que tipos como `UInt256` sejam inicializáveis por
/// literal. Em Dart usamos `BigInt` (do core) como representação.
final class StaticBigInt {
  /// Cria a partir de um [BigInt].
  StaticBigInt(this.value);

  /// Cria a partir da representação textual de um literal inteiro.
  factory StaticBigInt.parse(String literal) => StaticBigInt(BigInt.parse(literal));

  /// O valor inteiro de precisão arbitrária.
  final BigInt value;

  /// `var signum: Int` — `-1`, `0` ou `1`.
  int get signum => value.sign;

  /// `var bitWidth: Int` — número mínimo de bits na representação em complemento
  /// de dois, incluindo o bit de sinal.
  int get bitWidth => value == BigInt.zero ? 1 : value.bitLength + 1;

  /// `subscript(_:) -> UInt` — a i-ésima palavra de 64 bits da representação em
  /// complemento de dois (devolvida como `int`, mesmo padrão de bits).
  int operator [](int wordIndex) {
    final mask = (BigInt.one << 64) - BigInt.one;
    final word = (value >> (64 * wordIndex)) & mask;
    final signBit = BigInt.one << 63;
    final signed = word >= signBit ? word - (BigInt.one << 64) : word;
    return signed.toInt();
  }

  @override
  bool operator ==(Object other) =>
      other is StaticBigInt && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'StaticBigInt($value)';
}
