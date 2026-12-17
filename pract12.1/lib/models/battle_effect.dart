enum EffectType { poison, heal, buff }

class BattleEffect {
  final EffectType type;
  final int power;

  const BattleEffect({
    required this.type,
    required this.power,
  });

  factory BattleEffect.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String;
    final parsedType = EffectType.values.firstWhere(
      (value) => value.name == typeName,
      orElse: () => throw ArgumentError('Unknown effect type: $typeName'),
    );
    return BattleEffect(
      type: parsedType,
      power: (json['power'] as num).toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.name,
      'power': power,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BattleEffect &&
        other.type == type &&
        other.power == power;
  }

  @override
  int get hashCode => Object.hash(type, power);
}

class Skill {
  final String id;
  final String name;
  final int requiredLevel;
  final int manaCost;

  const Skill({
    required this.id,
    required this.name,
    required this.requiredLevel,
    required this.manaCost,
  });

  factory Skill.fromJson(Map<String, dynamic> json) {
    return Skill(
      id: json['id'] as String,
      name: json['name'] as String,
      requiredLevel: (json['requiredLevel'] as num).toInt(),
      manaCost: (json['manaCost'] as num).toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'requiredLevel': requiredLevel,
      'manaCost': manaCost,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Skill &&
        other.id == id &&
        other.name == name &&
        other.requiredLevel == requiredLevel &&
        other.manaCost == manaCost;
  }

  @override
  int get hashCode => Object.hash(id, name, requiredLevel, manaCost);
}