// Benchmark comparativo: caminhos CANÔNICOS do Dart (dart:core / dart:convert)
// vs as abstrações de `acdg_foundations`.
//
// Rode com:  dart run benchmark/comparison_benchmark.dart
// Ou, para números de produção (AOT):
//   dart compile exe benchmark/comparison_benchmark.dart -o /tmp/bench && /tmp/bench
//
// A razão (× mais lento) é o número que importa — tempos absolutos variam por
// máquina. Valores < 1.0× significam que a nossa lib foi mais rápida.

// `Comparable` (sem prefixo) é o NOSSO, exportado pelo package e que sombreia o
// do core. Para o tipo canônico usamos `core.Comparable` — daí a dupla
// importação de `dart:core` (a sem prefixo restaura `bool`/`int`/etc.).
import 'dart:convert';
import 'dart:core';
import 'dart:core' as core;

import 'package:acdg_foundations/acdg_foundations.dart';

import 'bench_models.dart';

// ===========================================================================
// Harness
// ===========================================================================

/// Mede o tempo médio (em microssegundos) de uma chamada de [body], com warmup.
double timeIt(
  void Function() body, {
  int warmupMs = 150,
  int measureMs = 800,
}) {
  final warm = Stopwatch()..start();
  while (warm.elapsedMilliseconds < warmupMs) {
    body();
  }
  var iterations = 0;
  final run = Stopwatch()..start();
  while (run.elapsedMilliseconds < measureMs) {
    body();
    iterations++;
  }
  run.stop();
  return run.elapsedMicroseconds / iterations;
}

void row(String scenario, double canonicalUs, double oursUs) {
  final ratio = oursUs / canonicalUs;
  final String verdict;
  if (ratio < 0.95) {
    verdict = '${(1 / ratio).toStringAsFixed(1)}× mais rápido';
  } else if (ratio <= 1.05) {
    verdict = 'empate';
  } else {
    verdict = '${ratio.toStringAsFixed(1)}× mais lento';
  }
  print('${scenario.padRight(34)}'
      '${'${canonicalUs.toStringAsFixed(1)} µs'.padLeft(14)}'
      '${'${oursUs.toStringAsFixed(1)} µs'.padLeft(16)}'
      '${verdict.padLeft(22)}');
}

// ===========================================================================
// Tipos — canônico (dart:core) vs acdg_foundations
// ===========================================================================

/// Ponto idiomático em Dart: `==`/`hashCode` à mão + `Comparable` do core.
class NativePoint implements core.Comparable<NativePoint> {
  const NativePoint(this.x, this.y);
  final int x;
  final int y;

  @override
  bool operator ==(Object other) =>
      other is NativePoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  int compareTo(NativePoint other) {
    final byX = x.compareTo(other.x);
    return byX != 0 ? byX : y.compareTo(other.y);
  }
}

/// Mesmo ponto, usando os mixins de `acdg_foundations`.
class OurPoint with Equatable, Hashable, Comparable<OurPoint> {
  const OurPoint(this.x, this.y);
  final int x;
  final int y;

  @override
  bool isEqual(OurPoint other) => x == other.x && y == other.y;

  @override
  void hash(Hasher hasher) {
    hasher.combine(x);
    hasher.combine(y);
  }

  @override
  bool isLessThan(OurPoint other) =>
      x < other.x || (x == other.x && y < other.y);
}

// ===========================================================================
// Pipelines Optional vs nullable (mesma semântica)
// ===========================================================================

int nativePipe(int x) {
  final a = x + 1;
  if (a % 3 == 0) {
    return -1;
  }
  return a * 2;
}

int ourPipe(int x) => Optional.some(x)
    .map((v) => v + 1)
    .flatMap((v) => v % 3 == 0 ? const Optional<int>.none() : Optional.some(v))
    .map((v) => v * 2)
    .or(-1);

// ===========================================================================
// main
// ===========================================================================

void main() {
  // ----- dados pré-construídos -----
  final nativePts =
      List.generate(2000, (i) => NativePoint(i % 250, (i ~/ 250) % 5));
  final ourPts =
      List.generate(2000, (i) => OurPoint(i % 250, (i ~/ 250) % 5));

  final team = makeTeam(50);
  final teamJsonCanonical = jsonEncode(team.toJson());
  final teamJsonOurs = const JSONEncoder().encodeToString(team);

  print('=' * 86);
  print('acdg_foundations  vs  Dart canônico  (${_mode()})');
  print('=' * 86);
  print('${'Cenário'.padRight(34)}${'Canônico'.padLeft(14)}'
      '${'acdg_found.'.padLeft(16)}${'veredito'.padLeft(22)}');
  print('-' * 86);

  // ----- 1) Igualdade + Set membership -----
  row(
    'Igualdade + Set (2k pontos)',
    timeIt(() {
      final set = <NativePoint>{}..addAll(nativePts);
      var hits = 0;
      for (final p in nativePts) {
        if (set.contains(p)) {
          hits++;
        }
      }
      if (hits < 0) {
        throw StateError('$hits');
      }
    }),
    timeIt(() {
      final set = <OurPoint>{}..addAll(ourPts);
      var hits = 0;
      for (final p in ourPts) {
        if (set.contains(p)) {
          hits++;
        }
      }
      if (hits < 0) {
        throw StateError('$hits');
      }
    }),
  );

  // ----- 2) Optional vs nullable (1k chains) -----
  row(
    'Optional/nullable (1k chains)',
    timeIt(() {
      var sum = 0;
      for (var i = 0; i < 1000; i++) {
        sum += nativePipe(i);
      }
      if (sum < 0) {
        throw StateError('$sum');
      }
    }),
    timeIt(() {
      var sum = 0;
      for (var i = 0; i < 1000; i++) {
        sum += ourPipe(i);
      }
      if (sum < 0) {
        throw StateError('$sum');
      }
    }),
  );

  // ----- 3) JSON encode (objeto -> string) -----
  row(
    'JSON encode (50 membros)',
    timeIt(() {
      final s = jsonEncode(team.toJson());
      if (s.isEmpty) {
        throw StateError('vazio');
      }
    }),
    timeIt(() {
      final s = const JSONEncoder().encodeToString(team);
      if (s.isEmpty) {
        throw StateError('vazio');
      }
    }),
  );

  // ----- 4) JSON decode (string -> objeto) -----
  row(
    'JSON decode (50 membros)',
    timeIt(() {
      final t = Team.fromJson(
        jsonDecode(teamJsonCanonical) as Map<String, Object?>,
      );
      if (t.members.isEmpty) {
        throw StateError('vazio');
      }
    }),
    timeIt(() {
      final t = const JSONDecoder().decodeFromString(Team.decoder, teamJsonOurs);
      if (t.members.isEmpty) {
        throw StateError('vazio');
      }
    }),
  );

  // ----- 5) Sort via Comparable (2k) -----
  row(
    'Sort Comparable (2k pontos)',
    timeIt(() {
      final copy = [...nativePts]..sort();
      if (copy.isEmpty) {
        throw StateError('vazio');
      }
    }),
    timeIt(() {
      final copy = [...ourPts]..sort();
      if (copy.isEmpty) {
        throw StateError('vazio');
      }
    }),
  );

  print('-' * 86);
  print('razão = tempo(acdg_foundations) / tempo(canônico). Menor é melhor.');
}

String _mode() {
  var aot = true;
  assert(() {
    aot = false;
    return true;
  }());
  return aot ? 'AOT / produção' : 'JIT (dart run)';
}
