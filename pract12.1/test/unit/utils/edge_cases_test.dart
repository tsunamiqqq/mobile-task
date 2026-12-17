import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rpg_unit_tests/models/battle_effect.dart';
import 'package:rpg_unit_tests/models/character.dart';
import 'package:rpg_unit_tests/repositories/game_database.dart';
import 'package:rpg_unit_tests/services/battle_system.dart';
import 'package:rpg_unit_tests/services/character_progression.dart';

class MockGameDatabase extends Mock implements GameDatabase {}

class FakeCharacter extends Fake implements Character {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeCharacter());
  });
  const aliveHero = Character(
    id: 'hero_alive',
    name: 'Паладин',
    level: 5,
    hp: 150,
    maxHp: 150,
    attack: 30,
    defense: 15,
    xp: 750,
  );

  const deadHero = Character(
    id: 'hero_dead',
    name: 'Повалений Воїн',
    level: 5,
    hp: 0,
    maxHp: 150,
    attack: 30,
    defense: 15,
    xp: 750,
  );

  group('Combat edge cases', () {
    late BattleSystem battleSystem;

    setUp(() {
      battleSystem = BattleSystem(random: Random(42));
    });

    test('calculateDamage returns 0 when attacker has HP = 0', () {
      final damage = battleSystem.calculateDamage(deadHero, aliveHero);

      expect(damage, equals(0));
    });

    test('calculateDamage returns 0 when defender already has HP = 0', () {
      final damage = battleSystem.calculateDamage(aliveHero, deadHero);

      expect(damage, equals(0));
    });

    test('applyEffect heal does not revive a dead character with HP = 0', () {
      const heal = BattleEffect(type: EffectType.heal, power: 100);

      final result = battleSystem.applyEffect(deadHero, heal);

      expect(result.hp, equals(0));
      expect(result.isAlive, isFalse);
      expect(result, equals(deadHero));
    });

    test('applyEffect buff does not modify a dead character with HP = 0', () {
      const buff = BattleEffect(type: EffectType.buff, power: 20);

      final result = battleSystem.applyEffect(deadHero, buff);

      expect(result.attack, equals(deadHero.attack));
      expect(result, equals(deadHero));
    });

    test('applyEffect throws ArgumentError on negative power', () {
      const invalidEffect = BattleEffect(type: EffectType.poison, power: -10);

      expect(
        () => battleSystem.applyEffect(aliveHero, invalidEffect),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('determineWinner returns null when both characters have HP = 0', () {
      final secondDead = deadHero.copyWith(id: 'enemy_dead');

      final winner = battleSystem.determineWinner(deadHero, secondDead);

      expect(winner, isNull);
    });

    test('calculateExpGain returns 0 if winner is dead or loser is still alive',
        () {
      final expWhenWinnerDead = battleSystem.calculateExpGain(
        deadHero,
        deadHero.copyWith(id: 'other_dead'),
      );
      final expWhenLoserAlive = battleSystem.calculateExpGain(
        aliveHero,
        aliveHero.copyWith(id: 'other_alive'),
      );

      expect(expWhenWinnerDead, equals(0));
      expect(expWhenLoserAlive, equals(0));
    });
  });

  group('Progression edge cases', () {
    late MockGameDatabase mockDb;
    late CharacterProgression progression;

    setUp(() {
      mockDb = MockGameDatabase();
      progression = CharacterProgression(mockDb, maxLevel: 10);
    });

    test('calculateLevelUp returns 1 when xpTable is empty', () {
      final level = progression.calculateLevelUp(5000, {});

      expect(level, equals(1));
    });

    test('calculateLevelUp returns 1 when currentXp is negative', () {
      final level = progression.calculateLevelUp(-250, {1: 0, 2: 100, 3: 250});

      expect(level, equals(1));
    });

    test('calculateLevelUp clamps result to maxLevel', () {
      final hugeTable = {
        1: 0,
        5: 500,
        10: 2000,
        15: 4000,
        20: 8000,
      };

      final level = progression.calculateLevelUp(99999, hugeTable);

      expect(level, equals(10));
    });

    test('applyLevelUpBonus leaves character unchanged at maxLevel', () {
      final maxedHero = aliveHero.copyWith(level: 10);

      final result = progression.applyLevelUpBonus(maxedHero);

      expect(result, equals(maxedHero));
      expect(result.level, equals(10));
      expect(result.maxHp, equals(maxedHero.maxHp));
      expect(result.attack, equals(maxedHero.attack));
    });

    test('getAvailableSkills returns empty list when all skills are locked',
        () async {
      when(() => mockDb.getAllSkills()).thenAnswer(
        (_) async => const [
          Skill(id: 'ult_1', name: 'Буря', requiredLevel: 5, manaCost: 30),
          Skill(id: 'ult_2', name: 'Комета', requiredLevel: 8, manaCost: 50),
        ],
      );
      final level1Hero = aliveHero.copyWith(level: 1);

      final available = await progression.getAvailableSkills(level1Hero);

      expect(available, isEmpty);
      verify(() => mockDb.getAllSkills()).called(1);
    });

    test('awardExperienceAndSave throws ArgumentError on negative gainedXp',
        () async {
      await expectLater(
        () => progression.awardExperienceAndSave(aliveHero, -50),
        throwsA(isA<ArgumentError>()),
      );
      verifyNever(() => mockDb.saveCharacter(any()));
    });
  });
}