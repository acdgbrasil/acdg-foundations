// ignore_for_file: hash_and_equals
//
// Intencional: no Swift, `Equatable` fornece SOMENTE `==`. O cálculo de hash é
// responsabilidade exclusiva de `Hashable`. Por isso este mixin sobrescreve
// apenas `operator ==` e deixa `hashCode` como identidade — preservando a
// separação entre os dois protocolos. Conforme a `Hashable` para ter um hash
// coerente e poder usar o tipo como chave de `Set`/`Map`.

/// Recriação fiel de `Equatable` da stdlib do Swift.
///
/// No Swift:
/// ```swift
/// protocol Equatable {
///   static func == (lhs: Self, rhs: Self) -> Bool
/// }
/// ```
/// `Equatable` declara que um tipo possui igualdade de VALOR. O contrato exige
/// que `==` seja uma relação de equivalência:
///  - reflexiva:  `a == a`
///  - simétrica:  `a == b`  ⇒  `b == a`
///  - transitiva: `a == b` e `b == c`  ⇒  `a == c`
///
/// Fidelidade em CONSEQUÊNCIA prática: ao aplicar `Equatable`, o `operator ==`
/// do Dart passa a refletir igualdade estrutural. Implemente apenas [isEqual]
/// (o equivalente ao `static func ==` do Swift) — o resto é derivado.
///
/// ```dart
/// final class Money with Equatable {
///   const Money(this.cents);
///   final int cents;
///   @override
///   bool isEqual(Money other) => cents == other.cents;
/// }
/// ```
mixin Equatable {
  /// Núcleo da igualdade — equivalente a `static func == (lhs:rhs:)` do Swift.
  ///
  /// Só é chamado quando [other] tem exatamente o mesmo `runtimeType`, então é
  /// seguro restringir o parâmetro ao próprio tipo via `covariant`.
  bool isEqual(covariant Object other);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;
    return isEqual(other);
  }
}
