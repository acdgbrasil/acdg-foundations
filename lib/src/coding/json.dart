import 'codable.dart';
import 'coding_error.dart';
import 'coding_key.dart';

/// Coder concreto: codifica um [Encodable] para uma ÁRVORE JSON nativa do Dart
/// (`Map`/`List`/`String`/`num`/`bool`/`null`) e, opcionalmente, para uma string
/// JSON via [JSONSerialization]. Espelha o `JSONEncoder` do Foundation.
final class JSONEncoder {
  const JSONEncoder({this.userInfo = const {}});

  /// `var userInfo: [CodingUserInfoKey: Any]`.
  final Map<CodingUserInfoKey, Object?> userInfo;

  /// Codifica [value] para a árvore JSON (`Object?`).
  Object? encode(Encodable value) {
    final ref = _Ref();
    value.encode(_TreeEncoder(const [], ref, userInfo));
    return ref.value;
  }

  /// Codifica [value] diretamente para uma string JSON.
  String encodeToString(Encodable value) =>
      JSONSerialization.stringify(encode(value));
}

/// Coder concreto: decodifica um `T` a partir de uma árvore JSON nativa ou de uma
/// string JSON. Espelha o `JSONDecoder` do Foundation.
final class JSONDecoder {
  const JSONDecoder({this.userInfo = const {}});

  /// `var userInfo: [CodingUserInfoKey: Any]`.
  final Map<CodingUserInfoKey, Object?> userInfo;

  /// Decodifica a partir de uma árvore JSON (`Object?`), usando a fábrica [type].
  T decode<T>(Decodable<T> type, Object? from) =>
      type.decode(_TreeDecoder(const [], from, userInfo));

  /// Decodifica a partir de uma string JSON.
  T decodeFromString<T>(Decodable<T> type, String json) =>
      decode(type, JSONSerialization.parse(json));
}

// === Encoder concreto (árvore) =============================================

final class _Ref {
  Object? value;
}

Object? _encodeValue(
  Object? value,
  List<CodingKey> path,
  Map<CodingUserInfoKey, Object?> userInfo,
) {
  if (value == null || value is bool || value is num || value is String) {
    return value;
  }
  if (value is Encodable) {
    final ref = _Ref();
    value.encode(_TreeEncoder(path, ref, userInfo));
    return ref.value;
  }
  throw EncodingError.invalidValue(
    value,
    CodingContext(
      codingPath: path,
      debugDescription:
          'O valor do tipo ${value.runtimeType} não é Encodable nem um '
          'primitivo JSON.',
    ),
  );
}

final class _TreeEncoder implements Encoder {
  _TreeEncoder(this.codingPath, this._ref, this.userInfo);

  @override
  final List<CodingKey> codingPath;
  @override
  final Map<CodingUserInfoKey, Object?> userInfo;
  final _Ref _ref;

  @override
  KeyedEncodingContainer<K> container<K extends CodingKey>() {
    final map = <String, Object?>{};
    _ref.value = map;
    return KeyedEncodingContainer<K>(
      _KeyedTreeEncoding<K>(codingPath, map, userInfo),
    );
  }

  @override
  UnkeyedEncodingContainer unkeyedContainer() {
    final list = <Object?>[];
    _ref.value = list;
    return _UnkeyedTreeEncoding(codingPath, list, userInfo);
  }

  @override
  SingleValueEncodingContainer singleValueContainer() =>
      _SingleTreeEncoding(codingPath, _ref, userInfo);
}

final class _KeyedTreeEncoding<K extends CodingKey>
    implements KeyedEncodingContainerProtocol<K> {
  _KeyedTreeEncoding(this.codingPath, this._map, this.userInfo);

  @override
  final List<CodingKey> codingPath;
  final Map<String, Object?> _map;
  final Map<CodingUserInfoKey, Object?> userInfo;

  @override
  void encodeNil({required K forKey}) => _map[forKey.stringValue] = null;

  @override
  void encode(Object? value, {required K forKey}) => _map[forKey.stringValue] =
      _encodeValue(value, [...codingPath, forKey], userInfo);

  @override
  void encodeIfPresent(Object? value, {required K forKey}) {
    if (value != null) {
      encode(value, forKey: forKey);
    }
  }

  @override
  KeyedEncodingContainer<NK> nestedContainer<NK extends CodingKey>({
    required K forKey,
  }) {
    final map = <String, Object?>{};
    _map[forKey.stringValue] = map;
    return KeyedEncodingContainer<NK>(
      _KeyedTreeEncoding<NK>([...codingPath, forKey], map, userInfo),
    );
  }

  @override
  UnkeyedEncodingContainer nestedUnkeyedContainer({required K forKey}) {
    final list = <Object?>[];
    _map[forKey.stringValue] = list;
    return _UnkeyedTreeEncoding([...codingPath, forKey], list, userInfo);
  }
}

