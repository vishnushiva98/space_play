/// Spawn system - manages wave-based enemy spawning
/// Handles difficulty progression and enemy variety

library;

import 'dart:math';

import 'package:flame/components.dart';

import '../../utils/constants.dart';
import '../entities/enemy.dart';
import '../main_game.dart';

/// Manages enemy wave spawning
class SpawnSystem {
  final SpaceShooterGame game;

  int _currentWave = 1;
  int _enemiesInWave = 0;
  int _enemiesKilled = 0;
  int _enemiesToSpawn = 0;
  double _spawnTimer = 0;
  bool _isActive = false;
  bool _bossActive = false;
  double _bossWarningTimer = 0;

  final Random _random = Random();

  SpawnSystem({required this.game});

  /// Start or Update difficulty level
  void setLevel(int waveNumber) {
    // _currentWave is now synced from GameController in update()
    // _currentWave = waveNumber;
    _enemiesKilled = 0; // Reset kill count for stats only, not logic
    _isActive = true;

    // In infinite mode, we don't calculate max enemies.
    // We just keep spawning.

    // Optional: Decrease spawn timer slightly as levels go up
    // _spawnTimer = max(0.5, 2.0 - _currentWave * 0.1);
  }

  /// Stop spawning
  void stop() {
    _isActive = false;
  }

  /// Reset wave to initial state
  void reset() {
    _currentWave = 1;
    _enemiesKilled = 0;
    _enemiesInWave = 0;
    _enemiesToSpawn = 0;
    _spawnTimer = 0;
    _isActive = false;
  }

  /// Called when an enemy is killed
  void onEnemyKilled() {
    _enemiesKilled++;
    // Infinite mode: No "Wave Complete" check here.
    // MainGame listens to score updates for Level Up.
  }

