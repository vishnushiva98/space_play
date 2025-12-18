/// Game constants for the space shooter
/// All gameplay values are defined here for easy tuning

library;

import 'package:flutter/material.dart';

/// Screen and resolution settings
class GameSize {
  static const double baseWidth = 1080;
  static const double baseHeight = 1920;
}

/// Active power-up types
enum PowerUpType { spreadShot, rapidFire, shield, speed, damage, health, magnet }

/// Player constants
class PlayerConfig {
  static const double maxSpeed = 380; // px/s at base resolution
  static const double acceleration = 1200; // px/s²
  static const double drag = 0.8; // inertia feel
  static const double bulletSpeed = 900; // px/s
  static const int bulletDamage = 18; // Increased from 10 for better initial wave balance
  static const double fireRate = 0.25; // seconds between shots
  static const int maxHealth = 100;
  static const int startingLives = 3;
  static const double playerSize = 64; // px
  static const double hitboxRadius = 24; // px
}

/// Enemy type configurations
class EnemyConfig {
  // Scout - fast, weak, sine-wave movement
  static const int scoutHp = 15;
  static const double scoutSpeed = 190; // Reduced from 220
  static const int scoutPoints = 50;
  static const double scoutSize = 40;

  // Interceptor - medium, zigzag, can fire
  static const int interceptorHp = 35;
  static const double interceptorSpeed = 130; // Reduced from 150
  static const double interceptorFireRate = 0.8;
  static const int interceptorPoints = 150;
  static const double interceptorSize = 56;

  // Mothership - slow, strong, spawns scouts
  static const int mothershipHp = 250;
  static const double mothershipSpeed = 70; // Reduced from 80
  static const int mothershipPoints = 1000;
  static const double mothershipSize = 120;
  static const double mothershipSpawnRate = 3.0; // seconds
}

/// Projectile constants
class ProjectileConfig {
  static const double playerBulletSpeed = 900;
  static const double enemyBulletSpeed = 400;
  static const double bulletRadius = 6;
}

/// Wave spawning
class WaveConfig {
  static const int baseEnemyCount = 10;
  static const int enemiesPerWaveIncrease = 5;
  static const int wavesPerNewEnemyType = 2;
  static const int bossWaveInterval = 10; // Boss every 10 waves
  static const double spawnDelay = 0.8; // seconds between spawns
}

/// Enemy progression configuration
class EnemyProgressionConfig {
  // Stat Multipliers per Level
  static const double hpPerLevel = 0.1; // +10% base HP per level
  static const double speedPerLevel = 0.05; // +5% base Speed per level

  // Tier Multipliers and Colors
  static const List<double> tierSpeedMultipliers = [1.0, 1.1, 1.25, 1.1];
  static const List<Color> tierColors = [
    Color(0xFF81C784), // Tier 0: Green (Base)
    Color(0xFFFFB74D), // Tier 1: Orange (Elite)
    Color(0xFFE57373), // Tier 2: Red (Champion)
    Color(0xFFBA68C8), // Tier 3: Purple (Rare/Boss)
  ];
}

/// Modifiers that can be applied to any enemy type
enum EnemyModifier {
  none,
  armored,
  spectral,
  volatile,
  shielded,
  elite,
  // Boss modifiers (internal use mostly)
  boss,
}

/// Configuration for Enemy Modifiers
class ModifierConfig {
  static const Map<EnemyModifier, double> hpMultipliers = {
    EnemyModifier.none: 1.0,
    EnemyModifier.armored: 2.0,
    EnemyModifier.spectral: 0.6,
    EnemyModifier.volatile: 1.0,
    EnemyModifier.shielded: 1.2,
    EnemyModifier.elite: 2.5,
    EnemyModifier.boss: 10.0,
  };

  static const Map<EnemyModifier, double> speedMultipliers = {
    EnemyModifier.none: 1.0,
    EnemyModifier.armored: 0.7,
    EnemyModifier.spectral: 1.4,
    EnemyModifier.volatile: 1.2,
    EnemyModifier.shielded: 0.9,
    EnemyModifier.elite: 1.1,
    EnemyModifier.boss: 0.8,
  };