final class _UnkeyedTreeEncoding implements UnkeyedEncodingContainer {
  _UnkeyedTreeEncoding(this.codingPath, this._list, this.userInfo);

  @override
  final List<CodingKey> codingPath;
  final List<Object?> _list;
  final Map<CodingUserInfoKey, Object?> userInfo;

  @override
  int get count => _list.length;

  @override
  void encodeNil() => _list.add(null);

  @override
  void encode(Object? value) => _list.add(
        _encodeValue(value, [...codingPath, IntCodingKey(_list.length)], userInfo),
      );

  @override
  KeyedEncodingContainer<NK> nestedContainer<NK extends CodingKey>() {
    final map = <String, Object?>{};
    _list.add(map);
    return KeyedEncodingContainer<NK>(
      _KeyedTreeEncoding<NK>(
        [...codingPath, IntCodingKey(_list.length - 1)],
        map,
        userInfo,
      ),
    );
  }

  @override
  UnkeyedEncodingContainer nestedUnkeyedContainer() {
    final list = <Object?>[];
    _list.add(list);
    return _UnkeyedTreeEncoding(
      [...codingPath, IntCodingKey(_list.length - 1)],
      list,
      userInfo,
    );
  }
}

final class _SingleTreeEncoding implements SingleValueEncodingContainer {
  _SingleTreeEncoding(this.codingPath, this._ref, this.userInfo);

  @override
  final List<CodingKey> codingPath;
  final _Ref _ref;
  final Map<CodingUserInfoKey, Object?> userInfo;

  @override
  void encodeNil() => _ref.value = null;

  @override
  void encode(Object? value) =>
      _ref.value = _encodeValue(value, codingPath, userInfo);
}

// === Decoder concreto (árvore) =============================================

final class _TreeDecoder implements Decoder {
  _TreeDecoder(this.codingPath, this._value, this.userInfo);

  @override
  final List<CodingKey> codingPath;
  @override
  final Map<CodingUserInfoKey, Object?> userInfo;
  final Object? _value;

  @override
  KeyedDecodingContainer<K> container<K extends CodingKey>() {
    final v = _value;
    if (v is! Map) {
      throw DecodingError.typeMismatch(
        Map,
        CodingContext(
          codingPath: codingPath,
          debugDescription: 'Esperava um objeto JSON, achou ${v.runtimeType}.',
        ),
      );
    }
    return KeyedDecodingContainer<K>(
      _KeyedTreeDecoding<K>(codingPath, v, userInfo),
    );
  }

  @override
  UnkeyedDecodingContainer unkeyedContainer() {
    final v = _value;
    if (v is! List) {
      throw DecodingError.typeMismatch(
        List,
        CodingContext(
          codingPath: codingPath,
          debugDescription: 'Esperava um array JSON, achou ${v.runtimeType}.',
        ),
      );
    }
    return _UnkeyedTreeDecoding(codingPath, v, userInfo);
  }

  @override
  SingleValueDecodingContainer singleValueContainer() =>
      _SingleTreeDecoding(codingPath, _value, userInfo);
}

