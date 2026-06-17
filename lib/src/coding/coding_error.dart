import 'coding_key.dart';

/// Recriação fiel de `EncodingError.Context` / `DecodingError.Context` do Swift:
/// metadados sobre ONDE e POR QUE um erro de codificação ocorreu.
final class CodingContext {
  const CodingContext({
    this.codingPath = const [],
    required this.debugDescription,
    this.underlyingError,
  });

  /// O caminho de chaves até o ponto do erro (`var codingPath: [CodingKey]`).
  final List<CodingKey> codingPath;

  /// Explicação legível (`var debugDescription: String`).
  final String debugDescription;

  /// Erro subjacente, se houver (`var underlyingError: Error?`).
  final Object? underlyingError;

  /// O [codingPath] formatado como `a.b[2].c`.
  String get pathDescription {
    if (codingPath.isEmpty) return '<raiz>';
    return codingPath.map((key) {
      final i = key.intValue;
      return i == null ? key.stringValue : '[$i]';
    }).join('.');
  }
}

/// Recriação fiel de `EncodingError` da stdlib do Swift.
///
/// ```swift
/// enum EncodingError: Error { case invalidValue(Any, Context) }
/// ```
sealed class EncodingError implements Exception {
  const EncodingError(this.context);

  final CodingContext context;

  /// `case invalidValue(Any, Context)` — um valor não pôde ser codificado.
  const factory EncodingError.invalidValue(
    Object? value,
    CodingContext context,
  ) = InvalidValueError;
}

/// `EncodingError.invalidValue`.
final class InvalidValueError extends EncodingError {
  const InvalidValueError(this.value, super.context);

  /// O valor ofensor.
  final Object? value;

  @override
  String toString() =>
      'EncodingError.invalidValue: ${context.debugDescription} '
      '(em ${context.pathDescription})';
}

/// Recriação fiel de `DecodingError` da stdlib do Swift.
///
/// ```swift
/// enum DecodingError: Error {
///   case typeMismatch(Any.Type, Context)
///   case valueNotFound(Any.Type, Context)
///   case keyNotFound(CodingKey, Context)
///   case dataCorrupted(Context)
/// }
/// ```
sealed class DecodingError implements Exception {
  const DecodingError(this.context);

  final CodingContext context;

  /// `case typeMismatch(Any.Type, Context)`.
  const factory DecodingError.typeMismatch(
    Type type,
    CodingContext context,
  ) = TypeMismatchError;

  /// `case valueNotFound(Any.Type, Context)`.
  const factory DecodingError.valueNotFound(
    Type type,
    CodingContext context,
  ) = ValueNotFoundError;

  /// `case keyNotFound(CodingKey, Context)`.
  const factory DecodingError.keyNotFound(
    CodingKey key,
    CodingContext context,
  ) = KeyNotFoundError;

  /// `case dataCorrupted(Context)`.
  const factory DecodingError.dataCorrupted(CodingContext context) =
      DataCorruptedError;
}

/// `DecodingError.typeMismatch` — o tipo encontrado não bate com o esperado.
final class TypeMismatchError extends DecodingError {
  const TypeMismatchError(this.type, super.context);

  /// O tipo que se esperava decodificar.
  final Type type;

  @override
  String toString() => 'DecodingError.typeMismatch($type): '
      '${context.debugDescription} (em ${context.pathDescription})';
}

/// `DecodingError.valueNotFound` — esperava-se um valor não-nulo e havia nulo.
final class ValueNotFoundError extends DecodingError {
  const ValueNotFoundError(this.type, super.context);

  /// O tipo cujo valor estava ausente.
  final Type type;

  @override
  String toString() => 'DecodingError.valueNotFound($type): '
      '${context.debugDescription} (em ${context.pathDescription})';
}

/// `DecodingError.keyNotFound` — a chave esperada não existe no container.
final class KeyNotFoundError extends DecodingError {
  const KeyNotFoundError(this.key, super.context);

  /// A chave ausente.
  final CodingKey key;

  @override
  String toString() => 'DecodingError.keyNotFound("${key.stringValue}"): '
      '${context.debugDescription} (em ${context.pathDescription})';
}

/// `DecodingError.dataCorrupted` — os dados estão corrompidos/inválidos.
final class DataCorruptedError extends DecodingError {
  const DataCorruptedError(super.context);

  @override
  String toString() => 'DecodingError.dataCorrupted: '
      '${context.debugDescription} (em ${context.pathDescription})';
}
