import 'package:acdg_foundations/acdg_foundations.dart';
import 'package:test/test.dart';

// --- Copying ----------------------------------------------------------------

final class Vec2 with BitwiseCopyable {
  const Vec2(this.x, this.y);
  final double x;
  final double y;
}

// --- String Representation --------------------------------------------------

final class Point
    with
        CustomStringConvertible,
        CustomDebugStringConvertible,
        LosslessStringConvertible {
  const Point(this.x, this.y);
  final int x;
  final int y;

  @override
  String get description => '$x,$y';

  @override
  String get debugDescription => 'Point(x: $x, y: $y)';
}

final class PointFactory implements LosslessStringFactory<Point> {
  const PointFactory();

  @override
  Point? call(String description) {
    final parts = description.split(',');
    if (parts.length != 2) return null;
    final x = int.tryParse(parts[0]);
    final y = int.tryParse(parts[1]);
    return (x == null || y == null) ? null : Point(x, y);
  }
}

final class OnlyDebug with CustomDebugStringConvertible {
  const OnlyDebug();
  @override
  String get debugDescription => '<debug-only>';
}

// --- Raw Representation -----------------------------------------------------

enum Direction with CaseIterable<Direction> {
  north,
  south,
  east,
  west;

  @override
  Iterable<Direction> get allCases => values;
}

enum Suit with RawRepresentable<String> {
  hearts('♥'),
  diamonds('♦'),
  clubs('♣'),
  spades('♠');

  const Suit(this.rawValue);

  @override
  final String rawValue;
}

final class SuitFactory implements RawRepresentableFactory<Suit, String> {
  const SuitFactory();

  @override
  Suit? call(String rawValue) {
    for (final s in Suit.values) {
      if (s.rawValue == rawValue) return s;
    }
    return null;
  }
}

void main() {
  group('BitwiseCopyable', () {
    test('é um marcador (sem requisitos)', () {
      const v = Vec2(1, 2);
      expect(v, isA<BitwiseCopyable>());
    });
  });

  group('CustomStringConvertible', () {
    test('toString() delega para description', () {
      expect(const Point(3, 4).toString(), '3,4');
      expect('${const Point(3, 4)}', '3,4');
    });
  });

  group('CustomDebugStringConvertible + describing/reflecting', () {
    test('describing prioriza description', () {
      expect(describing(const Point(3, 4)), '3,4');
    });

    test('reflecting prioriza debugDescription', () {
      expect(reflecting(const Point(3, 4)), 'Point(x: 3, y: 4)');
    });

    test('describing cai no debugDescription quando não há description', () {
      expect(describing(const OnlyDebug()), '<debug-only>');
    });

    test('fallback para toString() em tipos comuns', () {
      expect(describing(42), '42');
      expect(reflecting(null), 'null');
    });
  });

  group('LosslessStringConvertible', () {
    test('round-trip: T(x.description) reconstrói x', () {
      const p = Point(3, 4);
      final back = const PointFactory().call(p.description);
      expect(back, isNotNull);
      expect(back!.x, p.x);
      expect(back.y, p.y);
    });

    test('factory devolve null para string inválida', () {
      expect(const PointFactory().call('lixo'), isNull);
      expect(const PointFactory().call('1,2,3'), isNull);
    });
  });

  group('CaseIterable', () {
    test('allCases expõe todos os casos (== values nativo)', () {
      expect(Direction.north.allCases.toList(), Direction.values);
      expect(Direction.values.length, 4);
    });
  });

  group('RawRepresentable', () {
    test('rawValue dá o valor de apoio', () {
      expect(Suit.hearts.rawValue, '♥');
    });

    test('init?(rawValue:) round-trip', () {
      expect(const SuitFactory().call(Suit.spades.rawValue), Suit.spades);
    });

    test('init?(rawValue:) devolve null para valor desconhecido', () {
      expect(const SuitFactory().call('?'), isNull);
    });
  });
}