final class _KeyedTreeDecoding<K extends CodingKey>
    implements KeyedDecodingContainerProtocol<K> {
  _KeyedTreeDecoding(this.codingPath, this._map, this.userInfo);

  @override
  final List<CodingKey> codingPath;
  final Map<Object?, Object?> _map;
  final Map<CodingUserInfoKey, Object?> userInfo;

  CodingContext _ctx(K key, String message) => CodingContext(
        codingPath: [...codingPath, key],
        debugDescription: message,
      );

  Object? _require(K key) {
    if (!_map.containsKey(key.stringValue)) {
      throw DecodingError.keyNotFound(
        key,
        _ctx(key, 'Sem valor para a chave "${key.stringValue}".'),
      );
    }
    return _map[key.stringValue];
  }

  Object? _requireNonNull(K key) {
    final value = _require(key);
    if (value == null) {
      throw DecodingError.valueNotFound(
        Object,
        _ctx(key, 'Valor nulo para a chave "${key.stringValue}".'),
      );
    }
    return value;
  }

  @override
  List<CodingKey> get allKeys =>
      _map.keys.map((k) => StringCodingKey('$k')).toList();

  @override
  bool contains(K key) => _map.containsKey(key.stringValue);

  @override
  bool decodeNil({required K forKey}) {
    if (!_map.containsKey(forKey.stringValue)) {
      throw DecodingError.keyNotFound(
        forKey,
        _ctx(forKey, 'Sem valor para a chave "${forKey.stringValue}".'),
      );
    }
    return _map[forKey.stringValue] == null;
  }

  @override
  bool decodeBool({required K forKey}) {
    final v = _requireNonNull(forKey);
    if (v is bool) {
      return v;
    }
    throw DecodingError.typeMismatch(
      bool,
      _ctx(forKey, 'Esperava Bool, achou ${v.runtimeType}.'),
    );
  }

  @override
  int decodeInt({required K forKey}) {
    final v = _requireNonNull(forKey);
    if (v is int) {
      return v;
    }
    if (v is double && v == v.roundToDouble()) {
      return v.toInt();
    }
    throw DecodingError.typeMismatch(
      int,
      _ctx(forKey, 'Esperava Int, achou ${v.runtimeType}.'),
    );
  }

  @override
  double decodeDouble({required K forKey}) {
    final v = _requireNonNull(forKey);
    if (v is num) {
      return v.toDouble();
    }
    throw DecodingError.typeMismatch(
      double,
      _ctx(forKey, 'Esperava Double, achou ${v.runtimeType}.'),
    );
  }

  @override
  String decodeString({required K forKey}) {
    final v = _requireNonNull(forKey);
    if (v is String) {
      return v;
    }
    throw DecodingError.typeMismatch(
      String,
      _ctx(forKey, 'Esperava String, achou ${v.runtimeType}.'),
    );
  }

  @override
  T decode<T>(Decodable<T> type, {required K forKey}) {
    _require(forKey);
    return type.decode(
      _TreeDecoder([...codingPath, forKey], _map[forKey.stringValue], userInfo),
    );
  }

  @override
  T? decodeIfPresent<T>(Decodable<T> type, {required K forKey}) {
    if (!_map.containsKey(forKey.stringValue) ||
        _map[forKey.stringValue] == null) {
      return null;
    }
    return type.decode(
      _TreeDecoder([...codingPath, forKey], _map[forKey.stringValue], userInfo),
    );
  }

  @override
  String? decodeStringIfPresent({required K forKey}) {
    if (!_map.containsKey(forKey.stringValue) ||
        _map[forKey.stringValue] == null) {
      return null;
    }
    return decodeString(forKey: forKey);
  }

  @override
  int? decodeIntIfPresent({required K forKey}) {
    if (!_map.containsKey(forKey.stringValue) ||
        _map[forKey.stringValue] == null) {
      return null;
    }
    return decodeInt(forKey: forKey);
  }

  @override
  KeyedDecodingContainer<NK> nestedContainer<NK extends CodingKey>({
    required K forKey,
  }) {
    final v = _requireNonNull(forKey);
    if (v is! Map) {
      throw DecodingError.typeMismatch(
        Map,
        _ctx(forKey, 'Esperava objeto aninhado em "${forKey.stringValue}".'),
      );
    }
    return KeyedDecodingContainer<NK>(
      _KeyedTreeDecoding<NK>([...codingPath, forKey], v, userInfo),
    );
  }

  @override
  UnkeyedDecodingContainer nestedUnkeyedContainer({required K forKey}) {
    final v = _requireNonNull(forKey);
    if (v is! List) {
      throw DecodingError.typeMismatch(
        List,
        _ctx(forKey, 'Esperava array aninhado em "${forKey.stringValue}".'),
      );
    }
    return _UnkeyedTreeDecoding([...codingPath, forKey], v, userInfo);
  }
}

final class _UnkeyedTreeDecoding implements UnkeyedDecodingContainer {
  _UnkeyedTreeDecoding(this.codingPath, this._list, this.userInfo);

  @override
  final List<CodingKey> codingPath;
  final List<Object?> _list;
  final Map<CodingUserInfoKey, Object?> userInfo;
  int _index = 0;

