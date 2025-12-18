/// Game Controller - manages high-level game state
/// Handles score, lives, health, wave progression, and power-ups

library;

import 'package:flutter/foundation.dart';
import '../utils/constants.dart';
import 'systems/power_up_upgrade_system.dart';

/// Power-up state with stack level
class ActivePowerUp {
  final PowerUpType type;
  int stackLevel;

  ActivePowerUp(this.type, {this.stackLevel = 1});
}

/// Manages game state: score, lives, health, waves, power-ups
class GameController {
  int _score = 0;
  int _highScore = 0;
  int _lives = PlayerConfig.startingLives;
  int _health = PlayerConfig.maxHealth;
  int _wave = 1;
  int _gold = 0;

  final Map<PowerUpType, int> _powerUpStacks = {};

  // Alert system for UI
  final ValueNotifier<String?> alertMessage = ValueNotifier(null);

  // Getters
  int get score => _score;
  int get highScore => _highScore;
  int get lives => _lives;
  int get health => _health;
  int get wave => _wave;
  int get gold => _gold;
  Map<PowerUpType, int> get powerUpStacks => Map.unmodifiable(_powerUpStacks);

  // Power-up checks
  int getStack(PowerUpType type) => _powerUpStacks[type] ?? 0;
  bool hasPowerUp(PowerUpType type) => (_powerUpStacks[type] ?? 0) > 0;

  // Legacy/Convenience getters for compatibility
  bool get hasSpreadShot => hasPowerUp(PowerUpType.spreadShot);
  bool get hasRapidFire => hasPowerUp(PowerUpType.rapidFire);
  bool get hasShield => hasPowerUp(PowerUpType.shield);

  // New getters
  bool get hasSpeedBoost => hasPowerUp(PowerUpType.speed);
  bool get hasDamageBoost => hasPowerUp(PowerUpType.damage);
  bool get hasMagnet => hasPowerUp(PowerUpType.magnet);

  /// Reset for new game
  void reset() {
    _score = 0;
    _lives = PlayerConfig.startingLives;
    _health = PlayerConfig.maxHealth;
    _wave = 1;
    _gold = 0;
    _powerUpStacks.clear();
  }

  /// Add gold
  void addGold(int amount) {
    _gold += amount;
  }

  /// Add score and check for level up
  /// Returns true if level up occurred
  /// Add score and check for level up
  /// Returns the PowerUpType granted as a reward, or null if no level up or no reward
  PowerUpType? addScore(int points) {
    _score += points;
    if (_score > _highScore) {
      _highScore = _score;
    }

    // Level Up Check: Every 1000 points
    int expectedLevel = (_score ~/ 1000) + 1;
    if (expectedLevel > _wave) {
      _wave = expectedLevel;
      return _grantLevelUpReward(_wave);
    }
    return null;
  }

  PowerUpType? _grantLevelUpReward(int level) {
    PowerUpType? reward;

    // Check specific rewards
    if (LevelRewardConfig.rewards.containsKey(level)) {
      reward = LevelRewardConfig.rewards[level];
    } else if (level > 10 && level % 5 == 0) {
      // Random reward for high levels
      final types = PowerUpType.values.toList();
      reward = types[DateTime.now().millisecond % types.length];
    }

    if (reward != null) {
      activatePowerUp(reward);
    }

    return reward; // Return to notify UI
  }

  /// Take damage, returns true if player died
  bool takeDamage(int damage) {
    // Shield absorbs hits based on stack
    if (hasPowerUp(PowerUpType.shield)) {
      // Reduce stack by 1 (consume one shield layer)
      // Or maybe shield just reduces damage? User said "Stacking".
      // Let's say Shield Stack = Extra Hit Points essentially.
      // Implementing: Consume 1 stack to negate damage.
      _decreaseStack(PowerUpType.shield);
      return false;
    }

    _health -= damage;
    if (_health <= 0) {
      _health = 0;
      _lives--;

      // Reset power-ups on death (or maybe keep gold?)
      // User said "Power-ups persist until player dies"
      _powerUpStacks.clear();

      if (_lives > 0) {
        // Respawn with full health
        _health = PlayerConfig.maxHealth;
      }
      return true;
    }
    return false;
  }

  /// Heal player
  void heal(int amount) {
    _health = (_health + amount).clamp(0, PlayerConfig.maxHealth);
  }

  /// Activate a power-up (Stacking)
  /// Returns true if a milestone (level up) was reached
  bool activatePowerUp(PowerUpType type) {
    if (type == PowerUpType.health) {
      final stacks = getStack(type);
      final level = PowerUpUpgradeSystem.instance.getCurrentLevel(type, stacks + 1);
      if (level != null && level.gameplay.maxHPBonus != null) {
        heal(level.gameplay.maxHPBonus!);
      } else {
        heal(PowerUpConfig.healthPackAmount);
      }
      _powerUpStacks.update(type, (value) => value + 1, ifAbsent: () => 1);
      return false;
    }
    
    final oldStack = _powerUpStacks[type] ?? 0;
    final oldLevel = PowerUpUpgradeSystem.instance.getCurrentLevel(type, oldStack);
    
    _powerUpStacks.update(type, (value) => value + 1, ifAbsent: () => 1);
    
    final newStack = _powerUpStacks[type]!;
    final newLevel = PowerUpUpgradeSystem.instance.getCurrentLevel(type, newStack);
    
    // Check if we reached a new level (milestone)
    if (oldLevel?.level != newLevel?.level && newLevel != null) {
      final levelName = newLevel.name;
      showAlert("${_getPowerUpName(type)} UPGRADED! $levelName");
      return true; // Milestone reached
    }
    
    return false;
  }
  
