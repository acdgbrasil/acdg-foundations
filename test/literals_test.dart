import 'package:acdg_foundations/acdg_foundations.dart';
import 'package:test/test.dart';

// --- Value literals ---------------------------------------------------------

final class Celsius {
  const Celsius(this.degrees);
  final double degrees;
}

final class CelsiusLiteral
    implements
        ExpressibleByIntegerLiteral<Celsius>,
        ExpressibleByFloatLiteral<Celsius> {
  const CelsiusLiteral();

  @override
  Celsius integerLiteral(int value) => Celsius(value.toDouble());

  @override
  Celsius floatLiteral(double value) => Celsius(value);
}

final class Flag {
  const Flag(this.on);
  final bool on;
}

final class FlagLiteral implements ExpressibleByBooleanLiteral<Flag> {
  const FlagLiteral();
  @override
  Flag booleanLiteral(bool value) => Flag(value);
}

final class Maybe {
  const Maybe(this.value);
  final int? value;
}

final class MaybeLiteral implements ExpressibleByNilLiteral<Maybe> {
  const MaybeLiteral();
  @override
  Maybe nilLiteral() => const Maybe(null);
}

// --- Collection literals ----------------------------------------------------

final class Stack<E> {
  const Stack(this.items);
  final List<E> items;
}

final class StackLiteral<E> implements ExpressibleByArrayLiteral<Stack<E>, E> {
  const StackLiteral();
  @override
  Stack<E> arrayLiteral(List<E> elements) => Stack(elements);
}

final class Headers {
  const Headers(this.pairs);
  final List<MapEntry<String, String>> pairs;
}

final class HeadersLiteral
    implements ExpressibleByDictionaryLiteral<Headers, String, String> {
  const HeadersLiteral();
  @override
  Headers dictionaryLiteral(List<MapEntry<String, String>> pairs) =>
      Headers(pairs);
}

// --- String literals + interpolation ---------------------------------------

final class Path {
  const Path(this.segments);
  final List<String> segments;
}

final class PathLiteral with StringLiteralForwarding<Path> {
  const PathLiteral();
  @override
  Path stringLiteral(String value) =>
      Path(value.split('/').where((s) => s.isNotEmpty).toList());
}

final class Greeting {
  const Greeting(this.text);
  final String text;
}

final class GreetingLiteral
    with StringLiteralForwarding<Greeting>
    implements ExpressibleByStringInterpolation<Greeting> {
  const GreetingLiteral();

  @override
  Greeting stringLiteral(String value) => Greeting(value);

  @override
  Greeting stringInterpolation(DefaultStringInterpolation interpolation) =>
      Greeting(interpolation.description);
}

void main() {
  group('Value literals', () {
    test('ExpressibleByIntegerLiteral / ExpressibleByFloatLiteral', () {
      expect(const CelsiusLiteral().integerLiteral(37).degrees, 37.0);
      expect(const CelsiusLiteral().floatLiteral(37.5).degrees, 37.5);
    });

    test('ExpressibleByBooleanLiteral', () {
      expect(const FlagLiteral().booleanLiteral(true).on, isTrue);
    });

    test('ExpressibleByNilLiteral', () {
      expect(const MaybeLiteral().nilLiteral().value, isNull);
    });
  });

  group('Collection literals', () {
    test('ExpressibleByArrayLiteral', () {
      expect(const StackLiteral<int>().arrayLiteral([1, 2, 3]).items, [1, 2, 3]);
    });

    test('ExpressibleByDictionaryLiteral preserva ordem e duplicatas', () {
      final headers = const HeadersLiteral().dictionaryLiteral([
        const MapEntry('a', '1'),
        const MapEntry('b', '2'),
        const MapEntry('a', '3'),
      ]);
      expect(headers.pairs.length, 3);
      expect(headers.pairs.first.key, 'a');
      expect(headers.pairs.last.value, '3');
    });
  });

  group('String literals e refinamento da hierarquia', () {
    test('ExpressibleByStringLiteral', () {
      expect(const PathLiteral().stringLiteral('a/b/c').segments, ['a', 'b', 'c']);
    });

    test('forwarding cobre grapheme cluster e unicode scalar', () {
      expect(const PathLiteral().extendedGraphemeClusterLiteral('x').segments,
          ['x']);
      expect(const PathLiteral().unicodeScalarLiteral('y').segments, ['y']);
    });

    test('a hierarquia de tipos é respeitada (IS-A)', () {
      const literal = PathLiteral();
      expect(literal, isA<ExpressibleByStringLiteral<Path>>());
      expect(literal, isA<ExpressibleByExtendedGraphemeClusterLiteral<Path>>());
      expect(literal, isA<ExpressibleByUnicodeScalarLiteral<Path>>());
    });
  });

  group('String interpolation (dirigida na mão, como o compilador Swift)', () {
    test('DefaultStringInterpolation acumula literais e interpolações', () {
      final interp = DefaultStringInterpolation(
        literalCapacity: 7,
        interpolationCount: 1,
      )
        ..appendLiteral('Olá, ')
        ..appendInterpolation('Gabriel')
        ..appendLiteral('!');
      expect(interp.description, 'Olá, Gabriel!');
    });

    test('ExpressibleByStringInterpolation constrói o tipo', () {
      final interp = DefaultStringInterpolation()
        ..appendLiteral('total: ')
        ..appendInterpolation(40 + 2);
      final greeting = const GreetingLiteral().stringInterpolation(interp);
      expect(greeting.text, 'total: 42');
    });
  });

  group('StaticBigInt', () {
    test('captura inteiros maiores que Int (2^128)', () {
      final big = StaticBigInt.parse('340282366920938463463374607431768211456');
      expect(big.signum, 1);
      expect(big.bitWidth, 130); // bitLength 129 + bit de sinal
      expect(big[0], 0); // palavra baixa
      expect(big[1], 0);
      expect(big[2], 1); // bit 128 → palavra 2
    });

    test('zero e negativos', () {
      expect(StaticBigInt(BigInt.zero).bitWidth, 1);
      expect(StaticBigInt(BigInt.from(-1)).signum, -1);
    });
  });
}
