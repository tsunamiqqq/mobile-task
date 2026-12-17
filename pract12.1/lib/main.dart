import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'models/battle_effect.dart';
import 'models/character.dart';
import 'repositories/game_database.dart';
import 'services/battle_system.dart';
import 'services/character_progression.dart';

void main() {
  runApp(const RpgArenaApp());
}

class RpgThemeColors {
  static const Color background = Color(0xFF070B14);
  static const Color backgroundMid = Color(0xFF10182B);
  static const Color surface = Color(0xFF151F35);
  static const Color surfaceLight = Color(0xFF1D2944);
  static const Color consoleBg = Color(0xFF060911);
  static const Color amberGold = Color(0xFFF59E0B);
  static const Color warmGold = Color(0xFFFBBF24);
  static const Color emeraldHp = Color(0xFF10B981);
  static const Color manaBlue = Color(0xFF38BDF8);
  static const Color xpPurple = Color(0xFFA855F7);
  static const Color xpCyan = Color(0xFF06B6D4);
  static const Color crimsonDamage = Color(0xFFEF4444);
  static const Color poisonGreen = Color(0xFF84CC16);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textMuted = Color(0xFF94A3B8);
}

enum HeroArchetype { paladin, assassin, archmage }

class HeroPreset {
  final HeroArchetype archetype;
  final String name;
  final String title;
  final IconData icon;
  final Color accent;
  final int maxHp;
  final int attack;
  final int defense;
  final int bonusMana;

  const HeroPreset({
    required this.archetype,
    required this.name,
    required this.title,
    required this.icon,
    required this.accent,
    required this.maxHp,
    required this.attack,
    required this.defense,
    this.bonusMana = 0,
  });
}

const List<HeroPreset> heroPresets = [
  HeroPreset(
    archetype: HeroArchetype.paladin,
    name: 'Вартовий Світанку',
    title: 'Паладин',
    icon: Icons.shield_rounded,
    accent: RpgThemeColors.amberGold,
    maxHp: 120,
    attack: 22,
    defense: 10,
  ),
  HeroPreset(
    archetype: HeroArchetype.assassin,
    name: 'Тіньовий Клинок',
    title: 'Асасін',
    icon: Icons.flash_on_rounded,
    accent: Color(0xFFF43F5E),
    maxHp: 105,
    attack: 28,
    defense: 7,
  ),
  HeroPreset(
    archetype: HeroArchetype.archmage,
    name: 'Архімаг Руїн',
    title: 'Маг',
    icon: Icons.auto_fix_high_rounded,
    accent: Color(0xFF38BDF8),
    maxHp: 110,
    attack: 24,
    defense: 8,
    bonusMana: 25,
  ),
];

class EnemyStyle {
  final String name;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final bool isBoss;

  const EnemyStyle({
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.accent,
    this.isBoss = false,
  });
}

const List<EnemyStyle> enemyStyles = [
  EnemyStyle(
    name: 'Тіньовий Гоблін',
    subtitle: 'Нічний розбійник',
    icon: Icons.pest_control_rounded,
    accent: Color(0xFF84CC16),
  ),
  EnemyStyle(
    name: 'Попільний Лицар',
    subtitle: 'Проклята гвардія',
    icon: Icons.security_rounded,
    accent: Color(0xFFF97316),
  ),
  EnemyStyle(
    name: 'Кривавий Некромант',
    subtitle: 'Володар тіней',
    icon: Icons.psychology_rounded,
    accent: Color(0xFFC084FC),
  ),
  EnemyStyle(
    name: 'Дракон Безодні',
    subtitle: 'Бос арени',
    icon: Icons.whatshot_rounded,
    accent: Color(0xFFEF4444),
    isBoss: true,
  ),
];

enum BattleLogTone { info, damage, heal, buff, victory, skill }

class BattleLogEntry {
  final String timestamp;
  final String message;
  final BattleLogTone tone;

  const BattleLogEntry({
    required this.timestamp,
    required this.message,
    required this.tone,
  });
}

class FloatingCallout {
  final int id;
  final String text;
  final Color color;

  const FloatingCallout({
    required this.id,
    required this.text,
    required this.color,
  });
}

class RpgArenaApp extends StatelessWidget {
  const RpgArenaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: RpgThemeColors.amberGold,
      brightness: Brightness.dark,
      surface: RpgThemeColors.surface,
      primary: RpgThemeColors.amberGold,
      secondary: RpgThemeColors.xpCyan,
      error: RpgThemeColors.crimsonDamage,
    );

    return MaterialApp(
      title: 'Арена Темного Фентезі — RPG Unit Тести',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: RpgThemeColors.background,
        cardColor: RpgThemeColors.surface,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0C1222),
          foregroundColor: RpgThemeColors.amberGold,
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: const BattleArenaScreen(),
    );
  }
}

class BattleArenaScreen extends StatefulWidget {
  const BattleArenaScreen({super.key});

  @override
  State<BattleArenaScreen> createState() => _BattleArenaScreenState();
}

class _BattleArenaScreenState extends State<BattleArenaScreen> {
  final LocalGameDatabase _database = LocalGameDatabase();
  late final BattleSystem _battleSystem;
  late final CharacterProgression _progression;

  HeroPreset _selectedPreset = heroPresets.first;
  late Character _hero;
  late Character _enemy;
  late EnemyStyle _enemyStyle;

  List<Skill> _allSkills = const [];
  List<Skill> _availableSkills = const [];
  Map<int, int> _xpTable = const {};
  final List<BattleLogEntry> _battleLog = [];

  int _turnCounter = 1;
  int _waveCounter = 1;
  int _victories = 0;
  int _heroMana = 50;
  bool _heroShieldActive = false;
  int _totalBonusAttack = 0;

  int _calloutSeq = 0;
  FloatingCallout? _heroCallout;
  FloatingCallout? _enemyCallout;
  Timer? _heroCalloutTimer;
  Timer? _enemyCalloutTimer;