  /// Get power-up tier (0-based, increases every 5 stacks)
  int getPowerUpTier(PowerUpType type) {
    return (getStack(type) ~/ 5);
  }
  
  /// Get power-up name for display
  String _getPowerUpName(PowerUpType type) {
    switch (type) {
      case PowerUpType.spreadShot:
        return "SPREAD SHOT";
      case PowerUpType.rapidFire:
        return "RAPID FIRE";
      case PowerUpType.shield:
        return "SHIELD";
      case PowerUpType.speed:
        return "SPEED";
      case PowerUpType.damage:
        return "DAMAGE";
      case PowerUpType.health:
        return "HEALTH";
      case PowerUpType.magnet:
        return "MAGNET";
    }
  }

  void _decreaseStack(PowerUpType type) {
    if (_powerUpStacks.containsKey(type)) {
      _powerUpStacks[type] = _powerUpStacks[type]! - 1;
      if (_powerUpStacks[type]! <= 0) {
        _powerUpStacks.remove(type);
      }
    }
  }

  /// Trigger a transient alert message
  void showAlert(String message) {
    alertMessage.value = message;
    Future.delayed(const Duration(seconds: 3), () {
      if (alertMessage.value == message) {
        alertMessage.value = null;
      }
    });
  }

  /// Update loop (not needed for persistent powerups unless we add timed effects later)
  void update(double dt) {
    // No-op for now
  }

  // Computed Stats based on JSON upgrade system
  double get fireRateMultiplier {
    final stacks = getStack(PowerUpType.rapidFire);
    final level = PowerUpUpgradeSystem.instance.getCurrentLevel(PowerUpType.rapidFire, stacks);
    if (level != null && level.gameplay.fireRateMultiplier != null) {
      return 1.0 / level.gameplay.fireRateMultiplier!;
    }
    // Fallback to old system
    final tier = getPowerUpTier(PowerUpType.rapidFire);
    return 1.0 / (1.0 + stacks * 0.2 + tier * 0.25);
  }
  
  int get bulletCount {
    final stacks = getStack(PowerUpType.spreadShot);
    final level = PowerUpUpgradeSystem.instance.getCurrentLevel(PowerUpType.spreadShot, stacks);
    if (level != null && level.gameplay.projectileCount != null) {
      return level.gameplay.projectileCount!;
    }
    // Fallback to old system
    final tier = getPowerUpTier(PowerUpType.spreadShot);
    return 1 + stacks * 2 + tier * 1;
  }
  
  double get damageMultiplier {
    final stacks = getStack(PowerUpType.damage);
    final level = PowerUpUpgradeSystem.instance.getCurrentLevel(PowerUpType.damage, stacks);
    if (level != null) {
      return level.gameplay.damageMultiplier;
    }
    // Fallback to old system
    final tier = getPowerUpTier(PowerUpType.damage);
    return 1.0 + stacks * 0.2 + tier * 0.1;
  }
  
  double get speedMultiplier {
    final stacks = getStack(PowerUpType.speed);
    final level = PowerUpUpgradeSystem.instance.getCurrentLevel(PowerUpType.speed, stacks);
    if (level != null && level.gameplay.speedMultiplier != null) {
      return level.gameplay.speedMultiplier!;
    }
    // Fallback to old system
    final tier = getPowerUpTier(PowerUpType.speed);
    return 1.0 + stacks * 0.1 + tier * 0.05;
  }
  
  double get bulletSpeedMultiplier {
    final stacks = getStack(PowerUpType.speed);
    final level = PowerUpUpgradeSystem.instance.getCurrentLevel(PowerUpType.speed, stacks);
    if (level != null && level.gameplay.projectileSpeed != null) {
      return level.gameplay.projectileSpeed!;
    }
    // Fallback to old system
    final tier = getPowerUpTier(PowerUpType.speed);
    return 1.0 + stacks * 0.15 + tier * 0.05;
  }
  
  /// Get magnet range multiplier based on tier
  double get magnetRangeMultiplier {
    final stacks = getStack(PowerUpType.magnet);
    final level = PowerUpUpgradeSystem.instance.getCurrentLevel(PowerUpType.magnet, stacks);
    if (level != null && level.gameplay.magnetRadius != null) {
      // Convert radius to multiplier (base radius is ~40)
      return level.gameplay.magnetRadius! / 40.0;
    }
    // Fallback to old system
    final tier = getPowerUpTier(PowerUpType.magnet);
    return 1.0 + tier * 0.25;
  }
  
  /// Get current power-up level name
  String? getPowerUpLevelName(PowerUpType type) {
    final stacks = getStack(type);
    final level = PowerUpUpgradeSystem.instance.getCurrentLevel(type, stacks);
    return level?.name;
  }
  
  /// Get current power-up level
  PowerUpLevel? getPowerUpLevel(PowerUpType type) {
    final stacks = getStack(type);
    return PowerUpUpgradeSystem.instance.getCurrentLevel(type, stacks);
  }
  
  /// Check if power-up has special ability
  bool hasPowerUpSpecial(PowerUpType type, String special) {
    final stacks = getStack(type);
    return PowerUpUpgradeSystem.instance.hasSpecial(type, stacks, special);
  }
}
