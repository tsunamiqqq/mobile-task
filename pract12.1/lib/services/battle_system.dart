import 'dart:math';

import '../models/battle_effect.dart';
import '../models/character.dart';

class BattleSystem {
  final Random _random;

  BattleSystem({Random? random}) : _random = random ?? Random();

  int calculateDamage(Character attacker, Character defender) {
    if (!attacker.isAlive || !defender.isAlive) {
      return 0;
    }
    final baseDamage = attacker.attack - (defender.defense ~/ 2);
    final variance = _random.nextInt(5) - 2;
    final totalDamage = baseDamage + variance;
    return totalDamage < 1 ? 1 : totalDamage;
  }

  Character applyEffect(Character character, BattleEffect effect) {
    if (effect.power < 0) {
      throw ArgumentError.value(
        effect.power,
        'power',
        'Effect power cannot be negative',
      );
    }

    switch (effect.type) {
      case EffectType.poison:
        final nextHp = (character.hp - effect.power).clamp(0, character.maxHp);
        return character.copyWith(hp: nextHp);
      case EffectType.heal:
        if (!character.isAlive) {
          return character;
        }
        final nextHp = (character.hp + effect.power).clamp(0, character.maxHp);
        return character.copyWith(hp: nextHp);
      case EffectType.buff:
        if (!character.isAlive) {
          return character;
        }
        return character.copyWith(attack: character.attack + effect.power);
    }
  }

  Character? determineWinner(Character character1, Character character2) {
    if (character1.isAlive && !character2.isAlive) {
      return character1;
    }
    if (!character1.isAlive && character2.isAlive) {
      return character2;
    }
    return null;
  }

  int calculateExpGain(Character winner, Character loser) {
    if (!winner.isAlive || loser.isAlive) {
      return 0;
    }
    final baseExp = loser.level * 50;
    final levelDiff = loser.level - winner.level;
    final multiplier = (1.0 + levelDiff * 0.2).clamp(0.25, 2.5);
    return (baseExp * multiplier).round();
  }
}