  @override
  int? get count => _list.length;

  @override
  bool get isAtEnd => _index >= _list.length;

  @override
  int get currentIndex => _index;

  CodingContext _ctx(String message) => CodingContext(
        codingPath: [...codingPath, IntCodingKey(_index)],
        debugDescription: message,
      );

  Object? _next() {
    if (isAtEnd) {
      throw DecodingError.valueNotFound(
        Object,
        _ctx('Fim do array — não há mais valores para decodificar.'),
      );
    }
    return _list[_index++];
  }

  @override
  bool decodeNil() {
    if (isAtEnd) {
      throw DecodingError.valueNotFound(
        Object,
        _ctx('Fim do array — não há mais valores para decodificar.'),
      );
    }
    if (_list[_index] == null) {
      _index++;
      return true;
    }
    return false;
  }

  @override
  bool decodeBool() {
    final v = _next();
    if (v is bool) {
      return v;
    }
    throw DecodingError.typeMismatch(bool, _ctx('Esperava Bool.'));
  }

  @override
  int decodeInt() {
    final v = _next();
    if (v is int) {
      return v;
    }
    if (v is double && v == v.roundToDouble()) {
      return v.toInt();
    }
    throw DecodingError.typeMismatch(int, _ctx('Esperava Int.'));
  }

  @override
  double decodeDouble() {
    final v = _next();
    if (v is num) {
      return v.toDouble();
    }
    throw DecodingError.typeMismatch(double, _ctx('Esperava Double.'));
  }

  @override
  String decodeString() {
    final v = _next();
    if (v is String) {
      return v;
    }
    throw DecodingError.typeMismatch(String, _ctx('Esperava String.'));
  }

  @override
  T decode<T>(Decodable<T> type) {
    final v = _next();
    return type.decode(
      _TreeDecoder([...codingPath, IntCodingKey(_index - 1)], v, userInfo),
    );
  }

  @override
  KeyedDecodingContainer<NK> nestedContainer<NK extends CodingKey>() {
    final v = _next();
    if (v is! Map) {
      throw DecodingError.typeMismatch(Map, _ctx('Esperava objeto aninhado.'));
    }
    return KeyedDecodingContainer<NK>(
      _KeyedTreeDecoding<NK>(
        [...codingPath, IntCodingKey(_index - 1)],
        v,
        userInfo,
      ),
    );
  }

  @override
  UnkeyedDecodingContainer nestedUnkeyedContainer() {
    final v = _next();
    if (v is! List) {
      throw DecodingError.typeMismatch(List, _ctx('Esperava array aninhado.'));
    }
    return _UnkeyedTreeDecoding(
      [...codingPath, IntCodingKey(_index - 1)],
      v,
      userInfo,
    );
  }
}

final class _SingleTreeDecoding implements SingleValueDecodingContainer {
  _SingleTreeDecoding(this.codingPath, this._value, this.userInfo);

  @override
  final List<CodingKey> codingPath;
  final Object? _value;
  final Map<CodingUserInfoKey, Object?> userInfo;

  CodingContext _ctx(String message) =>
      CodingContext(codingPath: codingPath, debugDescription: message);

  @override
  bool decodeNil() => _value == null;

  @override
  bool decodeBool() {
    final v = _value;
    if (v is bool) {
      return v;
    }
    throw DecodingError.typeMismatch(
      bool,
      _ctx('Esperava Bool, achou ${v.runtimeType}.'),
    );
  }

  @override
  int decodeInt() {
    final v = _value;
    if (v is int) {
      return v;
    }
    if (v is double && v == v.roundToDouble()) {
      return v.toInt();
    }
    throw DecodingError.typeMismatch(
      int,
      _ctx('Esperava Int, achou ${v.runtimeType}.'),
    );
  }

  @override
  double decodeDouble() {
    final v = _value;
    if (v is num) {
      return v.toDouble();
    }
    throw DecodingError.typeMismatch(
      double,
      _ctx('Esperava Double, achou ${v.runtimeType}.'),
    );
  }

  @override
  String decodeString() {
    final v = _value;
    if (v is String) {
      return v;
    }
    throw DecodingError.typeMismatch(
      String,
      _ctx('Esperava String, achou ${v.runtimeType}.'),
    );
  }

  @override
  T decode<T>(Decodable<T> type) =>
      type.decode(_TreeDecoder(codingPath, _value, userInfo));
}

