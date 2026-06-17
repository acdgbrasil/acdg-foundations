/// Recriação fiel de `Identifiable` da stdlib do Swift.
///
/// ```swift
/// protocol Identifiable {
///   associatedtype ID: Hashable
///   var id: ID { get }
/// }
/// ```
/// `Identifiable` dá a um tipo uma noção ESTÁVEL de identidade via [id]. É
/// identidade, não igualdade: dois valores diferentes podem compartilhar o mesmo
/// `id`, e o mesmo `id` ao longo do tempo refere-se à "mesma" entidade (uso
/// clássico no `ForEach` do SwiftUI). Por isso `Identifiable` NÃO exige
/// `Equatable`.
///
/// O `ID` deveria ser "Hashable" (no espírito do Swift). Em Dart, `String`,
/// `int`, etc. já têm `==`/`hashCode` adequados, satisfazendo isso naturalmente.
///
/// ```dart
/// final class Patient with Identifiable<String> {
///   const Patient(this.id, this.name);
///   @override
///   final String id;
///   final String name;
/// }
/// ```
mixin Identifiable<ID> {
  /// A identidade estável deste valor.
  ID get id;
}

/// Equivalente a `ObjectIdentifier` do Swift: uma identidade única e "Hashable"
/// baseada na IDENTIDADE de referência de um objeto (não no seu valor).
final class ObjectIdentifier {
  /// Cria um identificador para a identidade de [object].
  ObjectIdentifier(this._object);

  final Object _object;

  @override
  bool operator ==(Object other) =>
      other is ObjectIdentifier && identical(_object, other._object);

  @override
  int get hashCode => identityHashCode(_object);

  @override
  String toString() => 'ObjectIdentifier(${identityHashCode(_object)})';
}

/// Conformidade padrão de `Identifiable` para tipos de referência, espelhando o
/// que o Swift oferece de graça para `AnyObject`: o `id` é a identidade do
/// próprio objeto (via [ObjectIdentifier]), independentemente do seu valor.
///
/// ```dart
/// final class Session with ReferenceIdentifiable {
///   Session(this.user);
///   final String user;
/// }
/// ```
mixin ReferenceIdentifiable implements Identifiable<ObjectIdentifier> {
  @override
  ObjectIdentifier get id => ObjectIdentifier(this);
}