  /// Update spawn timer and spawn enemies
  void update(double dt) {
    if (!_isActive) return; // Infinite spawning, only check active status

    // Sync wave with controller and trigger alerts
    // Handle both increases and resets (when controller wave < current wave)
    if (game.gameController.wave != _currentWave) {
      final oldWave = _currentWave;
      _currentWave = game.gameController.wave;
      if (_currentWave > 1) {
        _checkWaveAlerts();
      }
      
      // Check if entering boss wave
      if (_isBossWave(_currentWave) && !_isBossWave(oldWave)) {
        _onBossWaveStart();
      }
    }

    // Handle boss warning countdown
    if (_bossWarningTimer > 0) {
      _bossWarningTimer -= dt;
      if (_bossWarningTimer <= 0) {
        _spawnBoss();
      }
      return; // Don't spawn normal enemies during warning
    }

    // Don't spawn normal enemies if boss is active
    if (_bossActive) {
      return;
    }

    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      _spawnEnemy();
      // Difficulty ramp: Decrease delay by 0.1s per 3 levels, min 0.5s
      double delay = max(
        0.5,
        WaveConfig.spawnDelay - (_currentWave ~/ 3) * 0.1,
      );
      _spawnTimer = delay;
    }
  }
  
  /// Check if wave is a boss wave
  bool _isBossWave(int wave) {
    return wave % WaveConfig.bossWaveInterval == 0 && wave > 0;
  }
  
  /// Called when entering a boss wave
  void _onBossWaveStart() {
    _bossActive = false;
    _clearAllEnemies();
    _showBossWarning();
  }
  
  /// Clear all non-boss enemies from the game
  void _clearAllEnemies() {
    final enemies = game.world.children.whereType<Enemy>().toList();
    for (final enemy in enemies) {
      // Only clear non-boss enemies (bosses have modifier.boss)
      if (enemy.modifier != EnemyModifier.boss) {
        enemy.removeFromParent();
      }
    }
  }
  
  /// Show boss warning with countdown
  void _showBossWarning() {
    _bossWarningTimer = 3.0; // 3 second countdown
    game.gameController.showAlert("BOSS APPROACHING...");
    
    // Show countdown alerts
    Future.delayed(const Duration(seconds: 1), () {
      if (_bossWarningTimer > 0) {
        game.gameController.showAlert("3...");
      }
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (_bossWarningTimer > 0) {
        game.gameController.showAlert("2...");
      }
    });
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (_bossWarningTimer > 0) {
        game.gameController.showAlert("1...");
      }
    });
  }
  
  /// Spawn the boss for current wave
  void _spawnBoss() {
    _bossActive = true;
    _bossWarningTimer = 0;
    
    // Get boss type for this wave tier
    final bossTier = _currentWave ~/ WaveConfig.bossWaveInterval;
    
    // Spawn boss at top center
    final boss = Enemy(
      position: Vector2(game.size.x / 2, -100),
      type: EnemyType.mothership,
      pattern: MovementPattern.patrol,
      level: _currentWave,
      tier: 3, // Bosses are always tier 3
      modifier: EnemyModifier.boss,
    );
    
    game.world.add(boss);
    game.gameController.showAlert("${_getBossName(bossTier)} HAS ARRIVED!");
  }
  
  /// Get boss type name for tier
  String _getBossName(int tier) {
    switch (tier) {
      case 1:
        return "CHARGE BRUTE";
      case 2:
        return "HIVE MOTHER";
      case 3:
        return "VOID SHIFTER";
      case 4:
        return "MAGNETAR";
      case 5:
        return "TITAN";
      default:
        return "BOSS";
    }
  }
  
  /// Check if boss is currently active
  bool get isBossActive => _bossActive;
  
  /// Called when boss is defeated
  void onBossDefeated() {
    _bossActive = false;
  }

  void _checkWaveAlerts() {
    // Boss Warning (Every 10 waves)
    if (_currentWave % 10 == 0) {
      game.gameController.showAlert("WARNING: BOSS APPROACHING");
      return; // High priority, return early
    }

    // New Enemy Warning
    if (_currentWave == WaveConfig.wavesPerNewEnemyType) {
      game.gameController.showAlert("NEW INTEL: INTERCEPTOR DETECTED");
    } else if (_currentWave == WaveConfig.wavesPerNewEnemyType * 2) {
      game.gameController.showAlert("NEW INTEL: MOTHERSHIP DETECTED");
    } else if (_currentWave == 5) {
      game.gameController.showAlert("NEW INTEL: ARMORED UNITS");
    } else if (_currentWave == 8) {
      game.gameController.showAlert("NEW INTEL: SPECTRAL UNITS");
    }
  }

  /// Spawn a single enemy
  void _spawnEnemy() {
    // Don't spawn normal enemies during boss waves
    if (_isBossWave(_currentWave) && _bossActive) {
      return;
    }

    // Determine enemy type based on wave
    final type = _getEnemyType();
    final pattern = _getMovementPattern(type); // Fixed: Pass type to getPattern

    // Determine Modifier based on unlocking schedule
    final modifier = _getModifierForWave(_currentWave);

    // Calculate Tier based on Wave (Level)
    int tier = 0;
    if (_currentWave >= 6) {
      final roll = _random.nextDouble();
      if (roll < 0.2)
        tier = 2; // 20% Champion
      else if (roll < 0.5)
        tier = 1; // 30% Elite
      // 50% Base
    } else if (_currentWave >= 3) {
      if (_random.nextDouble() < 0.2) tier = 1; // 20% Elite
    }

    // Random spawn position at top of screen
    final x = _random.nextDouble() * (game.size.x - 100) + 50;
    final y = -50.0;

    final enemy = Enemy(
      position: Vector2(x, y),
      type: type,
      pattern: pattern,
      level: _currentWave,
      tier: tier,
      modifier: modifier,
    );

    game.world.add(enemy);
  }

  /// Selects an allowed modifier based on the current wave
  /// Progressive Unlocking:
  /// Wave 1-4: None
  /// Wave 5+: Armored
  /// Wave 8+: Spectral
  /// Wave 12+: Volatile
  /// Wave 15+: Shielded
  /// Wave 20+: Elite
  EnemyModifier _getModifierForWave(int wave) {
    List<EnemyModifier> allowed = [EnemyModifier.none];

    if (wave >= 5) allowed.add(EnemyModifier.armored);
    if (wave >= 8) allowed.add(EnemyModifier.spectral);
    if (wave >= 12) allowed.add(EnemyModifier.volatile);
    if (wave >= 15) allowed.add(EnemyModifier.shielded);
    if (wave >= 20) allowed.add(EnemyModifier.elite);

    // Weighted selection? Or equal?
    // Let's make 'None' less likely as waves go up
    if (allowed.length > 1 && _random.nextDouble() < 0.7) {
      // 70% chance to pick a special modifier if available
      // Remove 'none' from temp list to force special
      var specials = List<EnemyModifier>.from(allowed)
        ..remove(EnemyModifier.none);
      if (specials.isNotEmpty) {
        return specials[_random.nextInt(specials.length)];
      }
    }

    return EnemyModifier.none;
  }

  /// Get enemy type based on wave progress
  EnemyType _getEnemyType() {
    // Boss waves are handled separately, don't spawn normal enemies
    if (_isBossWave(_currentWave)) {
      return EnemyType.scout; // Fallback, shouldn't reach here
    }

    // Unlocked types based on wave
    final availableTypes = <EnemyType>[EnemyType.scout];

    if (_currentWave >= WaveConfig.wavesPerNewEnemyType) {
      availableTypes.add(EnemyType.interceptor);
    }
    if (_currentWave >= WaveConfig.wavesPerNewEnemyType * 2) {
      availableTypes.add(EnemyType.mothership);
    }

    // Weighted random selection (scouts more common)
    final weights = <double>[];
    for (final type in availableTypes) {
      switch (type) {
        case EnemyType.scout:
          weights.add(0.4); // Reduced from 0.6
          break;
        case EnemyType.interceptor:
          weights.add(0.4); // Increased from 0.3
          break;
        case EnemyType.mothership:
          weights.add(0.2); // Increased from 0.1
          break;
      }
    }

    final totalWeight = weights.reduce((a, b) => a + b);
    var random = _random.nextDouble() * totalWeight;

    for (int i = 0; i < availableTypes.length; i++) {
      random -= weights[i];
      if (random <= 0) {
        return availableTypes[i];
      }
    }

    return EnemyType.scout;
  }

  /// Get movement pattern for enemy type
  MovementPattern _getMovementPattern(EnemyType type) {
    switch (type) {
      case EnemyType.scout:
        // Scouts alternate between sine wave and patrol
        return _random.nextBool()
            ? MovementPattern.sineWave
            : MovementPattern.patrol;
      case EnemyType.interceptor:
        // Interceptors use homing or dive bomber
        return _random.nextBool()
            ? MovementPattern.homing
            : MovementPattern.diveBomber;
      case EnemyType.mothership:
        // Motherships patrol slowly
        return MovementPattern.patrol;
    }
  }

  /// Get current wave info for HUD
  int get currentWave => _currentWave;
  int get enemiesRemaining =>
      _enemiesToSpawn + (_enemiesInWave - _enemiesKilled);
}
