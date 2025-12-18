/// Power-Up Upgrade System
/// Loads and manages power-up upgrade definitions from JSON

library;

import 'dart:convert';
import 'package:flutter/services.dart';
import '../../utils/constants.dart';

/// Power-up upgrade level definition
class PowerUpLevel {
  final int level;
  final int stackThreshold;
  final String name;
  final PowerUpGameplay gameplay;
  final PowerUpVisual visual;
  final PowerUpAudio audio;
  final String notes;

  PowerUpLevel({
    required this.level,
    required this.stackThreshold,
    required this.name,
    required this.gameplay,
    required this.visual,
    required this.audio,
    required this.notes,
  });

  factory PowerUpLevel.fromJson(Map<String, dynamic> json) {
    return PowerUpLevel(
      level: json['level'] as int,
      stackThreshold: json['stackThreshold'] as int,
      name: json['name'] as String,
      gameplay: PowerUpGameplay.fromJson(json['gameplay'] as Map<String, dynamic>),
      visual: PowerUpVisual.fromJson(json['visual'] as Map<String, dynamic>),
      audio: PowerUpAudio.fromJson(json['audio'] as Map<String, dynamic>),
      notes: json['notes'] as String,
    );
  }
}

/// Gameplay modifiers for a power-up level
class PowerUpGameplay {
  final double damageMultiplier;
  final double? projectileSpeed;
  final int? projectileCount;
  final double? fireRateMultiplier;
  final double? speedMultiplier;
  final int? shieldHP;
  final double? rechargeRate;
  final int? maxHPBonus;
  final int? regen;
  final double? magnetRadius;
  final double? magnetStrength;
  final int? duration;
  final List<String> special;

  PowerUpGameplay({
    this.damageMultiplier = 1.0,
    this.projectileSpeed,
    this.projectileCount,
    this.fireRateMultiplier,
    this.speedMultiplier,
    this.shieldHP,
    this.rechargeRate,
    this.maxHPBonus,
    this.regen,
    this.magnetRadius,
    this.magnetStrength,
    this.duration,
    this.special = const [],
  });

