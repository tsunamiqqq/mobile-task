import '../models/battle_effect.dart';
import '../models/character.dart';

abstract class GameDatabase {
  Future<Map<int, int>> getXpTable();
  Future<List<Skill>> getAllSkills();
  Future<void> saveCharacter(Character character);
}

class LocalGameDatabase implements GameDatabase {
  final Map<String, Character> _storage = {};

  static const Map<int, int> defaultXpTable = {
    1: 0,
    2: 100,
    3: 250,
    4: 450,
    5: 700,
    6: 1000,
    7: 1350,
    8: 1750,
    9: 2200,
    10: 2700,
  };

  static const List<Skill> defaultSkills = [
    Skill(id: 'slash', name: 'Удар клинка', requiredLevel: 1, manaCost: 5),
    Skill(id: 'firebolt', name: 'Вогняна стріла', requiredLevel: 2, manaCost: 12),
    Skill(id: 'aegis', name: 'Щит світанку', requiredLevel: 3, manaCost: 15),
    Skill(id: 'venom', name: 'Отруйне жало', requiredLevel: 4, manaCost: 18),
    Skill(id: 'whirlwind', name: 'Вихор сталі', requiredLevel: 5, manaCost: 24),
    Skill(id: 'thunder', name: 'Грозовий розкол', requiredLevel: 7, manaCost: 35),
    Skill(id: 'titan', name: 'Клятва титана', requiredLevel: 9, manaCost: 50),
  ];

  @override
  Future<Map<int, int>> getXpTable() async {
    return Map<int, int>.from(defaultXpTable);
  }

  @override
  Future<List<Skill>> getAllSkills() async {
    return List<Skill>.from(defaultSkills);
  }

  @override
  Future<void> saveCharacter(Character character) async {
    _storage[character.id] = character;
  }

  Character? getSavedCharacter(String id) => _storage[id];
}