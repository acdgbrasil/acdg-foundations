import 'dart:async';
import 'dart:isolate';

import 'package:acdg_foundations/acdg_foundations.dart';
import 'package:test/test.dart';

final class Money with Equatable, Hashable {
  const Money(this.cents);
  final int cents;
  @override
  bool isEqual(Money other) => cents == other.cents;
  @override
  void hash(Hasher hasher) => hasher.combine(cents);
}

enum PointKey implements CodingKey {
  x('x'),
  y('y');

  const PointKey(this.stringValue);
  @override
  final String stringValue;
  @override
  int? get intValue => null;
}

final class Point implements Codable {
  const Point(this.x, this.y);
  final int x;
  final int y;

  @override
  void encode(Encoder encoder) {
    final c = encoder.container<PointKey>();
    c.encode(x, forKey: PointKey.x);
    c.encode(y, forKey: PointKey.y);
  }

  static const Decodable<Point> decoder = _PointDecoder();
}

final class _PointDecoder implements Decodable<Point> {
  const _PointDecoder();
  @override
  Point decode(Decoder decoder) {
    final c = decoder.container<PointKey>();
    return Point(c.decodeInt(forKey: PointKey.x), c.decodeInt(forKey: PointKey.y));
  }
}

// Função top-level (sendável) usada pelos isolates.
int sumDecoded(List<String> docs) {
  var total = 0;
  for (final d in docs) {
    final p = const JSONDecoder().decodeFromString(Point.decoder, d);
    total += p.x + p.y;
  }
  return total;
}

void main() {
  group('Paralelismo (isolates) — Sendability', () {
    test('value object (Equatable) sobrevive à travessia de isolate', () async {
      final m = await Isolate.run(() => const Money(21));
      expect(m, const Money(21)); // igualdade preservada após a cópia
    });

    test('Optional cruza o isolate e mantém a semântica', () async {
      final some = await Isolate.run(() => const Optional.some(42));
      final none = await Isolate.run(() => const Optional<int>.none());
      expect(some.unwrapped, 42);
      expect(none.isNone, isTrue);
    });

    test('objeto Codable decodificado dentro do isolate volta intacto', () async {
      final p = await Isolate.run(
        () => const JSONDecoder().decodeFromString(Point.decoder, '{"x":3,"y":4}'),
      );
      expect(p.x, 3);
      expect(p.y, 4);
    });
  });

  group('Paralelismo (isolates) — corretude', () {
    test('decode paralelo == sequencial (sem estado global mutável)', () async {
      final docs = List.generate(
        400,
        (i) => const JSONEncoder().encodeToString(Point(i, i)),
      );
      final sequential = sumDecoded(docs); // sum de 2*i

      final chunks = [docs.sublist(0, 200), docs.sublist(200)];
      final parts = await Future.wait(
        [for (final c in chunks) Isolate.run(() => sumDecoded(c))],
      );
      final parallel = parts.fold<int>(0, (a, b) => a + b);

      expect(parallel, sequential);
    });
  });

  group('Concorrência async (mesmo isolate, sem data race)', () {
    test('1000 decodes concorrentes via Future.wait batem com o esperado', () async {
      final futures = <Future<int>>[
        for (var i = 0; i < 1000; i++)
          Future(
            () => const JSONDecoder()
                .decodeFromString(Point.decoder, '{"x":$i,"y":1}')
                .x,
          ),
      ];
      final results = await Future.wait(futures);
      expect(results.length, 1000);
      final expected = List.generate(1000, (i) => i).reduce((a, b) => a + b);
      expect(results.reduce((a, b) => a + b), expected);
    });
  });
}