  static const Map<EnemyModifier, Color> colors = {
    EnemyModifier.none: Colors.white, // No tint overlay
    EnemyModifier.armored: Color(0xFFB0BEC5), // Silver
    EnemyModifier.spectral: Color(0x8880DEEA), // Semi-transparent Cyan
    EnemyModifier.volatile: Color(0xFFFFAB91), // Orange/Red
    EnemyModifier.shielded: Color(0xFF90CAF9), // Blue
    EnemyModifier.elite: Color(0xFFFFD54F), // Gold
    EnemyModifier.boss: Color(0xFFD32F2F), // Dark Red
  };
}

/// Loot Drop Configuration
class LootConfig {
  static const double dropChance = 1.0; // 100% chance to drop SOMETHING

  // PowerUp Chance Scaling
  // formula: base + (wave * multiplier)
  static const double basePowerUpChance = 0.20; // 20% at wave 1
  static const double powerUpChanceMultiplier = 0.05; // +5% per wave
  static const double maxPowerUpChance = 0.75; // Capped at 75%

  static const int goldMin = 10;
  static const int goldMax = 50;

  // Boss Rewards
  static const int bossGoldReward = 500;
  static const int bossMinPowerUps = 3;
  static const int bossMaxPowerUps = 5;
}

class PowerUpConfig {
  static const int healthPackAmount = 25;
}

/// Movement patterns
class PatternConfig {
  // Sine wave
  static const double sineAmplitude = 80;
  static const double sineFrequency = 0.02;

  // Homing
  static const double homingDelay = 1.0; // seconds before homing
  static const double homingTurnRate = 120; // degrees/s

  // Dive-bomber
  static const double diveTriggerDistance = 120; // px from player X
  static const double diveSpeed = 600;
  static const double diveDuration = 1.0;
}

/// Collision damage
class DamageConfig {
  static const int collisionDamage = 20;
  static const double knockbackForce = 200;
  static const double explosionRadius = 60;
  static const double explosionDamagePercent = 0.2; // 20% damage to nearby
}

/// Colors for placeholder sprites
class GameColors {
  static const Color playerBody = Color(0xFF1E3A5F);
  static const Color playerHighlight = Color(0xFF00D4FF);
  static const Color playerThrust = Color(0xFFFF6B00);

  static const Color scoutColor = Color(0xFFFF4444);
  static const Color interceptorColor = Color(0xFFFF8800);
  static const Color mothershipColor = Color(0xFF8844FF);

  static const Color playerBullet = Color(0xFFFFFF00);
  static const Color enemyBullet = Color(0xFFFF0000);

  static const Color shieldPowerUp = Color(0xFF00AAFF); // Cyan
  static const Color spreadPowerUp = Color(0xFFFFAA00); // Orange
  static const Color rapidPowerUp = Color(0xFFFF00FF); // Magenta
  static const Color speedPowerUp = Color(0xFF00FF00); // Green
  static const Color damagePowerUp = Color(0xFFFF0000); // Red
  static const Color healthPowerUp = Color(
    0xFF00FF00,
  ); // Bright Green (or Red for heart?) - User likely associates Red with Health, but Damage is Red. Green is classic health. Let's go Green.
  static const Color magnetPowerUp = Color(0xFF9C27B0); // Purple
  // Actually, Damage is Red. Let's make Health Green and Speed... Cyan?
  // Current Speed is Green.
  // Let's swap: Health = Red (Heart), Damage = Orange/Purple?
  // Or just Health = Pink/Magenta?
  // Let's stick to: Health = Green (Repair), Speed = Yellow?
  // GameColors.speedPowerUp is 00FF00 (Green).
  // Let's make Health = Color(0xFFE91E63) (Pink/Red Heart)
  // And keep Damage Red.
  static const Color goldCoin = Color(0xFFFFD700); // Gold
}

/// Configuration for Level-Up Rewards
class LevelRewardConfig {
  // Map of Level -> Guaranteed PowerUpType
  static const Map<int, PowerUpType> rewards = {
    2: PowerUpType.damage,
    3: PowerUpType.speed,
    5: PowerUpType.shield,
    7: PowerUpType.spreadShot,
    10: PowerUpType.rapidFire,
  };
}
