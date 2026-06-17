import 'package:acdg_foundations/acdg_foundations.dart';
import 'package:test/test.dart';

final class Money with Equatable, Hashable, Comparable<Money> {
  const Money(this.cents);
  final int cents;

  @override
  bool isEqual(Money other) => cents == other.cents;
  @override
  void hash(Hasher hasher) => hasher.combine(cents);
  @override
  bool isLessThan(Money other) => cents < other.cents;
}

final class _Patient with Identifiable<String> {
  _Patient(this.id);
  @override
  final String id;
}

final class _Box implements Copyable<_Box> {
  _Box(this.items);
  final List<int> items;
  @override
  _Box copy() => _Box([...items]);
}

final class _Resource extends NonCopyable {}

final class _Span extends NonEscapable {
  _Span(this._data);
  final List<int> _data;
  int sum() {
    ensureInScope();
    return _data.fold(0, (a, b) => a + b);
  }
}

void main() {
  group('Optional', () {
    test('some/none básicos', () {
      expect(const Optional.some(1).isSome, isTrue);
      expect(const Optional<int>.none().isNone, isTrue);
    });

    test('map preserva o caso', () {
      expect(const Optional.some(21).map((v) => v * 2), const Optional.some(42));
      expect(const Optional<int>.none().map((v) => v * 2),
          const Optional<int>.none());
    });

    test('flatMap encadeia', () {
      Optional<int> half(int v) =>
          v.isEven ? Optional.some(v ~/ 2) : const Optional.none();
      expect(const Optional.some(8).flatMap(half), const Optional.some(4));
      expect(const Optional.some(7).flatMap(half), const Optional<int>.none());
    });

    test('or / orElse (equivalente a ??)', () {
      expect(const Optional<int>.none().or(99), 99);
      expect(const Optional.some(1).orElse(() => 99), 1);
    });

    test('unwrapped lança em none', () {
      expect(() => const Optional<int>.none().unwrapped,
          throwsA(isA<OptionalUnwrapError>()));
      expect(const Optional.some(7).unwrapped, 7);
    });

    test('match faz pattern matching', () {
      expect(
        const Optional.some(5).match(some: (v) => 'v=$v', none: () => 'vazio'),
        'v=5',
      );
    });

    test('igualdade estrutural e uso em Set', () {
      expect(const Optional.some(1), const Optional.some(1));
      final unicos = <Optional<int>>{}
        ..addAll([const Optional.some(1), const Optional.some(1)]);
      expect(unicos.length, 1);
      expect(const Optional<int>.none(), const Optional<int>.none());
    });

    test('ponte com nullable do Dart', () {
      expect(Optional<int>.from(null).isNone, isTrue);
      expect(Optional<int>.from(3).toNullable, 3);
    });
  });

  group('Equatable', () {
    test('é uma relação de equivalência', () {
      const a = Money(10);
      const b = Money(10);
      const c = Money(10);
      expect(a, a); // reflexiva
      expect(a == b, b == a); // simétrica
      expect((a == b) && (b == c) ? a == c : true, isTrue); // transitiva
    });

    test('valores diferentes não são iguais', () {
      expect(const Money(10) == const Money(20), isFalse);
    });
  });

  group('Hashable', () {
    test('iguais implicam mesmo hash', () {
      expect(const Money(10).hashCode, const Money(10).hashCode);
      expect(const Money(10).hashValue, const Money(10).hashValue);
    });

    test('dedup em Set', () {
      final unicos = <Money>{}
        ..addAll([const Money(1), const Money(1), const Money(2)]);
      expect(unicos.length, 2);
    });
  });

  group('Comparable', () {
    test('operadores derivados de <', () {
      expect(const Money(1) < const Money(2), isTrue);
      expect(const Money(2) > const Money(1), isTrue);
      expect(const Money(2) <= const Money(2), isTrue);
      expect(const Money(2) >= const Money(2), isTrue);
      expect(const Money(2) < const Money(1), isFalse);
    });

    test('interopera com List.sort (compareTo)', () {
      final xs = [const Money(3), const Money(1), const Money(2)]..sort();
      expect(xs.map((m) => m.cents), [1, 2, 3]);
    });
  });

  group('Identifiable', () {
    test('id estável', () {
      expect(_Patient('p1').id, 'p1');
    });

    test('ObjectIdentifier baseado em referência', () {
      final x = Object();
      expect(ObjectIdentifier(x), ObjectIdentifier(x));
      expect(ObjectIdentifier(Object()) == ObjectIdentifier(Object()), isFalse);
    });
  });

  group('Copyable / ~Copyable', () {
    test('copy produz cópia independente', () {
      final original = _Box([1, 2]);
      final clone = original.copy();
      clone.items.add(3);
      expect(original.items, [1, 2]);
      expect(clone.items, [1, 2, 3]);
    });

    test('move-only: trava após consumir', () {
      final h = _Resource();
      h.consume();
      expect(h.isConsumed, isTrue);
      expect(() => h.borrow(() => 1), throwsA(isA<ConsumedValueError>()));
      expect(h.consume, throwsA(isA<ConsumedValueError>()));
    });

    test('move transfere a posse e invalida o antigo', () {
      final a = _Resource();
      final b = a.move(_Resource.new);
      expect(a.isConsumed, isTrue);
      expect(b.isConsumed, isFalse);
    });
  });

  group('Escapable / ~Escapable', () {
    test('válido dentro do escopo, trava fora dele', () {
      late _Span escaped;
      final inside = borrowing(_Span([1, 2, 3]), (s) {
        escaped = s;
        return s.sum();
      });
      expect(inside, 6);
      expect(escaped.sum, throwsA(isA<EscapeError>()));
    });
  });
}