  int get _maxMana => 50 + ((_hero.level - 1) * 10) + _selectedPreset.bonusMana;

  int get _healPower => (_hero.maxHp * 0.35).round().clamp(36, 150);

  int get _poisonPower => 18 + ((_hero.level - 1) * 3);

  @override
  void initState() {
    super.initState();
    _battleSystem = BattleSystem(random: Random(42));
    _progression = CharacterProgression(_database, maxLevel: 10);
    _hero = _createInitialHero(_selectedPreset);
    _heroMana = _maxMana;
    _enemyStyle = _styleForWave(_waveCounter);
    _enemy = _createEnemyForWave(_waveCounter);
    _addLog(
      'Арена відкрита. Супротивник "${_enemy.name}" (Рівень ${_enemy.level}) вийшов на поле бою.',
      BattleLogTone.info,
    );
    _loadProgressionData();
  }

  @override
  void dispose() {
    _heroCalloutTimer?.cancel();
    _enemyCalloutTimer?.cancel();
    super.dispose();
  }

  Character _createInitialHero(HeroPreset preset) {
    return Character(
      id: 'hero_${preset.archetype.name}',
      name: preset.name,
      level: 1,
      hp: preset.maxHp,
      maxHp: preset.maxHp,
      attack: preset.attack,
      defense: preset.defense,
      xp: 0,
    );
  }

  EnemyStyle _styleForWave(int wave) {
    return enemyStyles[(wave - 1) % enemyStyles.length];
  }

  Character _createEnemyForWave(int wave) {
    final style = _styleForWave(wave);
    final enemyLevel = wave.clamp(1, 10);
    final bossBonusHp = style.isBoss ? 40 : 0;
    final bossBonusAtk = style.isBoss ? 5 : 0;
    final maxHp = 75 + (enemyLevel * 25) + bossBonusHp;
    return Character(
      id: 'enemy_$wave',
      name: style.name,
      level: enemyLevel,
      hp: maxHp,
      maxHp: maxHp,
      attack: 14 + (enemyLevel * 4) + bossBonusAtk,
      defense: 6 + (enemyLevel * 2),
      xp: 0,
    );
  }

  Future<void> _loadProgressionData() async {
    final allSkills = await _database.getAllSkills();
    final available = await _progression.getAvailableSkills(_hero);
    final table = await _database.getXpTable();
    if (!mounted) return;
    setState(() {
      _allSkills = allSkills;
      _availableSkills = available;
      _xpTable = table;
    });
  }

