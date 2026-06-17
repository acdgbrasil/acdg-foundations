import 'package:acdg_foundations/acdg_foundations.dart';
import 'package:test/test.dart';

// === Tipos Codable de exemplo ===============================================

enum AddressKey implements CodingKey {
  street('street'),
  zip('zip');

  const AddressKey(this.stringValue);

  @override
  final String stringValue;
  @override
  int? get intValue => null;
}

final class Address implements Codable {
  const Address({required this.street, required this.zip});

  final String street;
  final int zip;

  @override
  void encode(Encoder encoder) {
    final c = encoder.container<AddressKey>();
    c.encode(street, forKey: AddressKey.street);
    c.encode(zip, forKey: AddressKey.zip);
  }

  static const Decodable<Address> decoder = _AddressDecoder();
}

final class _AddressDecoder implements Decodable<Address> {
  const _AddressDecoder();

  @override
  Address decode(Decoder decoder) {
    final c = decoder.container<AddressKey>();
    return Address(
      street: c.decodeString(forKey: AddressKey.street),
      zip: c.decodeInt(forKey: AddressKey.zip),
    );
  }
}

// Chave com nome customizado (full_name) + nested + lista.
enum UserKey implements CodingKey {
  id('id'),
  fullName('full_name'),
  address('address'),
  tags('tags');

  const UserKey(this.stringValue);

  @override
  final String stringValue;
  @override
  int? get intValue => null;
}

final class User implements Codable {
  const User({
    required this.id,
    required this.fullName,
    required this.address,
    required this.tags,
  });

  final int id;
  final String fullName;
  final Address address;
  final List<String> tags;

  @override
  void encode(Encoder encoder) {
    final c = encoder.container<UserKey>();
    c.encode(id, forKey: UserKey.id);
    c.encode(fullName, forKey: UserKey.fullName);
    c.encode(address, forKey: UserKey.address);
    final tagsC = c.nestedUnkeyedContainer(forKey: UserKey.tags);
    for (final t in tags) {
      tagsC.encode(t);
    }
  }

  static const Decodable<User> decoder = _UserDecoder();
}

final class _UserDecoder implements Decodable<User> {
  const _UserDecoder();

  @override
  User decode(Decoder decoder) {
    final c = decoder.container<UserKey>();
    final tagsC = c.nestedUnkeyedContainer(forKey: UserKey.tags);
    final tags = <String>[];
    while (!tagsC.isAtEnd) {
      tags.add(tagsC.decodeString());
    }
    return User(
      id: c.decodeInt(forKey: UserKey.id),
      fullName: c.decodeString(forKey: UserKey.fullName),
      address: c.decode(Address.decoder, forKey: UserKey.address),
      tags: tags,
    );
  }
}

final class BadThing implements Encodable {
  const BadThing();
  @override
  void encode(Encoder encoder) =>
      encoder.singleValueContainer().encode(DateTime(2020));
}

void main() {
  const user = User(
    id: 7,
    fullName: 'Gabriel',
    address: Address(street: 'Rua A', zip: 60000),
    tags: ['raro', 'genetico'],
  );

  group('Encodable → árvore JSON', () {
    test('estrutura e mapeamento de chaves customizadas', () {
      final tree = const JSONEncoder().encode(user);
      expect(tree, {
        'id': 7,
        'full_name': 'Gabriel',
        'address': {'street': 'Rua A', 'zip': 60000},
        'tags': ['raro', 'genetico'],
      });
    });
  });

  group('Decodable ← árvore JSON', () {
    test('round-trip completo', () {
      final tree = const JSONEncoder().encode(user);
      final back = const JSONDecoder().decode(User.decoder, tree);
      expect(back.id, user.id);
      expect(back.fullName, user.fullName);
      expect(back.address.street, 'Rua A');
      expect(back.address.zip, 60000);
      expect(back.tags, ['raro', 'genetico']);
    });
  });

  group('round-trip via string JSON', () {
    test('encodeToString ↔ decodeFromString', () {
      final json = const JSONEncoder().encodeToString(user);
      expect(json, contains('"full_name":"Gabriel"'));
      final back = const JSONDecoder().decodeFromString(User.decoder, json);
      expect(back.fullName, 'Gabriel');
      expect(back.tags, ['raro', 'genetico']);
    });
  });

  group('erros', () {
    test('keyNotFound quando falta uma chave', () {
      expect(
        () => const JSONDecoder().decode(Address.decoder, {'street': 'x'}),
        throwsA(isA<KeyNotFoundError>()),
      );
    });

    test('typeMismatch quando o tipo não bate', () {
      expect(
        () => const JSONDecoder()
            .decode(Address.decoder, {'street': 'x', 'zip': 'NaN'}),
        throwsA(isA<TypeMismatchError>()),
      );
    });

    test('EncodingError.invalidValue para tipo não-encodável', () {
      expect(
        () => const JSONEncoder().encode(const BadThing()),
        throwsA(isA<InvalidValueError>()),
      );
    });

    test('o codingPath aponta para o campo com erro', () {
      try {
        const JSONDecoder()
            .decode(Address.decoder, {'street': 'x', 'zip': 'NaN'});
        fail('deveria ter lançado');
      } on TypeMismatchError catch (e) {
        expect(e.context.pathDescription, contains('zip'));
      }
    });
  });

  group('JSONSerialization (escrita/parse do zero)', () {
    test('stringify primitivos e estruturas', () {
      expect(
        JSONSerialization.stringify({
          'a': 1,
          'b': [true, null, 'x'],
        }),
        '{"a":1,"b":[true,null,"x"]}',
      );
    });

    test('stringify escapa caracteres especiais', () {
      expect(JSONSerialization.stringify('ele disse "oi"\n'),
          r'"ele disse \"oi\"\n"');
    });

    test('parse objetos, arrays, números e literais', () {
      expect(
        JSONSerialization.parse('{"a":1,"b":[true,null,"x"]}'),
        {
          'a': 1,
          'b': [true, null, 'x'],
        },
      );
      expect(JSONSerialization.parse('  3.14 '), 3.14);
      expect(JSONSerialization.parse('-12'), -12);
      expect(JSONSerialization.parse(r'"a\nbé"'), 'a\nbé');
    });

    test('round-trip parse(stringify(x)) == x', () {
      final value = JSONSerialization.parse(
        '{"n":-12.5e2,"s":"acentuação","arr":[1,2,3],"flag":false}',
      );
      expect(JSONSerialization.parse(JSONSerialization.stringify(value)), value);
    });

    test('parse rejeita JSON malformado', () {
      expect(() => JSONSerialization.parse('{"a":}'),
          throwsA(isA<FormatException>()));
      expect(() => JSONSerialization.parse('[1,2'),
          throwsA(isA<FormatException>()));
      expect(() => JSONSerialization.parse('truee'),
          throwsA(isA<FormatException>()));
    });
  });
}
