import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rpg_unit_tests/models/battle_effect.dart';
import 'package:rpg_unit_tests/models/character.dart';
import 'package:rpg_unit_tests/services/battle_system.dart';

void main() {
  const warrior = Character(
    id: 'hero_1',
    name: 'Лицар',
    level: 2,
    hp: 100,
    maxHp: 120,
    attack: 25,
    defense: 12,
    xp: 120,
  );

  const goblin = Character(
    id: 'enemy_1',
    name: 'Гоблін',
    level: 2,
    hp: 80,
    maxHp: 80,
    attack: 16,
    defense: 10,
    xp: 0,
  );

  group('BattleSystem.calculateDamage', () {
    test('produces deterministic damage sequence with fixed Random(42)', () {
      final systemA = BattleSystem(random: Random(42));
      final systemB = BattleSystem(random: Random(42));

      final sequenceA = List.generate(
        5,
        (_) => systemA.calculateDamage(warrior, goblin),
      );
      final sequenceB = List.generate(
        5,
        (_) => systemB.calculateDamage(warrior, goblin),
      );

      expect(sequenceA, equals(sequenceB));
      for (final dmg in sequenceA) {
        expect(dmg, inInclusiveRange(18, 22));
      }
    });

    test('reduces damage based on half of defender defense', () {
      final systemLowDef = BattleSystem(random: Random(42));
      final systemHighDef = BattleSystem(random: Random(42));
      final armoredGoblin = goblin.copyWith(defense: 30);

      final dmgLowDef = systemLowDef.calculateDamage(warrior, goblin);
      final dmgHighDef = systemHighDef.calculateDamage(warrior, armoredGoblin);

      expect(dmgLowDef - dmgHighDef, equals(10));
    });

    test('enforces minimum 1 damage when defense exceeds attack', () {
      final system = BattleSystem(random: Random(42));
      final tank = goblin.copyWith(defense: 200);

      final damage = system.calculateDamage(warrior, tank);

      expect(damage, equals(1));
    });

    test('works cleanly with default Random constructor', () {
      final system = BattleSystem();

      final damage = system.calculateDamage(warrior, goblin);

      expect(damage, inInclusiveRange(18, 22));
    });
  });

  group('BattleSystem.applyEffect', () {
    late BattleSystem battleSystem;

    setUp(() {
      battleSystem = BattleSystem(random: Random(42));
    });

    test('poison reduces character hp by power', () {
      const effect = BattleEffect(type: EffectType.poison, power: 18);

      final result = battleSystem.applyEffect(warrior, effect);

      expect(result.hp, equals(82));
      expect(result.maxHp, equals(warrior.maxHp));
    });

    test('poison clamps character hp at 0', () {
      const lethalPoison = BattleEffect(type: EffectType.poison, power: 250);

      final result = battleSystem.applyEffect(warrior, lethalPoison);

      expect(result.hp, equals(0));
      expect(result.isAlive, isFalse);
    });

    test('heal increases character hp by power', () {
      final wounded = warrior.copyWith(hp: 60);
      const heal = BattleEffect(type: EffectType.heal, power: 25);

      final result = battleSystem.applyEffect(wounded, heal);

      expect(result.hp, equals(85));
    });

    test('heal clamps hp at maxHp without overflow', () {
      const strongHeal = BattleEffect(type: EffectType.heal, power: 999);

      final result = battleSystem.applyEffect(warrior, strongHeal);

      expect(result.hp, equals(warrior.maxHp));
    });

    test('buff increases attack without altering hp or defense', () {
      const attackBuff = BattleEffect(type: EffectType.buff, power: 7);

      final result = battleSystem.applyEffect(warrior, attackBuff);

      expect(result.attack, equals(32));
      expect(result.hp, equals(warrior.hp));
      expect(result.defense, equals(warrior.defense));
    });
  });

  group('BattleSystem.determineWinner', () {
    late BattleSystem battleSystem;

    setUp(() {
      battleSystem = BattleSystem(random: Random(42));
    });

    test('returns first character when second character is defeated', () {
      final defeatedGoblin = goblin.copyWith(hp: 0);

      final winner = battleSystem.determineWinner(warrior, defeatedGoblin);

      expect(winner, equals(warrior));
    });

    test('returns second character when first character is defeated', () {
      final defeatedWarrior = warrior.copyWith(hp: 0);

      final winner = battleSystem.determineWinner(defeatedWarrior, goblin);

      expect(winner, equals(goblin));
    });

    test('returns null while both characters are alive', () {
      final winner = battleSystem.determineWinner(warrior, goblin);

      expect(winner, isNull);
    });
  });

  group('BattleSystem.calculateExpGain', () {
    late BattleSystem battleSystem;

    setUp(() {
      battleSystem = BattleSystem(random: Random(42));
    });

    test('calculates base XP for equal level combatant', () {
      final defeatedGoblin = goblin.copyWith(hp: 0, level: 2);

      final exp = battleSystem.calculateExpGain(warrior, defeatedGoblin);

      expect(exp, equals(100));
    });

    test('grants bonus XP when defeating higher level enemy', () {
      final boss = goblin.copyWith(hp: 0, level: 5);

      final exp = battleSystem.calculateExpGain(warrior, boss);

      expect(exp, equals(400));
    });

    test('grants reduced XP when defeating much weaker enemy', () {
      final veteran = warrior.copyWith(level: 8);
      final weakEnemy = goblin.copyWith(hp: 0, level: 1);

      final exp = battleSystem.calculateExpGain(veteran, weakEnemy);

      expect(exp, equals(13));
    });
  });
}