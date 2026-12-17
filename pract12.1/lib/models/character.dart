class Character {
  final String id;
  final String name;
  final int level;
  final int hp;
  final int maxHp;
  final int attack;
  final int defense;
  final int xp;

  const Character({
    required this.id,
    required this.name,
    required this.level,
    required this.hp,
    required this.maxHp,
    required this.attack,
    required this.defense,
    this.xp = 0,
  });

  bool get isAlive => hp > 0;

  factory Character.fromJson(Map<String, dynamic> json) {
    return Character(
      id: json['id'] as String,
      name: json['name'] as String,
      level: (json['level'] as num).toInt(),
      hp: (json['hp'] as num).toInt(),
      maxHp: (json['maxHp'] as num).toInt(),
      attack: (json['attack'] as num).toInt(),
      defense: (json['defense'] as num).toInt(),
      xp: (json['xp'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'level': level,
      'hp': hp,
      'maxHp': maxHp,
      'attack': attack,
      'defense': defense,
      'xp': xp,
    };
  }

  Character copyWith({
    String? id,
    String? name,
    int? level,
    int? hp,
    int? maxHp,
    int? attack,
    int? defense,
    int? xp,
  }) {
    return Character(
      id: id ?? this.id,
      name: name ?? this.name,
      level: level ?? this.level,
      hp: hp ?? this.hp,
      maxHp: maxHp ?? this.maxHp,
      attack: attack ?? this.attack,
      defense: defense ?? this.defense,
      xp: xp ?? this.xp,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Character &&
        other.id == id &&
        other.name == name &&
        other.level == level &&
        other.hp == hp &&
        other.maxHp == maxHp &&
        other.attack == attack &&
        other.defense == defense &&
        other.xp == xp;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        level,
        hp,
        maxHp,
        attack,
        defense,
        xp,
      );

  @override
  String toString() {
    return 'Character(id: $id, name: $name, level: $level, hp: $hp/$maxHp, attack: $attack, defense: $defense, xp: $xp)';
  }
}