import 'equatable.dart';
import 'hasher.dart';

/// Recriação fiel de `Hashable` da stdlib do Swift.
///
/// ```swift
/// protocol Hashable: Equatable {
///   func hash(into hasher: inout Hasher)
/// }
/// ```
/// `Hashable` refina `Equatable`: além da igualdade, fornece um hash consistente
/// com `==` (objetos iguais DEVEM ter o mesmo hash). É o que habilita o uso como
/// chave de `Set`/`Map`.
///
/// Implemente [hash], alimentando no [Hasher] os MESMOS componentes que você usa
/// em `isEqual`. `hashValue`, `hashCode` (do Dart) e a interoperabilidade com
/// `Set`/`Map` são derivados automaticamente.
///
/// ```dart
/// final class Money with Equatable, Hashable {
///   const Money(this.cents);
///   final int cents;
///   @override
///   bool isEqual(Money other) => cents == other.cents;
///   @override
///   void hash(Hasher hasher) => hasher.combine(cents);
/// }
/// ```
mixin Hashable on Equatable {
  /// Equivalente a `func hash(into hasher: inout Hasher)` do Swift.
  void hash(Hasher hasher);

  /// Equivalente a `var hashValue: Int` do Swift.
  int get hashValue {
    final hasher = Hasher();
    hash(hasher);
    return hasher.finalize();
  }

  @override
  int get hashCode => hashValue;
}
