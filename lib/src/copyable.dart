/// Recriação de `Copyable` (e da supressão `~Copyable`) da stdlib do Swift.
///
/// No Swift TODO tipo é `Copyable` por padrão: seus valores podem ser copiados
/// livremente. O interessante é a SUPRESSÃO `~Copyable`, que marca tipos
/// "move-only" (posse única) — handles de arquivo, locks, buffers — onde o
/// compilador proíbe cópias implícitas e exige consumo (`consuming`) ou
/// empréstimo (`borrowing`).
///
/// O Dart não tem semântica de valor nem de move; tudo é referência. Então
/// reproduzimos:
///  - a INTENÇÃO de `Copyable` como a interface [Copyable] (declarar que o tipo
///    sabe produzir uma cópia INDEPENDENTE de si mesmo);
///  - a CONSEQUÊNCIA prática de `~Copyable` como a base [NonCopyable], que emula
///    posse única em tempo de execução: o valor é consumido no máximo uma vez e
///    qualquer uso após o consumo (ou um segundo consumo) é um erro — análogo ao
///    "use of consumed value" do compilador Swift.
library;

/// Tipos cujos valores podem ser copiados de forma independente.
///
/// ```dart
/// final class Box implements Copyable<Box> {
///   Box(this.items);
///   final List<int> items;
///   @override
///   Box copy() => Box([...items]);
/// }
/// ```
abstract interface class Copyable<Self> {
  /// Produz uma cópia independente — mutar a cópia não afeta o original.
  Self copy();
}

/// Recriação de `BitwiseCopyable` da stdlib do Swift (refinamento de `Copyable`).
///
/// `BitwiseCopyable` marca tipos TRIVIAIS: valores que podem ser copiados bit a
/// bit (`memcpy`), sem contagem de referências, sem `deinit` e sem posse de
/// recursos — `Int`, `Double`, `Bool`, enums sem payload, e structs cujos campos
/// sejam todos bitwise-copyable.
///
/// É um `@_marker protocol`: NÃO tem requisitos e é apagado em tempo de execução.
/// Por isso o equivalente fiel em Dart é um mixin marcador VAZIO — conformá-lo é
/// uma asserção semântica ("este é um valor trivial, imutável, sem referências a
/// estado mutável nem recursos a liberar"), não um contrato com membros.
///
/// ```dart
/// final class Vec2 with BitwiseCopyable {
///   const Vec2(this.x, this.y);
///   final double x;
///   final double y;
/// }
/// ```
mixin BitwiseCopyable {}

/// Erro de uso de um valor move-only após ter sido consumido/movido.
class ConsumedValueError extends StateError {
  ConsumedValueError(super.message);
}

/// Emulação de um tipo `~Copyable` (move-only / posse única).
///
/// Estenda esta base para recursos de posse única. Use [borrow] para ler sem
/// consumir, [consume] para finalizar a posse e [move] para transferir a posse
/// a um novo dono (invalidando o antigo).
abstract base class NonCopyable {
  bool _consumed = false;

  /// `true` depois que o valor foi consumido ou movido.
  bool get isConsumed => _consumed;

  /// `borrowing`: lê o valor sem consumi-lo. Lança [ConsumedValueError] se já
  /// foi consumido.
  R borrow<R>(R Function() body) {
    _ensureAlive();
    return body();
  }

  /// `consuming`: consome o valor exatamente uma vez. Chamadas seguintes — ou
  /// qualquer [borrow]/[move] posterior — lançam [ConsumedValueError].
  void consume() {
    _ensureAlive();
    _consumed = true;
    onConsume();
  }

  /// Hook chamado uma única vez por [consume]. Sobrescreva para liberar o
  /// recurso subjacente (fechar arquivo, soltar lock, etc.).
  void onConsume() {}

  /// `move`: transfere a posse para um novo dono produzido por [factory],
  /// invalidando este (sem disparar [onConsume], pois o recurso é movido, não
  /// liberado).
  T move<T extends NonCopyable>(T Function() factory) {
    _ensureAlive();
    _consumed = true;
    return factory();
  }

  void _ensureAlive() {
    if (_consumed) {
      throw ConsumedValueError('use of consumed (moved) value of $runtimeType');
    }
  }
}
