import 'package:flutter_test/flutter_test.dart';
import 'package:rpg_unit_tests/models/battle_effect.dart';
import 'package:rpg_unit_tests/models/character.dart';

void main() {
  group('Character model', () {
    const sampleHero = Character(
      id: 'hero_1',
      name: 'Вартовий',
      level: 3,
      hp: 110,
      maxHp: 140,
      attack: 28,
      defense: 14,
      xp: 310,
    );

    test('fromJson parses all fields accurately', () {
      final json = {
        'id': 'hero_1',
        'name': 'Вартовий',
        'level': 3,
        'hp': 110,
        'maxHp': 140,
        'attack': 28,
        'defense': 14,
        'xp': 310,
      };

      final parsed = Character.fromJson(json);

      expect(parsed, equals(sampleHero));
      expect(parsed.id, 'hero_1');
      expect(parsed.name, 'Вартовий');
      expect(parsed.level, 3);
      expect(parsed.hp, 110);
      expect(parsed.maxHp, 140);
      expect(parsed.attack, 28);
      expect(parsed.defense, 14);
      expect(parsed.xp, 310);
    });

    test('fromJson defaults xp to 0 when field is omitted', () {
      final json = {
        'id': 'hero_2',
        'name': 'Слідопит',
        'level': 1,
        'hp': 100,
        'maxHp': 100,
        'attack': 18,
        'defense': 8,
      };

      final parsed = Character.fromJson(json);

      expect(parsed.xp, 0);
    });

    test('toJson serializes all character properties', () {
      final json = sampleHero.toJson();

      expect(json, {
        'id': 'hero_1',
        'name': 'Вартовий',
        'level': 3,
        'hp': 110,
        'maxHp': 140,
        'attack': 28,
        'defense': 14,
        'xp': 310,
      });
    });

    test('fromJson and toJson round-trip preserves equality', () {
      final restored = Character.fromJson(sampleHero.toJson());

      expect(restored, equals(sampleHero));
      expect(restored.hashCode, equals(sampleHero.hashCode));
    });

    test('copyWith updates only specified fields', () {
      final updated = sampleHero.copyWith(hp: 65, attack: 34, xp: 400);

      expect(updated.id, sampleHero.id);
      expect(updated.name, sampleHero.name);
      expect(updated.level, sampleHero.level);
      expect(updated.maxHp, sampleHero.maxHp);
      expect(updated.defense, sampleHero.defense);
      expect(updated.hp, 65);
      expect(updated.attack, 34);
      expect(updated.xp, 400);
    });

    test('copyWith without arguments returns an equal instance', () {
      final cloned = sampleHero.copyWith();

      expect(cloned, equals(sampleHero));
      expect(cloned.toString(), contains('Вартовий'));
    });

    test('equality and hashCode match for identical instances', () {
      const duplicate = Character(
        id: 'hero_1',
        name: 'Вартовий',
        level: 3,
        hp: 110,
        maxHp: 140,
        attack: 28,
        defense: 14,
        xp: 310,
      );

      expect(sampleHero == duplicate, isTrue);
      expect(sampleHero.hashCode, equals(duplicate.hashCode));
    });

    test('equality returns false when any field differs', () {
      final different = sampleHero.copyWith(defense: 15);

      expect(sampleHero == different, isFalse);
    });

    test('isAlive returns true when hp > 0 and false when hp == 0', () {
      final aliveHero = sampleHero.copyWith(hp: 1);
      final fallenHero = sampleHero.copyWith(hp: 0);

      expect(aliveHero.isAlive, isTrue);
      expect(fallenHero.isAlive, isFalse);
    });
  });

  group('BattleEffect and Skill models', () {
    test('BattleEffect supports fromJson, toJson, and value equality', () {
      const poison = BattleEffect(type: EffectType.poison, power: 15);
      const heal = BattleEffect(type: EffectType.heal, power: 25);
      const buff = BattleEffect(type: EffectType.buff, power: 8);

      expect(BattleEffect.fromJson(poison.toJson()), equals(poison));
      expect(BattleEffect.fromJson(heal.toJson()), equals(heal));
      expect(BattleEffect.fromJson(buff.toJson()), equals(buff));
      expect(
        BattleEffect.fromJson(poison.toJson()).hashCode,
        equals(poison.hashCode),
      );
    });

    test('BattleEffect.fromJson throws ArgumentError for unknown type', () {
      final invalidJson = {'type': 'freeze', 'power': 10};

      expect(
        () => BattleEffect.fromJson(invalidJson),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('Skill supports fromJson, toJson, equality, and hashCode', () {
      const skill = Skill(
        id: 'firebolt',
        name: 'Вогняна стріла',
        requiredLevel: 2,
        manaCost: 12,
      );

      final restored = Skill.fromJson(skill.toJson());

      expect(restored, equals(skill));
      expect(restored.hashCode, equals(skill.hashCode));
    });
  });
}