  void _triggerHeroCallout(String text, Color color) {
    _heroCalloutTimer?.cancel();
    setState(() {
      _calloutSeq += 1;
      _heroCallout = FloatingCallout(
        id: _calloutSeq,
        text: text,
        color: color,
      );
    });
    _heroCalloutTimer = Timer(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      setState(() => _heroCallout = null);
    });
  }

  void _triggerEnemyCallout(String text, Color color) {
    _enemyCalloutTimer?.cancel();
    setState(() {
      _calloutSeq += 1;
      _enemyCallout = FloatingCallout(
        id: _calloutSeq,
        text: text,
        color: color,
      );
    });
    _enemyCalloutTimer = Timer(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      setState(() => _enemyCallout = null);
    });
  }

  void _addLog(String message, BattleLogTone tone) {
    final label = 'T${_turnCounter.toString().padLeft(2, '0')}';
    _battleLog.insert(
      0,
      BattleLogEntry(timestamp: label, message: message, tone: tone),
    );
    if (_battleLog.length > 50) {
      _battleLog.removeLast();
    }
  }

  Future<void> _performAttack() async {
    if (!_hero.isAlive || !_enemy.isAlive) return;

    final heroDamage = _battleSystem.calculateDamage(_hero, _enemy);
    final updatedEnemy = _enemy.copyWith(
      hp: (_enemy.hp - heroDamage).clamp(0, _enemy.maxHp),
    );

    setState(() {
      _enemy = updatedEnemy;
      _heroMana = (_heroMana + 14).clamp(0, _maxMana);
      _addLog(
        '${_hero.name} завдає $heroDamage шкоди по ${_enemy.name} (+14 MP | HP ворога: ${_enemy.hp}/${_enemy.maxHp}).',
        BattleLogTone.damage,
      );
    });
    _triggerEnemyCallout('-$heroDamage HP', RpgThemeColors.crimsonDamage);

    final winner = _battleSystem.determineWinner(_hero, _enemy);
    if (winner == _hero) {
      await _handleHeroVictory();
      return;
    }

    _performEnemyCounterAttack();
  }

  void _performEnemyCounterAttack() {
    if (!_enemy.isAlive || !_hero.isAlive) return;

    if (_heroShieldActive) {
      setState(() {
        _heroShieldActive = false;
        _turnCounter += 1;
        _addLog(
          'Щит поглинає контратаку ${_enemy.name}! Герой не отримав шкоди.',
          BattleLogTone.buff,
        );
      });
      _triggerHeroCallout('БЛОК!', RpgThemeColors.manaBlue);
      return;
    }

    final enemyDamage = _battleSystem.calculateDamage(_enemy, _hero);
    final updatedHero = _hero.copyWith(
      hp: (_hero.hp - enemyDamage).clamp(0, _hero.maxHp),
    );

    setState(() {
      _hero = updatedHero;
      _turnCounter += 1;
      _addLog(
        '${_enemy.name} контратакує на $enemyDamage шкоди (HP героя: ${_hero.hp}/${_hero.maxHp}).',
        BattleLogTone.damage,
      );
      if (!_hero.isAlive) {
        _addLog(
          '${_hero.name} зазнав поразки. Натисніть "Новий бій", щоб почати заново.',
          BattleLogTone.damage,
        );
      }
    });
    _triggerHeroCallout('-$enemyDamage HP', RpgThemeColors.crimsonDamage);
  }

  Future<void> _applyPoisonToEnemy() async {
    if (!_hero.isAlive || !_enemy.isAlive) return;
    final poison = BattleEffect(type: EffectType.poison, power: _poisonPower);
    final poisonedEnemy = _battleSystem.applyEffect(_enemy, poison);

    setState(() {
      _enemy = poisonedEnemy;
      _heroMana = (_heroMana + 8).clamp(0, _maxMana);
      _addLog(
        'Отрута завдає ${poison.power} шкоди ${_enemy.name} (HP: ${_enemy.hp}/${_enemy.maxHp}).',
        BattleLogTone.damage,
      );
    });
    _triggerEnemyCallout('-${poison.power} ОТРУТА', RpgThemeColors.poisonGreen);

    if (_battleSystem.determineWinner(_hero, _enemy) == _hero) {
      await _handleHeroVictory();
      return;
    }

    _performEnemyCounterAttack();
  }

  void _healHero() {
    if (!_hero.isAlive || _hero.hp >= _hero.maxHp) return;
    final beforeHp = _hero.hp;
    final heal = BattleEffect(type: EffectType.heal, power: _healPower);
    final healedHero = _battleSystem.applyEffect(_hero, heal);
    final restored = healedHero.hp - beforeHp;

    setState(() {
      _hero = healedHero;
      _turnCounter += 1;
      _addLog(
        '${_hero.name} використовує еліксир і відновлює +$restored HP (${_hero.hp}/${_hero.maxHp} HP).',
        BattleLogTone.heal,
      );
    });
    _triggerHeroCallout('+$restored HP', RpgThemeColors.emeraldHp);
  }

  void _fullRestAtCamp() {
    if (!_hero.isAlive || _enemy.isAlive) return;
    final missingHp = _hero.maxHp - _hero.hp;
    final healedHero = missingHp > 0
        ? _battleSystem.applyEffect(
            _hero,
            BattleEffect(type: EffectType.heal, power: missingHp),
          )
        : _hero;

    setState(() {
      _hero = healedHero;
      _heroMana = _maxMana;
      _addLog(
        'Перепочинок між хвилями: здоров\'я (${_hero.hp}/${_hero.maxHp} HP) та мана ($_heroMana/$_maxMana MP) повністю відновлені.',
        BattleLogTone.heal,
      );
    });
    _triggerHeroCallout('100% HP/MP', RpgThemeColors.emeraldHp);
  }

  void _buffHeroAttack() {
    if (!_hero.isAlive || !_enemy.isAlive) return;
    const buff = BattleEffect(type: EffectType.buff, power: 6);
    final buffedHero = _battleSystem.applyEffect(_hero, buff);

    setState(() {
      _hero = buffedHero;
      _totalBonusAttack += buff.power;
      _addLog(
        '${_hero.name} посилює клинок: атака +${buff.power} (тепер ${_hero.attack}).',
        BattleLogTone.buff,
      );
    });
    _triggerHeroCallout('+${buff.power} ATK', RpgThemeColors.xpCyan);

    _performEnemyCounterAttack();
  }

  Future<void> _castSkill(Skill skill) async {
    if (!_hero.isAlive || !_enemy.isAlive) return;
    if (_hero.level < skill.requiredLevel) return;
    if (_heroMana < skill.manaCost) {
      _triggerHeroCallout('Мало MP', RpgThemeColors.manaBlue);
      return;
    }

    setState(() {
      _heroMana = (_heroMana - skill.manaCost).clamp(0, _maxMana);
    });

    var skipCounterAttack = false;

    switch (skill.id) {
      case 'slash':
        final dmg = _battleSystem.calculateDamage(_hero, _enemy) + 6;
        final updatedEnemy =
            _enemy.copyWith(hp: (_enemy.hp - dmg).clamp(0, _enemy.maxHp));
        setState(() {
          _enemy = updatedEnemy;
          _addLog(
            'Навичка "${skill.name}" (-${skill.manaCost} MP): $dmg шкоди по ${_enemy.name}.',
            BattleLogTone.skill,
          );
        });
        _triggerEnemyCallout('-$dmg HP', RpgThemeColors.amberGold);
      case 'firebolt':
        final base = _battleSystem.calculateDamage(_hero, _enemy);
        final dmg = (base * 1.45).round();
        final updatedEnemy =
            _enemy.copyWith(hp: (_enemy.hp - dmg).clamp(0, _enemy.maxHp));
        setState(() {
          _enemy = updatedEnemy;
          _addLog(
            'Навичка "${skill.name}" (-${skill.manaCost} MP): вогняний удар на $dmg шкоди.',
            BattleLogTone.skill,
          );
        });
        _triggerEnemyCallout('-$dmg ВОГОНЬ', const Color(0xFFF97316));
      case 'aegis':
        final shieldHeal = (_hero.maxHp * 0.25).round().clamp(24, 90);
        final beforeHp = _hero.hp;
        final healed = _battleSystem.applyEffect(
          _hero,
          BattleEffect(type: EffectType.heal, power: shieldHeal),
        );
        final restored = healed.hp - beforeHp;
        skipCounterAttack = true;
        setState(() {
          _hero = healed;
          _heroShieldActive = true;
          _turnCounter += 1;
          _addLog(
            'Навичка "${skill.name}" (-${skill.manaCost} MP): +$restored HP та активний щит на наступний удар.',
            BattleLogTone.buff,
          );
        });
        _triggerHeroCallout('ЩИТ +$restored HP', RpgThemeColors.manaBlue);
      case 'venom':
        final power = 24 + (_hero.level * 5);
        final poisoned = _battleSystem.applyEffect(
          _enemy,
          BattleEffect(type: EffectType.poison, power: power),
        );
        setState(() {
          _enemy = poisoned;
          _addLog(
            'Навичка "${skill.name}" (-${skill.manaCost} MP): сильна отрута на $power шкоди.',
            BattleLogTone.skill,
          );
        });
        _triggerEnemyCallout('-$power ОТРУТА', RpgThemeColors.poisonGreen);
      case 'whirlwind':
        final hit1 = _battleSystem.calculateDamage(_hero, _enemy);
        final hit2 = _battleSystem.calculateDamage(_hero, _enemy);
        final total = hit1 + hit2;
        final updatedEnemy =
            _enemy.copyWith(hp: (_enemy.hp - total).clamp(0, _enemy.maxHp));
        setState(() {
          _enemy = updatedEnemy;
          _addLog(
            'Навичка "${skill.name}" (-${skill.manaCost} MP): подвійний удар $hit1 + $hit2 = $total шкоди!',
            BattleLogTone.skill,
          );
        });
        _triggerEnemyCallout('-$total x2!', RpgThemeColors.xpPurple);
      case 'thunder':
        final base = _battleSystem.calculateDamage(_hero, _enemy);
        final dmg = (base * 2.0).round();
        final updatedEnemy =
            _enemy.copyWith(hp: (_enemy.hp - dmg).clamp(0, _enemy.maxHp));
        skipCounterAttack = true;
        setState(() {
          _enemy = updatedEnemy;
          _turnCounter += 1;
          _addLog(
            'Навичка "${skill.name}" (-${skill.manaCost} MP): критичний розряд на $dmg шкоди! Ворога оглушено.',
            BattleLogTone.skill,
          );
        });
        _triggerEnemyCallout('КРИТ -$dmg!', RpgThemeColors.manaBlue);
      case 'titan':
        final fullHeal = _battleSystem.applyEffect(
          _hero,
          BattleEffect(type: EffectType.heal, power: _hero.maxHp),
        );
        final empowered = _battleSystem.applyEffect(
          fullHeal,
          const BattleEffect(type: EffectType.buff, power: 10),
        );
        skipCounterAttack = true;
        setState(() {
          _hero = empowered;
          _heroShieldActive = true;
          _totalBonusAttack += 10;
          _turnCounter += 1;
          _addLog(
            'Навичка "${skill.name}" (-${skill.manaCost} MP): повне зцілення, +10 до атаки та щит!',
            BattleLogTone.victory,
          );
        });
        _triggerHeroCallout('ТИТАН 100%!', RpgThemeColors.warmGold);
      default:
        final dmg = _battleSystem.calculateDamage(_hero, _enemy);
        setState(() {
          _enemy =
              _enemy.copyWith(hp: (_enemy.hp - dmg).clamp(0, _enemy.maxHp));
        });
    }

    if (_battleSystem.determineWinner(_hero, _enemy) == _hero) {
      await _handleHeroVictory();
      return;
    }

    if (!skipCounterAttack) {
      _performEnemyCounterAttack();
    }
  }

  Future<void> _handleHeroVictory() async {
    final gainedXp = _battleSystem.calculateExpGain(_hero, _enemy);
    final previousLevel = _hero.level;
    final progressedHero = await _progression.awardExperienceAndSave(
      _hero,
      gainedXp,
    );
    final availableSkills = await _progression.getAvailableSkills(
      progressedHero,
    );

    if (!mounted) return;
    final leveledUp = progressedHero.level > previousLevel;
    setState(() {
      _hero = progressedHero;
      _availableSkills = availableSkills;
      _victories += 1;
      _turnCounter += 1;
      _heroMana = leveledUp ? _maxMana : (_heroMana + 24).clamp(0, _maxMana);
      _addLog(
        'Перемога над "${_enemy.name}"! Отримано +$gainedXp XP (Всього XP: ${_hero.xp}).',
        BattleLogTone.victory,
      );
      if (leveledUp) {
        _addLog(
          'Рівень підвищено до ${_hero.level}! Max HP: ${_hero.maxHp}, Атака: ${_hero.attack}, Захист: ${_hero.defense}.',
          BattleLogTone.victory,
        );
      }
    });
    if (leveledUp) {
      _triggerHeroCallout('РІВЕНЬ ${_hero.level}!', RpgThemeColors.warmGold);
    } else {
      _triggerHeroCallout('+$gainedXp XP', RpgThemeColors.xpPurple);
    }
  }

  void _spawnNextEnemy() {
    setState(() {
      _waveCounter += 1;
      _enemyStyle = _styleForWave(_waveCounter);
      _enemy = _createEnemyForWave(_waveCounter);
      _heroMana = (_heroMana + 20).clamp(0, _maxMana);
      _addLog(
        'Хвиля $_waveCounter: на арену виходить "${_enemy.name}" (Рівень ${_enemy.level}).',
        BattleLogTone.info,
      );
    });
  }

  Future<void> _resetArena({HeroPreset? nextPreset}) async {
    final preset = nextPreset ?? _selectedPreset;
    final freshHero = _createInitialHero(preset);
    final availableSkills = await _progression.getAvailableSkills(freshHero);
    if (!mounted) return;
    setState(() {
      _selectedPreset = preset;
      _waveCounter = 1;
      _turnCounter = 1;
      _victories = 0;
      _totalBonusAttack = 0;
      _heroShieldActive = false;
      _hero = freshHero;
      _heroMana = _maxMana;
      _enemyStyle = _styleForWave(_waveCounter);
      _enemy = _createEnemyForWave(_waveCounter);
      _availableSkills = availableSkills;
      _heroCallout = null;
      _enemyCallout = null;
      _battleLog.clear();
      _addLog(
        'Новий бій! Обрано героя "${_hero.name}" (${preset.title}). Супротивник: "${_enemy.name}".',
        BattleLogTone.info,
      );
    });
  }

  int _nextLevelThreshold() {
    final nextLevel = _hero.level + 1;
    return _xpTable[nextLevel] ?? _xpTable[_hero.level] ?? 100;
  }

  double _xpProgressRatio() {
    if (_hero.level >= _progression.maxLevel) return 1.0;
    final currentMin = _xpTable[_hero.level] ?? 0;
    final nextMin = _nextLevelThreshold();
    final span = (nextMin - currentMin).clamp(1, 100000);
    return ((_hero.xp - currentMin) / span).clamp(0.0, 1.0);
  }

  String _skillDescription(Skill skill) {
    switch (skill.id) {
      case 'slash':
        return 'Точний випад';
      case 'firebolt':
        return 'Вогняна куля';
      case 'aegis':
        return 'Щит + зцілення 25% HP';
      case 'venom':
        return 'Отруйний удар';
      case 'whirlwind':
        return 'Подвійна серія ударів';
      case 'thunder':
        return 'Крит 2.0x + оглушення';
      case 'titan':
        return '100% HP + щит +10 ATK';
      default:
        return 'Особлива навичка';
    }
  }

  IconData _skillIcon(Skill skill) {
    switch (skill.id) {
      case 'slash':
        return Icons.sports_martial_arts_rounded;
      case 'firebolt':
        return Icons.local_fire_department_rounded;
      case 'aegis':
        return Icons.shield_rounded;
      case 'venom':
        return Icons.science_rounded;
      case 'whirlwind':
        return Icons.cyclone_rounded;
      case 'thunder':
        return Icons.bolt_rounded;
      case 'titan':
        return Icons.workspace_premium_rounded;
      default:
        return Icons.auto_awesome_rounded;
    }
  }

  Color _skillColor(Skill skill) {
    switch (skill.id) {
      case 'slash':
        return RpgThemeColors.amberGold;
      case 'firebolt':
        return const Color(0xFFF97316);
      case 'aegis':
        return RpgThemeColors.manaBlue;
      case 'venom':
        return RpgThemeColors.poisonGreen;
      case 'whirlwind':
        return RpgThemeColors.xpPurple;
      case 'thunder':
        return RpgThemeColors.xpCyan;
      case 'titan':
        return RpgThemeColors.warmGold;
      default:
        return RpgThemeColors.amberGold;
    }
  }

  @override
  Widget build(BuildContext context) {
    final winner = _battleSystem.determineWinner(_hero, _enemy);
    final battleActive = _hero.isAlive && _enemy.isAlive;
    final canHeal = _hero.isAlive && _hero.hp < _hero.maxHp;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.75),
            radius: 1.35,
            colors: [
              Color(0xFF1A1E3B),
              RpgThemeColors.backgroundMid,
              RpgThemeColors.background,
            ],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 860;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1140),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildTopHud(isWide),
                        const SizedBox(height: 16),
                        _buildHeroClassSelector(),
                        const SizedBox(height: 18),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _CombatantCard(
                                  character: _hero,
                                  roleLabel:
                                      'ГЕРОЙ ${_selectedPreset.title.toUpperCase()}',
                                  accentColor: _selectedPreset.accent,
                                  icon: _selectedPreset.icon,
                                  xpProgress: _xpProgressRatio(),
                                  nextLevelXp: _nextLevelThreshold(),
                                  isMaxLevel:
                                      _hero.level >= _progression.maxLevel,
                                  mana: _heroMana,
                                  maxMana: _maxMana,
                                  shieldActive: _heroShieldActive,
                                  bonusAttack: _totalBonusAttack,
                                  callout: _heroCallout,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 72,
                                ),
                                child: _VsMedallion(
                                  isBossWave: _enemyStyle.isBoss,
                                  battleActive: battleActive,
                                ),
                              ),
                              Expanded(
                                child: _CombatantCard(
                                  character: _enemy,
                                  roleLabel: _enemyStyle.isBoss
                                      ? 'БОС ХВИЛІ ${_enemyStyle.subtitle.toUpperCase()}'
                                      : 'ВОРОГ ${_enemyStyle.subtitle.toUpperCase()}',
                                  accentColor: _enemyStyle.accent,
                                  icon: _enemyStyle.icon,
                                  isBoss: _enemyStyle.isBoss,
                                  callout: _enemyCallout,
                                ),
                              ),
                            ],
                          )
                        else
                          Column(
                            children: [
                              _CombatantCard(
                                character: _hero,
                                roleLabel:
                                    'ГЕРОЙ ${_selectedPreset.title.toUpperCase()}',
                                accentColor: _selectedPreset.accent,
                                icon: _selectedPreset.icon,
                                xpProgress: _xpProgressRatio(),
                                nextLevelXp: _nextLevelThreshold(),
                                isMaxLevel:
                                    _hero.level >= _progression.maxLevel,
                                mana: _heroMana,
                                maxMana: _maxMana,
                                shieldActive: _heroShieldActive,
                                bonusAttack: _totalBonusAttack,
                                callout: _heroCallout,
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                child: _VsMedallion(
                                  isBossWave: _enemyStyle.isBoss,
                                  battleActive: battleActive,
                                  compact: true,
                                ),
                              ),
                              _CombatantCard(
                                character: _enemy,
                                roleLabel: _enemyStyle.isBoss
                                    ? 'БОС ХВИЛІ ${_enemyStyle.subtitle.toUpperCase()}'
                                    : 'ВОРОГ ${_enemyStyle.subtitle.toUpperCase()}',
                                accentColor: _enemyStyle.accent,
                                icon: _enemyStyle.icon,
                                isBoss: _enemyStyle.isBoss,
                                callout: _enemyCallout,
                              ),
                            ],
                          ),
                        const SizedBox(height: 18),
                        if (winner != null) ...[
                          _buildOutcomeBanner(winner),
                          const SizedBox(height: 16),
                        ],
                        _buildActionDeck(battleActive, canHeal, winner),
                        const SizedBox(height: 18),
                        _buildSkillsDeck(battleActive),
                        const SizedBox(height: 18),
                        _buildBattleConsole(),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTopHud(bool isWide) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF162038), Color(0xFF101729)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: RpgThemeColors.amberGold.withValues(alpha: 0.38),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: RpgThemeColors.amberGold.withValues(alpha: 0.35),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.shield_moon_rounded,
                  color: RpgThemeColors.background,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Арена RPG',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                      color: RpgThemeColors.textPrimary,
                    ),
                  ),
                  Text(
                    isWide
                        ? 'Покрокова бойова система. Мана, навички та еліксири'
                        : 'Покрокова RPG-арена',
                    style: const TextStyle(
                      fontSize: 12,
                      color: RpgThemeColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HudBadge(
                icon: Icons.local_fire_department_rounded,
                label: 'Хвиля $_waveCounter',
                color: _enemyStyle.isBoss
                    ? RpgThemeColors.crimsonDamage
                    : RpgThemeColors.amberGold,
              ),
              _HudBadge(
                icon: Icons.emoji_events_rounded,
                label: 'Перемоги: $_victories',
                color: RpgThemeColors.emeraldHp,
              ),
              _HudBadge(
                icon: Icons.hourglass_bottom_rounded,
                label: 'Хід $_turnCounter',
                color: RpgThemeColors.xpCyan,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroClassSelector() {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'Клас героя:',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: RpgThemeColors.textMuted,
          ),
        ),
        ...heroPresets.map((preset) {
          final isSelected = preset.archetype == _selectedPreset.archetype;
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: isSelected ? null : () => _resetArena(nextPreset: preset),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? preset.accent.withValues(alpha: 0.22)
                    : RpgThemeColors.surface.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? preset.accent
                      : RpgThemeColors.textMuted.withValues(alpha: 0.25),
                  width: isSelected ? 1.6 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    preset.icon,
                    size: 16,
                    color: isSelected ? preset.accent : RpgThemeColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    preset.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? RpgThemeColors.textPrimary
                          : RpgThemeColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildOutcomeBanner(Character winner) {
    final heroWon = winner == _hero;
    final accent =
        heroWon ? RpgThemeColors.emeraldHp : RpgThemeColors.crimsonDamage;
    final needsRest = _hero.hp < _hero.maxHp || _heroMana < _maxMana;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.22),
            RpgThemeColors.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent, width: 1.8),
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                heroWon
                    ? Icons.emoji_events_rounded
                    : Icons.heart_broken_rounded,
                color: accent,
                size: 30,
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    heroWon
                        ? 'Хвилю $_waveCounter пройдено!'
                        : '${_hero.name} повалений у бою',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                  Text(
                    heroWon
                        ? 'Можеш повністю відновити сили перед наступним ворогом.'
                        : 'Спробуй інший клас або розпочни нову серію хвиль.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: RpgThemeColors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (heroWon && needsRest)
                OutlinedButton.icon(
                  onPressed: _fullRestAtCamp,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: RpgThemeColors.emeraldHp,
                    side: const BorderSide(
                      color: RpgThemeColors.emeraldHp,
                      width: 1.5,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.healing_rounded, size: 18),
                  label: const Text('Повне відновлення'),
                ),
              if (heroWon)
                FilledButton.icon(
                  onPressed: _spawnNextEnemy,
                  style: FilledButton.styleFrom(
                    backgroundColor: RpgThemeColors.emeraldHp,
                    foregroundColor: RpgThemeColors.background,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Наступний ворог'),
                )
              else
                FilledButton.icon(
                  onPressed: _resetArena,
                  style: FilledButton.styleFrom(
                    backgroundColor: RpgThemeColors.amberGold,
                    foregroundColor: RpgThemeColors.background,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Новий бій'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionDeck(bool battleActive, bool canHeal, Character? winner) {
    final isFullHp = _hero.hp >= _hero.maxHp;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: RpgThemeColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: RpgThemeColors.amberGold.withValues(alpha: 0.45),
          width: 1.6,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.sports_esports_rounded,
                color: RpgThemeColors.amberGold,
                size: 18,
              ),
              const SizedBox(width: 8),
              const Text(
                'ДІЇ В БОЮ',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: RpgThemeColors.amberGold,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _resetArena,
                style: TextButton.styleFrom(
                  foregroundColor: RpgThemeColors.textMuted,
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Новий бій'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _ActionTileButton(
                title: 'Атакувати',
                subtitle: '+14 MP удар',
                icon: Icons.sports_martial_arts_rounded,
                accent: RpgThemeColors.amberGold,
                filled: true,
                onTap: battleActive ? _performAttack : null,
              ),
              _ActionTileButton(
                title: 'Отрута',
                subtitle: '-$_poisonPower HP ворогу',
                icon: Icons.science_rounded,
                accent: RpgThemeColors.poisonGreen,
                onTap: battleActive ? _applyPoisonToEnemy : null,
              ),
              _ActionTileButton(
                title: isFullHp ? 'Повне HP' : 'Зцілення',
                subtitle: isFullHp
                    ? '${_hero.hp}/${_hero.maxHp} HP'
                    : '+$_healPower HP без удару',
                icon: Icons.favorite_rounded,
                accent: RpgThemeColors.emeraldHp,
                onTap: canHeal ? _healHero : null,
              ),
              _ActionTileButton(
                title: 'Баф атаки',
                subtitle: '+6 Атака до кінця',
                icon: Icons.bolt_rounded,
                accent: RpgThemeColors.xpCyan,
                onTap: battleActive ? _buffHeroAttack : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSkillsDeck(bool battleActive) {
    final unlockedIds = _availableSkills.map((s) => s.id).toSet();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: RpgThemeColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: RpgThemeColors.xpPurple.withValues(alpha: 0.55),
          width: 1.6,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_fix_high_rounded,
                color: RpgThemeColors.xpPurple,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Магічні навички (${_availableSkills.length}/${_allSkills.length})',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: RpgThemeColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: RpgThemeColors.manaBlue.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: RpgThemeColors.manaBlue.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  '$_heroMana / $_maxMana MP',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: RpgThemeColors.manaBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _allSkills.map((skill) {
              final unlocked = unlockedIds.contains(skill.id);
              final hasEnoughMana = _heroMana >= skill.manaCost;
              final canCast = battleActive && unlocked && hasEnoughMana;
              final color = _skillColor(skill);

              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: canCast ? () => _castSkill(skill) : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: unlocked
                        ? LinearGradient(
                            colors: [
                              color.withValues(alpha: canCast ? 0.22 : 0.09),
                              RpgThemeColors.surfaceLight,
                            ],
                          )
                        : null,
                    color: unlocked
                        ? null
                        : RpgThemeColors.background.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: canCast
                          ? color
                          : unlocked
                              ? color.withValues(alpha: 0.35)
                              : RpgThemeColors.textMuted.withValues(alpha: 0.2),
                      width: canCast ? 1.6 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: unlocked
                              ? color.withValues(alpha: 0.18)
                              : Colors.white.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          unlocked ? _skillIcon(skill) : Icons.lock_outline,
                          size: 18,
                          color: unlocked ? color : RpgThemeColors.textMuted,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                skill.name,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: unlocked
                                      ? RpgThemeColors.textPrimary
                                      : RpgThemeColors.textMuted,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: RpgThemeColors.background,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  unlocked
                                      ? '${skill.manaCost} MP'
                                      : 'Рів.${skill.requiredLevel}',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: unlocked
                                        ? (hasEnoughMana
                                            ? RpgThemeColors.manaBlue
                                            : RpgThemeColors.crimsonDamage)
                                        : RpgThemeColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _skillDescription(skill),
                            style: TextStyle(
                              fontSize: 11,
                              color: unlocked
                                  ? RpgThemeColors.textMuted
                                  : RpgThemeColors.textMuted
                                      .withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildBattleConsole() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: RpgThemeColors.consoleBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: RpgThemeColors.amberGold.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.terminal_rounded,
                color: RpgThemeColors.amberGold,
                size: 18,
              ),
              const SizedBox(width: 8),
              const Text(
                'ХРОНІКА БОЮ',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: RpgThemeColors.amberGold,
                ),
              ),
              const Spacer(),
              Text(
                '${_battleLog.length} подій',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  color: RpgThemeColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: ListView.separated(
              itemCount: _battleLog.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final entry = _battleLog[index];
                final (color, icon) = switch (entry.tone) {
                  BattleLogTone.damage => (
                      RpgThemeColors.crimsonDamage,
                      Icons.local_fire_department_rounded,
                    ),
                  BattleLogTone.heal => (
                      RpgThemeColors.emeraldHp,
                      Icons.favorite_rounded,
                    ),
                  BattleLogTone.buff => (
                      RpgThemeColors.xpCyan,
                      Icons.shield_rounded,
                    ),
                  BattleLogTone.skill => (
                      RpgThemeColors.xpPurple,
                      Icons.auto_fix_high_rounded,
                    ),
                  BattleLogTone.victory => (
                      RpgThemeColors.warmGold,
                      Icons.emoji_events_rounded,
                    ),
                  BattleLogTone.info => (
                      RpgThemeColors.textMuted,
                      Icons.chevron_right_rounded,
                    ),
                };

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(icon, size: 14, color: color),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        '[${entry.timestamp}] ${entry.message}',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12.5,
                          color: color,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _HudBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _HudBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _VsMedallion extends StatelessWidget {
  final bool isBossWave;
  final bool battleActive;
  final bool compact;

  const _VsMedallion({
    required this.isBossWave,
    required this.battleActive,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isBossWave
        ? RpgThemeColors.crimsonDamage
        : RpgThemeColors.amberGold;

    return Container(
      width: compact ? 64 : 58,
      height: compact ? 38 : 58,
      decoration: BoxDecoration(
        shape: compact ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: compact ? BorderRadius.circular(18) : null,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: battleActive ? 0.35 : 0.14),
            RpgThemeColors.surface,
          ],
        ),
        border: Border.all(color: accent, width: 2),
        boxShadow: [
          if (battleActive)
            BoxShadow(
              color: accent.withValues(alpha: 0.35),
              blurRadius: 16,
            ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        'VS',
        style: TextStyle(
          fontSize: compact ? 15 : 18,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
          color: accent,
        ),
      ),
    );
  }
}

class _ActionTileButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final bool filled;
  final VoidCallback? onTap;

  const _ActionTileButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    this.filled = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final effectiveColor = enabled ? accent : RpgThemeColors.textMuted;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          gradient: filled && enabled
              ? LinearGradient(
                  colors: [accent, accent.withValues(alpha: 0.82)],
                )
              : null,
          color: filled && enabled
              ? null
              : enabled
                  ? accent.withValues(alpha: 0.12)
                  : RpgThemeColors.background.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: enabled
                ? accent.withValues(alpha: filled ? 1.0 : 0.65)
                : RpgThemeColors.textMuted.withValues(alpha: 0.2),
            width: 1.5,
          ),
          boxShadow: [
            if (filled && enabled)
              BoxShadow(
                color: accent.withValues(alpha: 0.32),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: filled && enabled
                  ? RpgThemeColors.background
                  : effectiveColor,
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: filled && enabled
                        ? RpgThemeColors.background
                        : (enabled
                            ? RpgThemeColors.textPrimary
                            : RpgThemeColors.textMuted),
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: filled && enabled
                        ? RpgThemeColors.background.withValues(alpha: 0.82)
                        : effectiveColor.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CombatantCard extends StatelessWidget {
  final Character character;
  final String roleLabel;
  final Color accentColor;
  final IconData icon;
  final double? xpProgress;
  final int? nextLevelXp;
  final bool isMaxLevel;
  final int? mana;
  final int? maxMana;
  final bool shieldActive;
  final int bonusAttack;
  final bool isBoss;
  final FloatingCallout? callout;

  const _CombatantCard({
    required this.character,
    required this.roleLabel,
    required this.accentColor,
    required this.icon,
    this.xpProgress,
    this.nextLevelXp,
    this.isMaxLevel = false,
    this.mana,
    this.maxMana,
    this.shieldActive = false,
    this.bonusAttack = 0,
    this.isBoss = false,
    this.callout,
  });

  Color _hpBarColor(double ratio) {
    if (ratio > 0.55) return RpgThemeColors.emeraldHp;
    if (ratio > 0.25) return RpgThemeColors.amberGold;
    return RpgThemeColors.crimsonDamage;
  }

  @override
  Widget build(BuildContext context) {
    final hpRatio = character.maxHp > 0
        ? (character.hp / character.maxHp).clamp(0.0, 1.0)
        : 0.0;
    final hpColor = _hpBarColor(hpRatio);
    final manaRatio = (mana != null && maxMana != null && maxMana! > 0)
        ? (mana! / maxMana!).clamp(0.0, 1.0)
        : 0.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                RpgThemeColors.surfaceLight,
                RpgThemeColors.surface,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: character.isAlive
                  ? accentColor.withValues(alpha: 0.85)
                  : RpgThemeColors.textMuted.withValues(alpha: 0.3),
              width: isBoss ? 2.6 : 2.0,
            ),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(
                  alpha: character.isAlive ? 0.18 : 0.04,
                ),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          accentColor.withValues(alpha: 0.3),
                          accentColor.withValues(alpha: 0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: accentColor, width: 1.5),
                    ),
                    child: Icon(icon, color: accentColor, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          roleLabel,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          character.name,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: character.isAlive
                                ? RpgThemeColors.textPrimary
                                : RpgThemeColors.textMuted,
                            decoration: character.isAlive
                                ? null
                                : TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: RpgThemeColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: RpgThemeColors.amberGold,
                        width: 1.3,
                      ),
                    ),
                    child: Text(
                      'Рів. ${character.level}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: RpgThemeColors.amberGold,
                      ),
                    ),
                  ),
                ],
              ),
              if (shieldActive || bonusAttack > 0 || !character.isAlive) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (shieldActive)
                      const _StatusPill(
                        label: 'Щит активний',
                        icon: Icons.shield_rounded,
                        color: RpgThemeColors.manaBlue,
                      ),
                    if (bonusAttack > 0)
                      _StatusPill(
                        label: 'Баф +$bonusAttack ATK',
                        icon: Icons.bolt_rounded,
                        color: RpgThemeColors.xpCyan,
                      ),
                    if (!character.isAlive)
                      const _StatusPill(
                        label: 'Повалений',
                        icon: Icons.close_rounded,
                        color: RpgThemeColors.crimsonDamage,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              _AnimatedStatBar(
                label: 'Здоров\'я',
                valueText: '${character.hp} / ${character.maxHp}',
                ratio: hpRatio,
                startColor: hpColor,
                endColor: hpColor.withValues(alpha: 0.78),
              ),
              if (mana != null && maxMana != null) ...[
                const SizedBox(height: 12),
                _AnimatedStatBar(
                  label: 'Мана',
                  valueText: '$mana / $maxMana',
                  ratio: manaRatio,
                  startColor: RpgThemeColors.manaBlue,
                  endColor: RpgThemeColors.xpCyan,
                  height: 9,
                ),
              ],
              if (xpProgress != null) ...[
                const SizedBox(height: 12),
                _AnimatedStatBar(
                  label: 'Досвід',
                  valueText: isMaxLevel
                      ? '${character.xp} XP (MAX)'
                      : '${character.xp} / ${nextLevelXp ?? 100} XP',
                  ratio: xpProgress!,
                  startColor: RpgThemeColors.xpPurple,
                  endColor: RpgThemeColors.xpCyan,
                  height: 9,
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _StatChip(
                      icon: Icons.gavel_rounded,
                      label: 'Атака',
                      value: '${character.attack}',
                      color: RpgThemeColors.amberGold,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatChip(
                      icon: Icons.shield_outlined,
                      label: 'Захист',
                      value: '${character.defense}',
                      color: RpgThemeColors.xpCyan,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (callout != null)
          Positioned(
            top: -12,
            right: 18,
            child: TweenAnimationBuilder<double>(
              key: ValueKey(callout!.id),
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              builder: (context, t, child) {
                return Transform.translate(
                  offset: Offset(0, -10 * t),
                  child: Opacity(
                    opacity: t.clamp(0.0, 1.0),
                    child: child,
                  ),
                );
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: RpgThemeColors.background,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: callout!.color, width: 1.8),
                  boxShadow: [
                    BoxShadow(
                      color: callout!.color.withValues(alpha: 0.45),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: Text(
                  callout!.text,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: callout!.color,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AnimatedStatBar extends StatelessWidget {
  final String label;
  final String valueText;
  final double ratio;
  final Color startColor;
  final Color endColor;
  final double height;

  const _AnimatedStatBar({
    required this.label,
    required this.valueText,
    required this.ratio,
    required this.startColor,
    required this.endColor,
    this.height = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: RpgThemeColors.textMuted,
              ),
            ),
            Text(
              valueText,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: startColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: height,
            color: RpgThemeColors.background,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: ratio.clamp(0.0, 1.0)),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              builder: (context, animatedRatio, _) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: animatedRatio,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [startColor, endColor],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const _StatusPill({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: RpgThemeColors.background.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: RpgThemeColors.textMuted,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
