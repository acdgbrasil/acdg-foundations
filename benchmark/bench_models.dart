// Modelos compartilhados pelos benchmarks: um tipo `Codable` (caminho
// acdg_foundations) que também tem `toJson`/`fromJson` manuais (caminho
// canônico com dart:convert).

import 'package:acdg_foundations/acdg_foundations.dart';

enum MemberKey implements CodingKey {
  id('id'),
  name('name'),
  active('active'),
  tags('tags');

  const MemberKey(this.stringValue);
  @override
  final String stringValue;
  @override
  int? get intValue => null;
}

class Member implements Codable {
  const Member(this.id, this.name, this.active, this.tags);
  final int id;
  final String name;
  final bool active;
  final List<String> tags;

  Map<String, Object?> toJson() =>
      {'id': id, 'name': name, 'active': active, 'tags': tags};

  static Member fromJson(Map<String, Object?> j) => Member(
        j['id'] as int,
        j['name'] as String,
        j['active'] as bool,
        (j['tags'] as List).cast<String>(),
      );

  @override
  void encode(Encoder encoder) {
    final c = encoder.container<MemberKey>();
    c.encode(id, forKey: MemberKey.id);
    c.encode(name, forKey: MemberKey.name);
    c.encode(active, forKey: MemberKey.active);
    final t = c.nestedUnkeyedContainer(forKey: MemberKey.tags);
    for (final tag in tags) {
      t.encode(tag);
    }
  }

  static const Decodable<Member> decoder = _MemberDecoder();
}

class _MemberDecoder implements Decodable<Member> {
  const _MemberDecoder();
  @override
  Member decode(Decoder decoder) {
    final c = decoder.container<MemberKey>();
    final t = c.nestedUnkeyedContainer(forKey: MemberKey.tags);
    final tags = <String>[];
    while (!t.isAtEnd) {
      tags.add(t.decodeString());
    }
    return Member(
      c.decodeInt(forKey: MemberKey.id),
      c.decodeString(forKey: MemberKey.name),
      c.decodeBool(forKey: MemberKey.active),
      tags,
    );
  }
}

enum TeamKey implements CodingKey {
  name('name'),
  members('members');

  const TeamKey(this.stringValue);
  @override
  final String stringValue;
  @override
  int? get intValue => null;
}

class Team implements Codable {
  const Team(this.name, this.members);
  final String name;
  final List<Member> members;

  Map<String, Object?> toJson() =>
      {'name': name, 'members': members.map((m) => m.toJson()).toList()};

  static Team fromJson(Map<String, Object?> j) => Team(
        j['name'] as String,
        (j['members'] as List)
            .map((e) => Member.fromJson(e as Map<String, Object?>))
            .toList(),
      );

  @override
  void encode(Encoder encoder) {
    final c = encoder.container<TeamKey>();
    c.encode(name, forKey: TeamKey.name);
    final ms = c.nestedUnkeyedContainer(forKey: TeamKey.members);
    for (final m in members) {
      ms.encode(m);
    }
  }

  static const Decodable<Team> decoder = _TeamDecoder();
}

class _TeamDecoder implements Decodable<Team> {
  const _TeamDecoder();
  @override
  Team decode(Decoder decoder) {
    final c = decoder.container<TeamKey>();
    final name = c.decodeString(forKey: TeamKey.name);
    final ms = c.nestedUnkeyedContainer(forKey: TeamKey.members);
    final members = <Member>[];
    while (!ms.isAtEnd) {
      members.add(ms.decode(Member.decoder));
    }
    return Team(name, members);
  }
}

/// Constrói um time determinístico com [members] membros (o [salt] varia o
/// conteúdo entre documentos).
Team makeTeam(int members, {int salt = 0}) => Team(
      'Time $salt',
      List.generate(
        members,
        (i) => Member(
          i + salt,
          'Membro ${i + salt}',
          i.isEven,
          ['t$i', 'raro', 'g${i % 7}'],
        ),
      ),
    );