// === Serialização JSON (string) — escrita à mão, sem dart:convert ==========

/// Conversão entre a árvore JSON nativa do Dart e uma string JSON, implementada
/// do zero (sem `dart:convert`). Espelha o `JSONSerialization` do Foundation.
final class JSONSerialization {
  const JSONSerialization._();

  /// Serializa uma árvore JSON (`Map`/`List`/`String`/`num`/`bool`/`null`) para
  /// uma string JSON.
  static String stringify(Object? value) {
    final buffer = StringBuffer();
    _writeValue(value, buffer);
    return buffer.toString();
  }

  /// Faz o parse de uma string JSON para uma árvore JSON nativa.
  static Object? parse(String source) {
    final parser = _JsonParser(source);
    parser._skipWhitespace();
    final value = parser._parseValue();
    parser._skipWhitespace();
    if (!parser._isAtEnd) {
      throw FormatException('Conteúdo extra após o valor JSON', source, parser._pos);
    }
    return value;
  }

  static void _writeValue(Object? value, StringBuffer buffer) {
    switch (value) {
      case null:
        buffer.write('null');
      case final bool b:
        buffer.write(b ? 'true' : 'false');
      case final int i:
        buffer.write(i.toString());
      case final double d:
        if (!d.isFinite) {
          throw ArgumentError('JSON não suporta NaN/Infinity: $d');
        }
        buffer.write(d.toString());
      case final String s:
        _writeString(s, buffer);
      case final List<Object?> list:
        buffer.write('[');
        for (var i = 0; i < list.length; i++) {
          if (i > 0) {
            buffer.write(',');
          }
          _writeValue(list[i], buffer);
        }
        buffer.write(']');
      case final Map<Object?, Object?> map:
        buffer.write('{');
        var first = true;
        map.forEach((key, val) {
          if (!first) {
            buffer.write(',');
          }
          first = false;
          _writeString('$key', buffer);
          buffer.write(':');
          _writeValue(val, buffer);
        });
        buffer.write('}');
      default:
        throw ArgumentError('Tipo não serializável em JSON: ${value.runtimeType}');
    }
  }

  static void _writeString(String s, StringBuffer buffer) {
    buffer.write('"');
    for (final unit in s.codeUnits) {
      switch (unit) {
        case 0x22:
          buffer.write(r'\"');
        case 0x5C:
          buffer.write(r'\\');
        case 0x08:
          buffer.write(r'\b');
        case 0x0C:
          buffer.write(r'\f');
        case 0x0A:
          buffer.write(r'\n');
        case 0x0D:
          buffer.write(r'\r');
        case 0x09:
          buffer.write(r'\t');
        default:
          if (unit < 0x20) {
            buffer.write('\\u');
            buffer.write(unit.toRadixString(16).padLeft(4, '0'));
          } else {
            buffer.writeCharCode(unit);
          }
      }
    }
    buffer.write('"');
  }
}

final class _JsonParser {
  _JsonParser(this._source);

  final String _source;
  int _pos = 0;

  bool get _isAtEnd => _pos >= _source.length;
  int get _current => _source.codeUnitAt(_pos);

  FormatException _error(String message) =>
      FormatException(message, _source, _pos);

  void _skipWhitespace() {
    while (!_isAtEnd) {
      final c = _current;
      if (c == 0x20 || c == 0x09 || c == 0x0A || c == 0x0D) {
        _pos++;
      } else {
        break;
      }
    }
  }

  Object? _parseValue() {
    _skipWhitespace();
    if (_isAtEnd) {
      throw _error('Valor JSON esperado');
    }
    final c = _current;
    switch (c) {
      case 0x7B: // {
        return _parseObject();
      case 0x5B: // [
        return _parseArray();
      case 0x22: // "
        return _parseString();
      case 0x74: // t
        return _parseLiteral('true', true);
      case 0x66: // f
        return _parseLiteral('false', false);
      case 0x6E: // n
        return _parseLiteral('null', null);
      default:
        if (c == 0x2D || (c >= 0x30 && c <= 0x39)) {
          return _parseNumber();
        }
        throw _error('Caractere inesperado no JSON');
    }
  }

