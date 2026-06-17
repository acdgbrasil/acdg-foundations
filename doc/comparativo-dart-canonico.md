# `acdg_foundations` vs Dart canônico — quando usar cada um

Este documento compara as abstrações de `acdg_foundations` (inspiradas na stdlib
do Swift) com os caminhos **canônicos do Dart** (`dart:core`, `dart:convert`,
tipos nullable). Inclui benchmarks medidos e um guia de decisão.

> **Resumo honesto:** o Dart canônico é mais rápido e é o que o ecossistema
> espera — use-o em caminhos quentes (hot paths), serialização em massa e loops
> apertados. `acdg_foundations` entrega **ergonomia, explicitude e vocabulário
> familiar** (ótimo na camada de domínio, em times vindos de Swift, e onde
> clareza importa mais que throughput). Os overheads, fora o `Optional` em loop,
> são pequenos em termos absolutos.

## Resultados de performance (medidos)

Apple M2 (arm64), Dart 3.12.1, compilado **AOT** (`dart compile exe`). Reproduza com:

```bash
dart compile exe benchmark/comparison_benchmark.dart -o /tmp/bench && /tmp/bench
```

| Cenário | Canônico | `acdg_foundations` | Razão |
|---|--:|--:|--:|
| Igualdade + `Set` (2k pontos) | ~103 µs | ~130 µs | **1,3× mais lento** |
| `Optional`/nullable (1k chains) | ~0,9 µs | ~37 µs | **~41× mais lento** |
| JSON encode (50 membros) | ~42 µs | ~81 µs | **1,9× mais lento** |
| JSON decode (50 membros) | ~22 µs | ~60 µs | **2,6× mais lento** |
| Sort `Comparable` (2k pontos) | ~313 µs | ~214 µs | **1,5× mais RÁPIDO** ✅ |

Leitura: a *razão* é o que importa (tempos absolutos variam por máquina). Note
dois fatos:

- **O `Optional` perde feio em razão (~41×)** — porque o pipeline nullable
  canônico é inlinado para quase nada (0,9 µs/1000 chains), enquanto cada
  `map`/`flatMap` aloca um `Some`/`None`. Mas em **valor absoluto** são ~37 ns por
  cadeia: irrelevante, a menos que você faça milhões disso por frame.
- **Nosso `Comparable` ganha** do `compareTo` canônico: `isLessThan` usa
  operadores diretos com short-circuit, evitando os dois `int.compareTo`.

## Análise por recurso

### Igualdade / Hash — `Equatable`/`Hashable` vs `==`/`hashCode`

| | Canônico (`==`/`hashCode` à mão) | `acdg_foundations` |
|---|---|---|
| **Prós** | Zero overhead; `Object.hash` é otimizado | Contrato nomeado; você só escreve `isEqual`/`hash`; difícil esquecer o hash |
| **Contras** | Boilerplate fácil de errar (esquecer `hashCode`, `==` assimétrico) | `Hasher` é alocado a cada `hashCode`; checagem extra de `runtimeType` (~1,3×) |

**Use canônico** em value objects muito quentes (chaves de `Map`/`Set` em loops
críticos). **Use `acdg_foundations`** na camada de domínio, pela segurança (o
mixin garante `==`/`hashCode` coerentes) e legibilidade.

### Ordenação — `Comparable`

Nosso `Comparable` dá os 4 operadores (`< <= > >=`) **e** interopera com
`List.sort` (implementa `dart:core` `Comparable`). Foi inclusive **mais rápido**
no benchmark. O único custo é o sombreamento do nome `Comparable` do core (use
`core.Comparable` quando precisar do tipo do SDK). **Vantagem clara para
`acdg_foundations`** aqui — mais expressivo e sem custo.

### Ausência — `Optional<T>` vs `T?` nullable

| | Canônico (`T?`) | `acdg_foundations` (`Optional<T>`) |
|---|---|---|
| **Prós** | Zero alocação; promoção de fluxo nativa (`if (x != null)`); `??`, `?.` | `map`/`flatMap`/`guardLet`/`binding`; **distingue `none` de `some(null)`** (`Optional<int?>`), o que `int??` não faz; ausência vira valor de 1ª classe |
| **Contras** | Não compõe como mônada; não distingue "ausente" de "presente-mas-nulo" em genéricos | **~41× em loop** por boxing; mais alocação/GC |

**Use `T?`** em hot paths e na maioria do código Dart idiomático. **Use
`Optional`** quando a ausência é semanticamente importante e você quer o pipeline
explícito (`map`/`flatMap`), ou quando precisa diferenciar `none` de
`some(null)`. **Evite `Optional` dentro de loops apertados.**