  factory PowerUpGameplay.fromJson(Map<String, dynamic> json) {
    return PowerUpGameplay(
      damageMultiplier: (json['damageMultiplier'] as num?)?.toDouble() ?? 1.0,
      projectileSpeed: (json['projectileSpeed'] as num?)?.toDouble(),
      projectileCount: json['projectileCount'] as int?,
      fireRateMultiplier: (json['fireRateMultiplier'] as num?)?.toDouble(),
      speedMultiplier: (json['speedMultiplier'] as num?)?.toDouble(),
      shieldHP: json['shieldHP'] as int?,
      rechargeRate: (json['rechargeRate'] as num?)?.toDouble(),
      maxHPBonus: json['maxHPBonus'] as int?,
      regen: json['regen'] as int?,
      magnetRadius: (json['magnetRadius'] as num?)?.toDouble(),
      magnetStrength: (json['magnetStrength'] as num?)?.toDouble(),
      duration: json['duration'] as int?,
      special: (json['special'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList() ?? [],
    );
  }
}

/// Visual properties for a power-up level
class PowerUpVisual {
  final String colorHex;
  final String? projectileSprite;
  final String? trail;
  final String? particle;
  final double size;
  final double glowIntensity;

  PowerUpVisual({
    required this.colorHex,
    this.projectileSprite,
    this.trail,
    this.particle,
    this.size = 1.0,
    this.glowIntensity = 0.0,
  });

  factory PowerUpVisual.fromJson(Map<String, dynamic> json) {
    return PowerUpVisual(
      colorHex: json['colorHex'] as String? ?? '#FFFFFF',
      projectileSprite: json['projectileSprite'] as String?,
      trail: json['trail'] as String?,
      particle: json['particle'] as String?,
      size: (json['size'] as num?)?.toDouble() ?? 1.0,
      glowIntensity: (json['glowIntensity'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Audio properties for a power-up level
class PowerUpAudio {
  final String? fireSfx;
  final String? upgradeSfx;

  PowerUpAudio({
    this.fireSfx,
    this.upgradeSfx,
  });

  factory PowerUpAudio.fromJson(Map<String, dynamic> json) {
    return PowerUpAudio(
      fireSfx: json['fireSfx'] as String?,
      upgradeSfx: json['upgradeSfx'] as String?,
    );
  }
}

/// Power-up definition with all levels
class PowerUpDefinition {
  final String id;
  final String displayName;
  final int stackToLevel;
  final int maxLevel;
  final List<PowerUpLevel>? levels;
  final List<Map<String, dynamic>>? levelTemplate;

  PowerUpDefinition({
    required this.id,
    required this.displayName,
    required this.stackToLevel,
    required this.maxLevel,
    this.levels,
    this.levelTemplate,
  });

  factory PowerUpDefinition.fromJson(Map<String, dynamic> json) {
    return PowerUpDefinition(
      id: json['id'] as String,
      displayName: json['displayName'] as String,
      stackToLevel: json['stackToLevel'] as int,
      maxLevel: json['maxLevel'] as int,
      levels: json['levels'] != null
          ? (json['levels'] as List<dynamic>)
              .map((e) => PowerUpLevel.fromJson(e as Map<String, dynamic>))
              .toList()
          : null,
      levelTemplate: json['levelTemplate'] != null
          ? (json['levelTemplate'] as List<dynamic>)
              .map((e) => e as Map<String, dynamic>)
              .toList()
          : null,
    );
  }

  /// Get the current level based on stack count
  PowerUpLevel? getLevelForStacks(int stacks) {
    if (levels == null || levels!.isEmpty) {
      return null;
    }

    // Find the highest level that the stacks qualify for
    for (int i = levels!.length - 1; i >= 0; i--) {
      if (stacks >= levels![i].stackThreshold) {
        return levels![i];
      }
    }

    // Return first level if stacks are below minimum
    return levels!.first;
  }

  /// Get level by level number (1-based)
  PowerUpLevel? getLevel(int level) {
    if (levels == null) return null;
    if (level < 1 || level > levels!.length) return null;
    return levels![level - 1];
  }
}

/// Power-Up Upgrade System
class PowerUpUpgradeSystem {
  static PowerUpUpgradeSystem? _instance;
  static PowerUpUpgradeSystem get instance {
    _instance ??= PowerUpUpgradeSystem._();
    return _instance!;
  }

  PowerUpUpgradeSystem._();

  final Map<String, PowerUpDefinition> _definitions = {};
  bool _loaded = false;

  /// Load power-up definitions from JSON
  Future<void> loadDefinitions() async {
    if (_loaded) return;

    try {
      final jsonString = await rootBundle.loadString('lib/data/power_up_upgrades.json');
      final jsonData = json.decode(jsonString) as Map<String, dynamic>;
      final powerUps = jsonData['powerUps'] as List<dynamic>;

      for (final powerUpJson in powerUps) {
        final definition = PowerUpDefinition.fromJson(powerUpJson as Map<String, dynamic>);
        _definitions[definition.id] = definition;
      }

      _loaded = true;
    } catch (e) {
      print('Error loading power-up definitions: $e');
      // Continue with empty definitions
    }
  }

  /// Get power-up definition by ID
  PowerUpDefinition? getDefinition(String id) {
    return _definitions[id];
  }

  /// Get power-up definition by PowerUpType
  PowerUpDefinition? getDefinitionByType(PowerUpType type) {
    final id = _typeToId(type);
    return _definitions[id];
  }

  /// Get current level for a power-up type and stack count
  PowerUpLevel? getCurrentLevel(PowerUpType type, int stacks) {
    final definition = getDefinitionByType(type);
    if (definition == null) return null;
    return definition.getLevelForStacks(stacks);
  }

  /// Convert PowerUpType to JSON ID
  String _typeToId(PowerUpType type) {
    switch (type) {
      case PowerUpType.spreadShot:
        return 'spreadShot';
      case PowerUpType.rapidFire:
        return 'rapidFire';
      case PowerUpType.shield:
        return 'shield';
      case PowerUpType.speed:
        return 'speed';
      case PowerUpType.damage:
        return 'damage';
      case PowerUpType.health:
        return 'health';
      case PowerUpType.magnet:
        return 'magnet';
    }
  }

  /// Check if a power-up has a special ability
  bool hasSpecial(PowerUpType type, int stacks, String special) {
    final level = getCurrentLevel(type, stacks);
    return level?.gameplay.special.contains(special) ?? false;
  }
}