  Map<String, Object?> _parseObject() {
    _pos++; // consome {
    final map = <String, Object?>{};
    _skipWhitespace();
    if (!_isAtEnd && _current == 0x7D) {
      _pos++; // }
      return map;
    }
    while (true) {
      _skipWhitespace();
      if (_isAtEnd || _current != 0x22) {
        throw _error('Chave (string) esperada');
      }
      final key = _parseString();
      _skipWhitespace();
      if (_isAtEnd || _current != 0x3A) {
        throw _error('":" esperado após a chave');
      }
      _pos++; // :
      final value = _parseValue();
      map[key] = value;
      _skipWhitespace();
      if (_isAtEnd) {
        throw _error('"}" ou "," esperado');
      }
      final sep = _current;
      if (sep == 0x2C) {
        _pos++; // ,
        continue;
      }
      if (sep == 0x7D) {
        _pos++; // }
        break;
      }
      throw _error('"}" ou "," esperado');
    }
    return map;
  }

  List<Object?> _parseArray() {
    _pos++; // consome [
    final list = <Object?>[];
    _skipWhitespace();
    if (!_isAtEnd && _current == 0x5D) {
      _pos++; // ]
      return list;
    }
    while (true) {
      list.add(_parseValue());
      _skipWhitespace();
      if (_isAtEnd) {
        throw _error('"]" ou "," esperado');
      }
      final sep = _current;
      if (sep == 0x2C) {
        _pos++; // ,
        continue;
      }
      if (sep == 0x5D) {
        _pos++; // ]
        break;
      }
      throw _error('"]" ou "," esperado');
    }
    return list;
  }

  String _parseString() {
    _pos++; // consome a aspa de abertura
    final buffer = StringBuffer();
    while (true) {
      if (_isAtEnd) {
        throw _error('String não terminada');
      }
      final c = _current;
      _pos++;
      if (c == 0x22) {
        break; // aspa de fechamento
      }
      if (c == 0x5C) {
        if (_isAtEnd) {
          throw _error('Sequência de escape não terminada');
        }
        final e = _current;
        _pos++;
        switch (e) {
          case 0x22:
            buffer.writeCharCode(0x22);
          case 0x5C:
            buffer.writeCharCode(0x5C);
          case 0x2F:
            buffer.writeCharCode(0x2F);
          case 0x62:
            buffer.writeCharCode(0x08);
          case 0x66:
            buffer.writeCharCode(0x0C);
          case 0x6E:
            buffer.writeCharCode(0x0A);
          case 0x72:
            buffer.writeCharCode(0x0D);
          case 0x74:
            buffer.writeCharCode(0x09);
          case 0x75: // \uXXXX
            if (_pos + 4 > _source.length) {
              throw _error('Escape unicode incompleto');
            }
            final hex = _source.substring(_pos, _pos + 4);
            final code = int.tryParse(hex, radix: 16);
            if (code == null) {
              throw _error('Escape unicode inválido: \\u$hex');
            }
            buffer.writeCharCode(code);
            _pos += 4;
          default:
            throw _error('Sequência de escape inválida');
        }
      } else {
        buffer.writeCharCode(c);
      }
    }
    return buffer.toString();
  }

  Object _parseNumber() {
    final start = _pos;
    if (!_isAtEnd && _current == 0x2D) {
      _pos++; // -
    }
    while (!_isAtEnd && _current >= 0x30 && _current <= 0x39) {
      _pos++;
    }
    var isDouble = false;
    if (!_isAtEnd && _current == 0x2E) {
      isDouble = true;
      _pos++; // .
      while (!_isAtEnd && _current >= 0x30 && _current <= 0x39) {
        _pos++;
      }
    }
    if (!_isAtEnd && (_current == 0x65 || _current == 0x45)) {
      isDouble = true;
      _pos++; // e / E
      if (!_isAtEnd && (_current == 0x2B || _current == 0x2D)) {
        _pos++; // + / -
      }
      while (!_isAtEnd && _current >= 0x30 && _current <= 0x39) {
        _pos++;
      }
    }
    final text = _source.substring(start, _pos);
    if (!isDouble) {
      final i = int.tryParse(text);
      if (i != null) {
        return i;
      }
    }
    final d = double.tryParse(text);
    if (d == null) {
      throw _error('Número JSON inválido: "$text"');
    }
    return d;
  }

  Object? _parseLiteral(String literal, Object? value) {
    if (_pos + literal.length > _source.length ||
        _source.substring(_pos, _pos + literal.length) != literal) {
      throw _error('Literal "$literal" esperado');
    }
    _pos += literal.length;
    return value;
  }
}
