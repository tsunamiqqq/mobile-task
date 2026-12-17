import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rpg_unit_tests/models/battle_effect.dart';
import 'package:rpg_unit_tests/models/character.dart';
import 'package:rpg_unit_tests/repositories/game_database.dart';
import 'package:rpg_unit_tests/services/character_progression.dart';

class MockGameDatabase extends Mock implements GameDatabase {}

class FakeCharacter extends Fake implements Character {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeCharacter());
  });

  group('CharacterProgression with mocked GameDatabase', () {
    late MockGameDatabase mockDb;
    late CharacterProgression progression;

    const sampleXpTable = {
      1: 0,
      2: 100,
      3: 250,
      4: 450,
      5: 700,
    };

    const sampleSkills = [
      Skill(id: 'slash', name: 'Удар клинка', requiredLevel: 1, manaCost: 5),
      Skill(id: 'fire', name: 'Вогняна стріла', requiredLevel: 2, manaCost: 12),
      Skill(id: 'shield', name: 'Щит світла', requiredLevel: 4, manaCost: 20),
      Skill(id: 'meteor', name: 'Метеор', requiredLevel: 7, manaCost: 45),
    ];

    const noviceHero = Character(
      id: 'hero_1',
      name: 'Маг',
      level: 1,
      hp: 65,
      maxHp: 100,
      attack: 18,
      defense: 8,
      xp: 40,
    );

    setUp(() {
      mockDb = MockGameDatabase();
      progression = CharacterProgression(mockDb, maxLevel: 10);
    });

    test('calculateLevelUp stays at level 1 when xp is below threshold', () {
      final level = progression.calculateLevelUp(99, sampleXpTable);

      expect(level, equals(1));
    });

    test('calculateLevelUp reaches exact matching level threshold', () {
      final level2 = progression.calculateLevelUp(100, sampleXpTable);
      final level4 = progression.calculateLevelUp(500, sampleXpTable);

      expect(level2, equals(2));
      expect(level4, equals(4));
    });

    test('calculateLevelForXp queries GameDatabase.getXpTable once', () async {
      when(() => mockDb.getXpTable()).thenAnswer((_) async => sampleXpTable);

      final level = await progression.calculateLevelForXp(260);

      expect(level, equals(3));
      verify(() => mockDb.getXpTable()).called(1);
    });

    test('applyLevelUpBonus boosts stats and restores hp to new maxHp', () {
      final leveled = progression.applyLevelUpBonus(noviceHero);

      expect(leveled.level, equals(2));
      expect(leveled.maxHp, equals(120));
      expect(leveled.hp, equals(120));
      expect(leveled.attack, equals(23));
      expect(leveled.defense, equals(11));
    });

    test('getAvailableSkills returns only skills unlocked at current level',
        () async {
      when(() => mockDb.getAllSkills()).thenAnswer((_) async => sampleSkills);
      final level2Hero = noviceHero.copyWith(level: 2);

      final unlocked = await progression.getAvailableSkills(level2Hero);

      expect(unlocked.length, equals(2));
      expect(unlocked.map((s) => s.id), containsAll(['slash', 'fire']));
      verify(() => mockDb.getAllSkills()).called(1);
    });

    test('getAvailableSkills unlocks all skills when hero level is high enough',
        () async {
      when(() => mockDb.getAllSkills()).thenAnswer((_) async => sampleSkills);
      final masterHero = noviceHero.copyWith(level: 7);

      final unlocked = await progression.getAvailableSkills(masterHero);

      expect(unlocked.length, equals(4));
      verify(() => mockDb.getAllSkills()).called(1);
    });

    test('awardExperienceAndSave updates xp without level up and persists',
        () async {
      when(() => mockDb.getXpTable()).thenAnswer((_) async => sampleXpTable);
      when(() => mockDb.saveCharacter(any())).thenAnswer((_) async {});

      final result = await progression.awardExperienceAndSave(noviceHero, 30);

      expect(result.xp, equals(70));
      expect(result.level, equals(1));
      expect(result.hp, equals(noviceHero.hp));
      verify(() => mockDb.getXpTable()).called(1);
      verify(() => mockDb.saveCharacter(result)).called(1);
    });

    test('awardExperienceAndSave applies multiple level ups and saves hero',
        () async {
      when(() => mockDb.getXpTable()).thenAnswer((_) async => sampleXpTable);
      when(() => mockDb.saveCharacter(any())).thenAnswer((_) async {});

      final result = await progression.awardExperienceAndSave(noviceHero, 260);

      expect(result.xp, equals(300));
      expect(result.level, equals(3));
      expect(result.maxHp, equals(140));
      expect(result.hp, equals(140));
      expect(result.attack, equals(28));
      expect(result.defense, equals(14));
      verify(() => mockDb.getXpTable()).called(1);
      verify(() => mockDb.saveCharacter(result)).called(1);
    });
  });

  group('LocalGameDatabase default implementation', () {
    test('provides xp table, skills list, and stores saved characters',
        () async {
      final db = LocalGameDatabase();
      const hero = Character(
        id: 'local_1',
        name: 'Рейнджер',
        level: 1,
        hp: 100,
        maxHp: 100,
        attack: 20,
        defense: 10,
      );

      final xpTable = await db.getXpTable();
      final skills = await db.getAllSkills();
      await db.saveCharacter(hero);

      expect(xpTable[1], equals(0));
      expect(xpTable[10], equals(2700));
      expect(skills.length, equals(7));
      expect(db.getSavedCharacter('local_1'), equals(hero));
    });
  });
}