/// `acdg_foundations`
///
/// Recriação fiel — em Dart puro, sem dependências — dos protocolos e tipos de
/// valor fundamentais da stdlib do Swift, preservando a INTENÇÃO e a
/// CONSEQUÊNCIA prática de cada um:
///
///  - [Optional]     — `enum Optional<Wrapped>` (`Some`/`None`)
///  - Optional Binding — `if let` ([OptionalIfLet.ifLet]), `guard let`
///    ([OptionalGuardLet.guardLet]) e o escopo encadeado [binding]; `switch`
///    funciona nativamente sobre os casos `Some`/`None`.
///  - [Equatable]    — igualdade de valor (`==`)
///  - [Hashable]     — `Equatable` + `hash(into:)` (via [Hasher])
///  - [Comparable]   — `Equatable` + ordem total (`<`)
///  - [Identifiable] — identidade estável (`id`) + [ObjectIdentifier]
///  - [Copyable]     — cópia independente; e `~Copyable` via [NonCopyable]
///  - [BitwiseCopyable] — marcador de tipos triviais (`memcpy`)
///  - [Escapable]    — lifetime livre; e `~Escapable` via [NonEscapable]
///  - [CustomStringConvertible] / [CustomDebugStringConvertible] /
///    [LosslessStringConvertible] — representação textual (`description`,
///    `debugDescription`) + [describing]/[reflecting]
///  - [CaseIterable] — coleção de todos os casos (`allCases`)
///  - [RawRepresentable] — tipo lastreado por valor bruto (`rawValue`)
///  - Encoding/Decoding — [Encodable]/[Decodable]/[Codable], [Encoder]/[Decoder],
///    containers ([KeyedEncodingContainer] etc.), [CodingKey], [EncodingError]/
///    [DecodingError] e os coders concretos [JSONEncoder]/[JSONDecoder]
///  - Initialization with Literals — os protocolos `ExpressibleBy*Literal`
///    (reificados), [StringInterpolationProtocol]/[DefaultStringInterpolation] e
///    [StaticBigInt]
library;

export 'src/coding/codable.dart';
export 'src/coding/coding_error.dart';
export 'src/coding/coding_key.dart';
export 'src/coding/json.dart';
export 'src/comparable.dart';
export 'src/copyable.dart';
export 'src/equatable.dart';
export 'src/escapable.dart';
export 'src/hashable.dart';
export 'src/hasher.dart';
export 'src/identifiable.dart';
export 'src/literals.dart';
export 'src/optional.dart';
export 'src/optional_binding.dart';
export 'src/raw_representation.dart';
export 'src/string_representation.dart';
