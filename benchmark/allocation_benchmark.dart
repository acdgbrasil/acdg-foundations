// Benchmark de ALOCAÇÃO / GC e PAYLOADS GRANDES.
//
//   dart compile exe benchmark/allocation_benchmark.dart -o /tmp/alloc && /tmp/alloc
//
// Usa ProcessInfo.currentRss/maxRss como PROXY de memória (ruidoso, mas
// ilustrativo). A diferença relativa é o que importa.

import 'dart:convert';
import 'dart:io';

import 'package:acdg_foundations/acdg_foundations.dart';

import 'bench_models.dart';

String _mb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

double _ms(void Function() body) {
  final sw = Stopwatch()..start();
  body();
  sw.stop();
  return sw.elapsedMicroseconds / 1000;
}

double _bestMs(int times, void Function() body) {
  body(); // warmup
  var best = double.infinity;
  for (var i = 0; i < times; i++) {
    final t = _ms(body);
    if (t < best) {
      best = t;
    }
  }
  return best;
}

String _mbps(int bytes, double ms) =>
    (bytes / (1024 * 1024) / (ms / 1000)).toStringAsFixed(0);

void main() {
  print('=' * 78);
  print('Alocação / GC e payloads grandes');
  print('=' * 78);

  // --- 1) Footprint RETIDO: List<Optional<int>> vs List<int?> ---------------
  const n = 1000000;
  final r0 = ProcessInfo.currentRss;
  final nullableList = <int?>[for (var i = 0; i < n; i++) i];
  final r1 = ProcessInfo.currentRss;
  final optionalList = <Optional<int>>[for (var i = 0; i < n; i++) Optional.some(i)];
  final r2 = ProcessInfo.currentRss;
  print('\n[1] Footprint retido de $n elementos (RSS, proxy):');
  print('    List<int?>           ~${_mb(r1 - r0)} MB  (int é Smi, sem box)');
  print('    List<Optional<int>>  ~${_mb(r2 - r1)} MB  (cada Some é um objeto)');
  // mantém vivos para o RSS refletir memória retida
  if (nullableList.length + optionalList.length != 2 * n) {
    throw StateError('sanity');
  }

  // --- 2) CHURN: muitos objetos efêmeros (custo de GC) ----------------------
  const churn = 5000000;
  final tNull = _ms(() {
    var s = 0;
    for (var i = 0; i < churn; i++) {
      final a = i + 1;
      s += a % 3 == 0 ? -1 : a * 2;
    }
    if (s == 1) {
      throw StateError('x');
    }
  });
  final tOpt = _ms(() {
    var s = 0;
    for (var i = 0; i < churn; i++) {
      s += Optional.some(i)
          .map((v) => v + 1)
          .flatMap(
              (v) => v % 3 == 0 ? const Optional<int>.none() : Optional.some(v))
          .map((v) => v * 2)
          .or(-1);
    }
    if (s == 1) {
      throw StateError('x');
    }
  });
  print('\n[2] Churn de $churn pipelines (objetos de vida curta):');
  print('    nullable   ${tNull.toStringAsFixed(0).padLeft(5)} ms  (0 alocação no heap)');
  print('    Optional   ${tOpt.toStringAsFixed(0).padLeft(5)} ms  '
      '(~${(churn * 3 / 1e6).toStringAsFixed(0)}M objetos efêmeros → trabalho de GC)');
  print('    maxRss durante o churn: ~${_mb(ProcessInfo.maxRss)} MB '
      '(o GC mantém limitado apesar do volume)');

  // --- 3) PAYLOAD GRANDE: JSON encode/decode (5000 membros) -----------------
  final big = makeTeam(5000);
  final jsonCanonical = jsonEncode(big.toJson());
  final jsonOurs = const JSONEncoder().encodeToString(big);
  final bytes = jsonOurs.length;

  final encCanon = _bestMs(5, () => jsonEncode(big.toJson()));
  final encOurs = _bestMs(5, () => const JSONEncoder().encodeToString(big));
  final decCanon = _bestMs(
      5, () => Team.fromJson(jsonDecode(jsonCanonical) as Map<String, Object?>));
  final decOurs =
      _bestMs(5, () => const JSONDecoder().decodeFromString(Team.decoder, jsonOurs));

  print('\n[3] Payload grande: ~${_mb(bytes)} MB de JSON (5000 membros):');
  print('    encode  canônico ${encCanon.toStringAsFixed(1).padLeft(6)} ms '
      '(${_mbps(bytes, encCanon).padLeft(4)} MB/s)  |  '
      'ours ${encOurs.toStringAsFixed(1).padLeft(6)} ms '
      '(${_mbps(bytes, encOurs).padLeft(4)} MB/s)');
  print('    decode  canônico ${decCanon.toStringAsFixed(1).padLeft(6)} ms '
      '(${_mbps(bytes, decCanon).padLeft(4)} MB/s)  |  '
      'ours ${decOurs.toStringAsFixed(1).padLeft(6)} ms '
      '(${_mbps(bytes, decOurs).padLeft(4)} MB/s)');
  print('    razão encode ${(encOurs / encCanon).toStringAsFixed(1)}×  |  '
      'razão decode ${(decOurs / decCanon).toStringAsFixed(1)}×');
}
