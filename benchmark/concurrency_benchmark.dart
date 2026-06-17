// Benchmark de PARALELISMO REAL com isolates (heaps separados, troca por cópia).
//
//   dart compile exe benchmark/concurrency_benchmark.dart -o /tmp/conc && /tmp/conc
//
// Compara decode SEQUENCIAL (isolate principal) vs PARALELO em K isolates, para
// o caminho canônico (dart:convert) e para o nosso (Codable). Speedup = seq/par.

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:acdg_foundations/acdg_foundations.dart';

import 'bench_models.dart';

// Funções top-level (sendáveis): cada isolate decodifica um lote de documentos.
int decodeChunkOurs(List<String> docs) {
  var total = 0;
  for (final d in docs) {
    total += const JSONDecoder().decodeFromString(Team.decoder, d).members.length;
  }
  return total;
}

int decodeChunkCanonical(List<String> docs) {
  var total = 0;
  for (final d in docs) {
    final t = Team.fromJson(jsonDecode(d) as Map<String, Object?>);
    total += t.members.length;
  }
  return total;
}

List<List<T>> chunk<T>(List<T> xs, int k) {
  final out = <List<T>>[];
  final size = (xs.length / k).ceil();
  for (var i = 0; i < xs.length; i += size) {
    out.add(xs.sublist(i, i + size > xs.length ? xs.length : i + size));
  }
  return out;
}

double _seqMs(int Function() body) {
  body(); // warmup
  var best = double.infinity;
  for (var i = 0; i < 3; i++) {
    final sw = Stopwatch()..start();
    final r = body();
    sw.stop();
    if (r < 0) {
      throw StateError('x');
    }
    final t = sw.elapsedMicroseconds / 1000;
    if (t < best) {
      best = t;
    }
  }
  return best;
}

Future<double> _parMs(
  List<List<String>> chunks, {
  required bool canonical,
}) async {
  final sw = Stopwatch()..start();
  final results = await Future.wait([
    for (final c in chunks)
      canonical
          ? Isolate.run(() => decodeChunkCanonical(c))
          : Isolate.run(() => decodeChunkOurs(c)),
  ]);
  sw.stop();
  if (results.fold<int>(0, (a, b) => a + b) < 0) {
    throw StateError('x');
  }
  return sw.elapsedMicroseconds / 1000;
}

Future<double> _bestParMs(
  int times,
  List<List<String>> chunks, {
  required bool canonical,
}) async {
  var best = double.infinity;
  for (var i = 0; i < times; i++) {
    final t = await _parMs(chunks, canonical: canonical);
    if (t < best) {
      best = t;
    }
  }
  return best;
}

Future<void> main() async {
  const m = 1000;
  const membersEach = 120;
  final docs = List.generate(
    m,
    (i) => const JSONEncoder().encodeToString(makeTeam(membersEach, salt: i)),
  );

  print('=' * 78);
  print('Paralelismo (isolates): decode de $m documentos × $membersEach membros');
  print('CPUs disponíveis: ${Platform.numberOfProcessors}');
  print('=' * 78);

  // Baselines sequenciais (no isolate principal, sem cópia).
  final seqOurs = _seqMs(() => decodeChunkOurs(docs));
  final seqCanon = _seqMs(() => decodeChunkCanonical(docs));
  print('\nSequencial (1 isolate):');
  print('    canônico ${seqCanon.toStringAsFixed(1)} ms   |   '
      'ours ${seqOurs.toStringAsFixed(1)} ms');

  print('\nParalelo (K isolates) — speedup vs sequencial:');
  print('  K   canônico                 acdg_foundations');
  for (final k in [1, 2, 4, 8]) {
    final chunks = chunk(docs, k);
    final pc = await _bestParMs(3, chunks, canonical: true);
    final po = await _bestParMs(3, chunks, canonical: false);
    final spc = seqCanon / pc;
    final spo = seqOurs / po;
    print('  ${k.toString().padRight(3)} '
        '${'${pc.toStringAsFixed(1)} ms (${spc.toStringAsFixed(2)}×)'.padRight(24)} '
        '${po.toStringAsFixed(1)} ms (${spo.toStringAsFixed(2)}×)');
  }
  print('\nNota: K=1 paga a cópia da mensagem + spawn do isolate (sem ganho).');
  print('O ganho aparece a partir de K=2 e satura perto do nº de CPUs.');
}
