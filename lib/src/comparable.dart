// Importamos `dart:core` duas vezes de propósito: a forma sem prefixo restaura
// os nomes implícitos (`bool`, `int`, `@override`, ...) que o import prefixado
// suprimiria, e a forma `as core` nos dá acesso ao `Comparable` do core, que
// este mixin sombreia.
import 'dart:core';
import 'dart:core' as core;

import 'equatable.dart';

/// Recriação fiel de `Comparable` da stdlib do Swift.
///
/// ```swift
/// protocol Comparable: Equatable {
///   static func < (lhs: Self, rhs: Self) -> Bool
/// }
/// ```
/// `Comparable` refina `Equatable` e estabelece uma ORDEM TOTAL estrita. No
/// Swift basta implementar `<`; `<=`, `>` e `>=` são derivados. Reproduzimos
/// exatamente isso: implemente [isLessThan] e ganhe os quatro operadores.
///
/// Também conformamos a `Comparable<T>` do `dart:core` (via [compareTo]) para
/// interoperar com `List.sort`, `List.reduce`, `SplayTreeMap`, etc.
///
/// O parâmetro de tipo `T` é auto-referente (padrão F-bounded), espelhando o
/// `Self` do Swift: `class Money with Equatable, Comparable<Money>`.
///
/// Nota: este mixin se chama `Comparable` de propósito (fidelidade ao Swift) e
/// sombreia o `Comparable` do `dart:core`. Onde precisar do tipo do core, use um
/// prefixo — como fazemos aqui com `core.Comparable`.
mixin Comparable<T extends Comparable<T>> on Equatable
    implements core.Comparable<T> {
  /// Equivalente a `static func < (lhs:rhs:)` do Swift.
  bool isLessThan(T other);

  bool operator <(T other) => isLessThan(other);

  /// `a <= b`  ≡  `!(b < a)` — a mesma derivação do Swift.
  bool operator <=(T other) => !other.isLessThan(this as T);

  /// `a > b`  ≡  `b < a`.
  bool operator >(T other) => other.isLessThan(this as T);

  /// `a >= b`  ≡  `!(a < b)`.
  bool operator >=(T other) => !isLessThan(other);

  @override
  int compareTo(T other) {
    if (isLessThan(other)) return -1;
    if (other.isLessThan(this as T)) return 1;
    return 0;
  }
}
