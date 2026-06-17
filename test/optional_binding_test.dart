import 'package:acdg_foundations/acdg_foundations.dart';
import 'package:test/test.dart';

void main() {
  group('if let', () {
    test('then quando some', () {
      expect(const Optional.some(10).ifLet((v) => v * 2), 20);
    });

    test('orElse quando none', () {
      expect(
        const Optional<int>.none().ifLet((v) => v * 2, orElse: () => -1),
        -1,
      );
    });

    test('retorna null quando none e sem orElse', () {
      expect(const Optional<int>.none().ifLet((v) => v * 2), isNull);
    });

    test('cláusula where (if let v = opt, where(v))', () {
      String run(Optional<int> o) =>
          o.ifLet((v) => 'ok', where: (v) => v > 5, orElse: () => 'no')!;
      expect(run(const Optional.some(9)), 'ok'); // vincula e passa no where
      expect(run(const Optional.some(3)), 'no'); // vincula mas falha no where
      expect(run(const Optional<int>.none()), 'no'); // nem vincula
    });
  });

  group('guard let', () {
    test('devolve o valor desempacotado quando some', () {
      final v = const Optional.some(7)
          .guardLet(orElse: () => throw StateError('inalcançável'));
      expect(v, 7);
    });

    test('orElse (que sai do escopo) é executado quando none', () {
      expect(
        () => const Optional<int>.none()
            .guardLet(orElse: () => throw StateError('valor ausente')),
        throwsStateError,
      );
    });
  });

  group('binding (guard/if let encadeados com fallback)', () {
    test('desempacota todos os bindings', () {
      final r = binding<int>(
        (let) {
          final a = let(const Optional.some(2));
          final b = let(const Optional.some(3));
          return a + b;
        },
        orElse: () => -1,
      );
      expect(r, 5);
    });

    test('curto-circuita no primeiro none, sem executar o resto', () {
      var reached = false;
      final r = binding<int>(
        (let) {
          final a = let(const Optional<int>.none());
          reached = true; // não deve rodar
          return a;
        },
        orElse: () => -1,
      );
      expect(r, -1);
      expect(reached, isFalse);
    });

    test('bindings aninhados não vazam o curto-circuito', () {
      final r = binding<String>(
        (let) {
          final a = let(const Optional.some('a'));
          final inner = binding<String>(
            (let) => let(const Optional<String>.none()),
            orElse: () => 'fallback-interno',
          );
          return '$a/$inner';
        },
        orElse: () => 'fallback-externo',
      );
      expect(r, 'a/fallback-interno');
    });
  });

  group('switch (pattern matching nativo sobre a sealed Optional)', () {
    test('switch sobre Some/None', () {
      String describe(Optional<int> o) => switch (o) {
            Some(:final value) => 'some $value',
            None() => 'none',
          };
      expect(describe(const Optional.some(1)), 'some 1');
      expect(describe(const Optional<int>.none()), 'none');
    });

    test('if-case desempacota (if case let .some(v))', () {
      const o = Optional.some(42);
      var captured = 0;
      if (o case Some(:final value)) {
        captured = value;
      }
      expect(captured, 42);
    });
  });
}