### Serialização — `Codable`/`JSONEncoder` vs `dart:convert` + `toJson`/`fromJson`

| | Canônico (`jsonEncode`/`jsonDecode`) | `acdg_foundations` (`Codable`) |
|---|---|---|
| **Prós** | Parser/serializer nativos e otimizados (~2–2,6× mais rápido); padrão do ecossistema | Arquitetura desacoplada (encoder plugável); erros com `codingPath`; decode tipado via `Decodable<T>`; sem `as` espalhado |
| **Contras** | `toJson`/`fromJson` manuais, repetitivos e *stringly-typed* (`j['x'] as int`) | Mais lento; mais cerimônia (fábrica `decoder`); reimplementa o que o SDK já faz |

**Use `dart:convert`** para serialização de produção, payloads grandes e
interоп com o ecossistema (sempre será mais rápido). **Use `Codable`** para
estudar/portar a arquitetura do Swift, quando quiser erros ricos com caminho, ou
encoders plugáveis — não como substituto do `dart:convert` em hot paths.

### Demais (`CustomStringConvertible`, `CaseIterable`, `RawRepresentable`, literais, `Copyable`/`Escapable`)

São majoritariamente **açúcar semântico** sobre recursos nativos
(`toString()`, `enum.values`, enums com campo, construtores `const`). Custo de
runtime ~zero; o "ganho" é vocabulário familiar e contratos explícitos, o "custo"
é uma camada a mais. As emulações de `~Copyable`/`~Escapable` adicionam um
guard barato por acesso — desprezível, e o objetivo delas é **segurança em
tempo de execução** (trap em use-after-consume / escape), não performance.

## Alocação e GC

`dart compile exe benchmark/allocation_benchmark.dart -o /tmp/alloc && /tmp/alloc`

**Footprint retido** (1.000.000 elementos, RSS como proxy):

| Estrutura | Memória | Por quê |
|---|--:|---|
| `List<int?>` | ~16 MB | `int` é Smi (tagged, sem box) |
| `List<Optional<int>>` | ~34 MB | cada `Some` é um objeto no heap |

**Churn** (5.000.000 de pipelines de vida curta):

| | Tempo | Lixo gerado |
|---|--:|---|
| nullable | ~5 ms | 0 alocação no heap |
| `Optional` (`map`/`flatMap`) | ~224 ms | ~15M objetos efêmeros |

O `maxRss` ficou ~100 MB durante o churn: o GC **reclama** o lixo (a memória não
explode), mas o custo aparece no **tempo** (~45× neste caso). Conclusão: o
`Optional` troca memória + trabalho de GC por expressividade. Ótimo na camada de
domínio; em **coleções grandes** ou **loops alocadores** prefira `T?`. Dica: use
`const Optional.none()` (singleton canonicalizado) onde possível.

## Payloads grandes (a escala não muda o quadro)

Payload de ~0,4 MB de JSON (5000 membros), melhor de 5:

| Operação | Canônico | `acdg_foundations` | Razão | Throughput |
|---|--:|--:|--:|---|
| encode | ~3,9 ms | ~8,0 ms | 2,1× | 93 vs 45 MB/s |
| decode | ~2,4 ms | ~8,1 ms | 3,3× | 150 vs 45 MB/s |

A diferença é **consistente com os microbenchmarks** — não há surpresa em escala.
Para payloads grandes em produção, use `dart:convert`.

## Paralelismo e concorrência (isolates + async)

O modelo do Dart: **concorrência** = `async`/event-loop (uma thread por isolate,
**sem data races**); **paralelismo** = **isolates** (heaps separados, comunicação
por **cópia** de mensagem). Não há memória mutável compartilhada.

**Corretude (testada em `test/concurrency_test.dart`):**
- Nossos value types **são "Sendable"**: `Optional`, value objects `Equatable` e
  resultados `Codable` atravessam isolates intactos (a igualdade se preserva após
  a cópia).
- A lib **não tem estado global mutável** → é re-entrante e isolate-safe. Decode
  paralelo em N isolates dá exatamente o mesmo resultado do sequencial.
- Concorrência async (1000 decodes via `Future.wait`) é race-free por construção
  (operações puras, um isolate).

**Speedup (8 CPUs, decode em K isolates; run representativa):**

| K | canônico | `acdg_foundations` |
|--:|--:|--:|
| 1 | 0,98× (taxa de cópia) | 1,00× |
| 2 | ~2,0× | ~1,9× |
| 4 | ~2,9× | ~2,6× |
| 8 | ~3,4× | ~3,7× |

