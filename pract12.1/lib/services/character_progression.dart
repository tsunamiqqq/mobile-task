import '../models/battle_effect.dart';
import '../models/character.dart';
import '../repositories/game_database.dart';

class CharacterProgression {
  final GameDatabase database;
  final int maxLevel;

  const CharacterProgression(
    this.database, {
    this.maxLevel = 10,
  });

  int calculateLevelUp(int currentXp, Map<int, int> xpTable) {
    if (xpTable.isEmpty || currentXp < 0) {
      return 1;
    }
    var reachedLevel = 1;
    final sortedLevels = xpTable.keys.toList()..sort();
    for (final level in sortedLevels) {
      final requiredXp = xpTable[level]!;
      if (currentXp >= requiredXp && level > reachedLevel) {
        reachedLevel = level;
      }
    }
    return reachedLevel > maxLevel ? maxLevel : reachedLevel;
  }

  Future<int> calculateLevelForXp(int currentXp) async {
    final xpTable = await database.getXpTable();
    return calculateLevelUp(currentXp, xpTable);
  }

  Character applyLevelUpBonus(Character character) {
    if (character.level >= maxLevel) {
      return character;
    }
    final nextLevel = character.level + 1;
    final nextMaxHp = character.maxHp + 20;
    return character.copyWith(
      level: nextLevel,
      maxHp: nextMaxHp,
      hp: nextMaxHp,
      attack: character.attack + 5,
      defense: character.defense + 3,
    );
  }

  Future<List<Skill>> getAvailableSkills(Character character) async {
    final skills = await database.getAllSkills();
    return skills
        .where((skill) => skill.requiredLevel <= character.level)
        .toList();
  }

  Future<Character> awardExperienceAndSave(
    Character character,
    int gainedXp,
  ) async {
    if (gainedXp < 0) {
      throw ArgumentError.value(
        gainedXp,
        'gainedXp',
        'XP gain cannot be negative',
      );
    }
    final updatedXp = character.xp + gainedXp;
    final xpTable = await database.getXpTable();
    final targetLevel = calculateLevelUp(updatedXp, xpTable);
    var updated = character.copyWith(xp: updatedXp);
    while (updated.level < targetLevel && updated.level < maxLevel) {
      updated = applyLevelUpBonus(updated);
    }
    await database.saveCharacter(updated);
    return updated;
  }
}