Achados (honestos):
- **Há speedup real**, mas **sublinear** — limitado pela cópia de mensagem + spawn
  do isolate. `K=1` é só imposto (cópia sem paralelismo).
- A nossa lib escala **relativamente tão bem ou melhor**: mais compute por
  documento amortiza o custo fixo de cópia. E como o decode `Codable` aloca muito,
  **dividir o trabalho entre isolates reduz a pressão de GC por isolate** — em
  algumas runs isso rende speedup quase linear ou até superlinear (com **alta
  variância**, pois é sensível ao GC). Meça no seu workload.

**Diretrizes:**
- Trabalho **CPU-bound em lote** (parsear muitos documentos, transformar grandes
  conjuntos) → use isolates (`Isolate.run` / `compute` no Flutter). Ambas as libs
  paralelizam bem.
- Passe **strings/bytes crus** para o isolate e decodifique lá dentro; evite copiar
  grafos de objetos grandes entre isolates (a cópia custa).
- Os value types imutáveis viajam com segurança (são copiados). **Não** compartilhe
  uma instância de `NonCopyable`/`NonEscapable` entre isolates esperando semântica
  de move: o envio **copia**, então cada isolate recebe a sua — os guards são
  por-isolate.
- IO-bound → `async` puro basta, sem isolates.

---

### Nota pratica: quando isolates valem num app comum

**Na maioria dos apps comuns, NÃO valem.** O payload típico de uma API é pequeno
(KB a dezenas de KB) e decodifica em microssegundos a 1–2 ms. O custo de spawn
(~1–5 ms) + cópia da mensagem **já é maior que o trabalho** — você gasta mais pra
paralelizar do que economiza. Âncora: `dart:convert` faz ~150 MB/s e o orçamento
de um frame a 60fps é ~16 ms → só uma decodificação de **~2 MB** estoura um frame.
**Abaixo de algumas centenas de KB, nem toque em isolate.**

**Padrão:** decodifique no isolate principal e siga. Vá para isolate só quando:

1. **Flutter + payload grande travando a UI (jank).** Aqui o objetivo é
   **responsividade, não throughput** — tirar o trabalho da thread de UI. Até
   **`K=1`** (que para throughput é "só imposto") **é vitória**, porque mantém
   60fps. Ferramenta idiomática: **`compute()`**. Ex.: abrir lista/catálogo
   grande, parsear um arquivo baixado, decodificar um blob de cache no startup.
2. **Worker/CLI de lote** (import/export/ETL, processar upload com milhares de
   registros, logs). Aqui o paralelismo de throughput ajuda de verdade — mas é
   território de *batch*, não do handler de uma request pequena.
3. **Compute pesado de verdade** (imagem, cripto, ML, grandes transformações).
   Decode é só um exemplo; o que justifica isolate é **CPU pegando fogo**.

**E sendo honesto sobre esta lib:** nesse hot path você usaria
**`dart:convert` + `compute()`**, **não** `acdg_foundations` (~2–3× mais lenta no
decode). Nossa lib é para **expressividade na borda do domínio**, não para esse
caminho. A dica "passe strings/bytes crus e decodifique dentro do isolate" é
**condicional**: só vale *depois* que você decidiu usar isolate — é "se for fazer,
faça assim pra minimizar a cópia", não "você deveria fazer isso".

## Guia de decisão (TL;DR)

**Prefira o Dart canônico quando:**
- O código está num **hot path** (loops apertados, parsing em massa, render de frame).
- Você serializa **muitos** dados (use `dart:convert`).
- O time/ecossistema espera o idioma Dart padrão.
- Você quer o mínimo de dependências conceituais.

**Prefira `acdg_foundations` quando:**
- Está na **camada de domínio**, onde clareza > microssegundos.
- O time vem de **Swift** e o vocabulário (`Equatable`, `Optional`, `Codable`…) reduz atrito.
- Quer **contratos nomeados e seguros** (mixins que garantem `==`/`hashCode`/ordem coerentes).
- A **ausência é semântica** e você quer pipeline explícito (`Optional.map/flatMap`, `guardLet`).
- Precisa diferenciar `none` de `some(null)`, ou quer erros de decode com `codingPath`.
- Está **estudando/portando** design do Swift, ou quer código auditável e sem libs.

**Regra de ouro:** use `acdg_foundations` para **expressividade na borda do
domínio** e o Dart canônico para **performance no núcleo**. Misturar é ok — eles
interoperam (nosso `Comparable` faz `sort`, nosso `Optional` tem `toNullable`).
